import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'device_capabilities.dart';
import 'gemma_status.dart';
import 'runtime_lifecycle.dart';

/// Abstracts `FlutterEdgeAi` model registry operations so unit tests can
/// stub registration without native FFI or 300+ MB files.
abstract interface class ModelInstallerBridge {
  Future<void> registerLocalFile(GemmaModelSpec spec, String path);
  Future<void> activateRegistered(GemmaModelSpec spec);
  Future<void> unregisterModel(GemmaModelSpec spec);
  Future<bool> isRegistered(GemmaModelSpec spec);
}

/// Real bridge that ALWAYS ensures `EdgeAiRuntimeManager` is initialized
/// before calling `FlutterEdgeAi.*`, eliminating `Bad state: FlutterEdgeAi not initialized!`.
class EdgeAiModelInstallerBridge implements ModelInstallerBridge {
  EdgeAiModelInstallerBridge({EdgeAiRuntimeManager? runtimeManager})
      : _runtime = runtimeManager ?? EdgeAiRuntimeManager.instance;

  final EdgeAiRuntimeManager _runtime;

  Future<void> _requireInit() async {
    final ok = await _runtime.ensureInitialized();
    if (!ok) {
      throw StateError(
        _runtime.lastError ?? 'FlutterEdgeAi failed to initialize.',
      );
    }
  }

  @override
  Future<void> registerLocalFile(GemmaModelSpec spec, String path) async {
    await _requireInit();
    await FlutterEdgeAi.installModel(
      modelType: ModelType.gemmaIt,
      fileType: ModelFileType.litertlm,
    ).fromFile(path).install();
  }

  @override
  Future<void> activateRegistered(GemmaModelSpec spec) async {
    await _requireInit();
    final installed = await FlutterEdgeAi.isModelInstalled(spec.filename);
    if (installed) {
      await FlutterEdgeAi.activateModel(spec.filename);
    }
  }

  @override
  Future<void> unregisterModel(GemmaModelSpec spec) async {
    try {
      await _requireInit();
      await FlutterEdgeAi.uninstallModel(spec.filename);
    } catch (_) {}
  }

  @override
  Future<bool> isRegistered(GemmaModelSpec spec) async {
    try {
      await _requireInit();
      return await FlutterEdgeAi.isModelInstalled(spec.filename);
    } catch (_) {
      return false;
    }
  }
}

/// Per-model installation, verification, and registration state.
class ModelSlotState {
  ModelSlotState({required this.spec});

  final GemmaModelSpec spec;
  GemmaLifecycleState state = GemmaLifecycleState.notInstalled;
  double progress = 0;
  int downloadedBytes = 0;
  int totalBytes = 0;
  bool checksumVerified = false;
  bool fileVerifiedOnDisk = false;
  bool registeredInRuntime = false;
  String? installedPath;
  String? errorMessage;

  bool get isBusy =>
      state == GemmaLifecycleState.downloading ||
      state == GemmaLifecycleState.verifying ||
      state == GemmaLifecycleState.registering;

  bool get isReady =>
      fileVerifiedOnDisk &&
      registeredInRuntime &&
      state == GemmaLifecycleState.ready;
}

/// Manages downloading, SAF importing, SHA-256 verification, and runtime
/// registration for both Gemma 3 270M IT (Fast) and Gemma 3 1B IT Q4 (Advanced).
class GemmaModelManager extends ChangeNotifier {
  GemmaModelManager({
    ModelInstallerBridge? installer,
    EdgeAiRuntimeManager? runtimeManager,
    DeviceCapabilityService? capabilities,
    http.Client Function()? httpClientFactory,
  })  : _runtime = runtimeManager ?? EdgeAiRuntimeManager.instance,
        _installer = installer ??
            EdgeAiModelInstallerBridge(
              runtimeManager: runtimeManager ?? EdgeAiRuntimeManager.instance,
            ),
        _capabilities = capabilities ?? const DeviceCapabilityService(),
        _httpClientFactory = httpClientFactory ?? http.Client.new {
    for (final id in GemmaModelId.values) {
      final spec = GemmaModelSpec.of(id);
      _slots[id] = ModelSlotState(spec: spec)..totalBytes = spec.expectedSizeBytes;
    }
  }

  final EdgeAiRuntimeManager _runtime;
  final ModelInstallerBridge _installer;
  final DeviceCapabilityService _capabilities;
  final http.Client Function() _httpClientFactory;

  final Map<GemmaModelId, ModelSlotState> _slots = {};
  http.Client? _activeClient;
  GemmaModelId? _activeTransferId;
  bool _cancelled = false;

  ModelSlotState slot(GemmaModelId id) => _slots[id]!;
  List<ModelSlotState> get allSlots => [
        _slots[GemmaModelId.gemma3_270m]!,
        _slots[GemmaModelId.gemma3_1b]!,
      ];

  static String _prefShaKey(GemmaModelId id) => 'gemma_${id.name}_sha256';
  static String _prefPathKey(GemmaModelId id) => 'gemma_${id.name}_path';

  Future<Directory> _modelsDir() async {
    final support = await getApplicationSupportDirectory();
    return Directory('${support.path}/models').create(recursive: true);
  }

  Future<File> _finalFile(GemmaModelSpec spec) async {
    final dir = await _modelsDir();
    return File('${dir.path}/${spec.filename}');
  }

  Future<File> _partFile(GemmaModelSpec spec) async {
    final dir = await _modelsDir();
    return File('${dir.path}/${spec.filename}.part');
  }

  Future<bool> isOnMobileData() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.contains(ConnectivityResult.mobile) &&
          !results.contains(ConnectivityResult.wifi) &&
          !results.contains(ConnectivityResult.ethernet);
    } catch (_) {
      return false;
    }
  }

  Future<void> refreshAll() async {
    await _runtime.ensureInitialized();
    final prefs = await SharedPreferences.getInstance();

    for (final id in GemmaModelId.values) {
      final s = _slots[id]!;
      if (s.isBusy) continue;
      final spec = s.spec;
      final file = await _finalFile(spec);

      if (await file.exists()) {
        final len = await file.length();
        if (len == spec.expectedSizeBytes) {
          s.installedPath = file.path;
          s.downloadedBytes = len;
          s.totalBytes = len;
          final savedSha = prefs.getString(_prefShaKey(id));
          s.checksumVerified = savedSha == spec.expectedSha256;
          s.fileVerifiedOnDisk = true;

          // Register in runtime if not yet registered.
          var reg = await _installer.isRegistered(spec);
          if (!reg) {
            try {
              s.state = GemmaLifecycleState.registering;
              notifyListeners();
              await _installer.registerLocalFile(spec, file.path);
              reg = true;
            } catch (e) {
              s.registeredInRuntime = false;
              s.state = GemmaLifecycleState.recoverableError;
              s.errorMessage =
                  'Model file verified on disk, but runtime registration failed: $e';
              continue;
            }
          }
          s.registeredInRuntime = reg;
          s.state = GemmaLifecycleState.ready;
          s.errorMessage = null;
          continue;
        }
      }

      final part = await _partFile(spec);
      s.installedPath = null;
      s.fileVerifiedOnDisk = false;
      s.registeredInRuntime = false;
      s.checksumVerified = false;
      if (await part.exists()) {
        s.downloadedBytes = await part.length();
        s.totalBytes = spec.expectedSizeBytes;
        s.progress = (s.downloadedBytes / s.totalBytes).clamp(0.0, 1.0);
        s.state = GemmaLifecycleState.paused;
      } else {
        s.downloadedBytes = 0;
        s.totalBytes = spec.expectedSizeBytes;
        s.progress = 0;
        s.state = GemmaLifecycleState.notInstalled;
      }
      s.errorMessage = null;
    }
    notifyListeners();
  }

  /// Retries runtime initialization & registration for an already-verified file
  /// without re-downloading.
  Future<bool> retryRegistration(GemmaModelId id) async {
    final s = _slots[id]!;
    final path = s.installedPath;
    if (path == null || !await File(path).exists()) {
      await refreshAll();
      return s.isReady;
    }
    s.state = GemmaLifecycleState.registering;
    s.errorMessage = null;
    notifyListeners();

    try {
      await _runtime.retryInitialization();
      await _installer.registerLocalFile(s.spec, path);
      s.registeredInRuntime = true;
      s.state = GemmaLifecycleState.ready;
      s.errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      s.registeredInRuntime = false;
      s.state = GemmaLifecycleState.recoverableError;
      s.errorMessage = 'Runtime registration failed: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> activateModel(GemmaModelId id) async {
    final s = _slots[id]!;
    if (!s.fileVerifiedOnDisk) return false;
    if (!s.registeredInRuntime) {
      return retryRegistration(id);
    }
    try {
      await _installer.activateRegistered(s.spec);
      return true;
    } catch (e) {
      s.state = GemmaLifecycleState.recoverableError;
      s.errorMessage = 'Activation failed: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> _hasEnoughDiskSpace(GemmaModelSpec spec, {int alreadyBytes = 0}) async {
    final metrics = await _capabilities.readMetrics();
    final free = metrics.freeStorageBytes;
    if (free == null) return true;
    final needed =
        (spec.minRequiredFreeBytes - alreadyBytes).clamp(0, spec.minRequiredFreeBytes);
    return free >= needed;
  }

  /// Option A: Resumable download with SHA-256 verification and runtime registration.
  Future<bool> downloadModel(GemmaModelId id, {String? hfToken}) async {
    final s = _slots[id]!;
    if (_activeTransferId != null || s.isBusy) return false;

    // Prevent duplicate download if verified file is already present.
    if (s.fileVerifiedOnDisk) {
      return s.registeredInRuntime ? true : retryRegistration(id);
    }

    _cancelled = false;
    _activeTransferId = id;
    s.errorMessage = null;

    final spec = s.spec;
    final part = await _partFile(spec);
    final existingPartBytes = await part.exists() ? await part.length() : 0;

    if (!await _hasEnoughDiskSpace(spec, alreadyBytes: existingPartBytes)) {
      _activeTransferId = null;
      s.state = GemmaLifecycleState.recoverableError;
      s.errorMessage =
          'Insufficient storage. Need at least ${(spec.minRequiredFreeBytes / (1024 * 1024)).round()} MB free.';
      notifyListeners();
      return false;
    }

    s.state = GemmaLifecycleState.downloading;
    s.downloadedBytes = existingPartBytes;
    s.totalBytes = spec.expectedSizeBytes;
    s.progress = (s.downloadedBytes / s.totalBytes).clamp(0.0, 1.0);
    notifyListeners();

    final client = _httpClientFactory();
    _activeClient = client;
    IOSink? sink;

    try {
      final request = http.Request('GET', Uri.parse(spec.downloadUrl));
      final token = hfToken?.trim() ?? '';
      if (token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (existingPartBytes > 0 && existingPartBytes < spec.expectedSizeBytes) {
        request.headers['Range'] = 'bytes=$existingPartBytes-';
      }

      final response = await client.send(request);
      if (response.statusCode == 401 || response.statusCode == 403) {
        s.state = GemmaLifecycleState.recoverableError;
        s.errorMessage =
            'Hugging Face authorization required (HTTP ${response.statusCode}). '
            'Accept the Gemma license on huggingface.co/${spec.repo} '
            'and provide a read token, or import the .litertlm file locally.';
        notifyListeners();
        return false;
      }
      if (response.statusCode != 200 && response.statusCode != 206) {
        s.state = GemmaLifecycleState.recoverableError;
        s.errorMessage = 'Download failed (HTTP ${response.statusCode}).';
        notifyListeners();
        return false;
      }

      final isResume = response.statusCode == 206 && existingPartBytes > 0;
      if (!isResume && await part.exists()) {
        await part.delete();
        s.downloadedBytes = 0;
      }

      final contentLength = response.contentLength;
      if (contentLength != null && contentLength > 0) {
        s.totalBytes = isResume ? existingPartBytes + contentLength : contentLength;
      }

      final out = part.openWrite(mode: isResume ? FileMode.append : FileMode.write);
      sink = out;
      var lastNotifyMs = DateTime.now().millisecondsSinceEpoch;

      await for (final chunk in response.stream) {
        if (_cancelled) {
          await out.flush();
          await out.close();
          sink = null;
          s.state = GemmaLifecycleState.paused;
          s.errorMessage = 'Download paused. Tap Resume to continue.';
          notifyListeners();
          return false;
        }
        out.add(chunk);
        s.downloadedBytes += chunk.length;
        s.progress = s.totalBytes > 0 ? (s.downloadedBytes / s.totalBytes).clamp(0.0, 1.0) : 0;
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - lastNotifyMs >= 200) {
          lastNotifyMs = now;
          notifyListeners();
        }
      }

      await out.flush();
      await out.close();
      sink = null;

      return await _verifyAndRegisterPart(id, part);
    } catch (e) {
      if (_cancelled) {
        s.state = GemmaLifecycleState.paused;
        s.errorMessage = 'Download paused. Tap Resume to continue.';
      } else {
        s.state = GemmaLifecycleState.recoverableError;
        s.errorMessage = 'Download interrupted: $e';
      }
      notifyListeners();
      return false;
    } finally {
      await sink?.close();
      client.close();
      if (_activeClient == client) _activeClient = null;
      _activeTransferId = null;
    }
  }

  /// Option B: Streamed import of a local `.litertlm` file via Android SAF.
  Future<bool> importModelFile(GemmaModelId id) async {
    final s = _slots[id]!;
    if (_activeTransferId != null || s.isBusy) return false;
    final spec = s.spec;

    if (!await _hasEnoughDiskSpace(spec)) {
      s.state = GemmaLifecycleState.recoverableError;
      s.errorMessage =
          'Insufficient storage. Need at least ${(spec.minRequiredFreeBytes / (1024 * 1024)).round()} MB free.';
      notifyListeners();
      return false;
    }

    List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(type: FileType.any);
    } catch (e) {
      s.state = GemmaLifecycleState.recoverableError;
      s.errorMessage = 'Could not open file picker: $e';
      notifyListeners();
      return false;
    }
    if (picked.isEmpty) return false;

    final file = picked.first;
    if (!file.name.toLowerCase().endsWith('.litertlm')) {
      s.state = GemmaLifecycleState.recoverableError;
      s.errorMessage = 'Invalid format "${file.name}". Select a .litertlm file.';
      notifyListeners();
      return false;
    }

    _cancelled = false;
    _activeTransferId = id;
    s.state = GemmaLifecycleState.downloading;
    s.downloadedBytes = 0;
    final pickedLen = file.lengthSync() ?? await file.length() ?? 0;
    s.totalBytes = pickedLen > 0 ? pickedLen : spec.expectedSizeBytes;
    s.progress = 0;
    s.errorMessage = null;
    notifyListeners();

    final part = await _partFile(spec);
    if (await part.exists()) await part.delete();
    IOSink? sink;

    try {
      final out = part.openWrite();
      sink = out;
      var lastNotifyMs = DateTime.now().millisecondsSinceEpoch;
      await for (final chunk in file.readAsByteStream()) {
        if (_cancelled) {
          await out.flush();
          await out.close();
          sink = null;
          if (await part.exists()) await part.delete();
          s.state = GemmaLifecycleState.notInstalled;
          s.errorMessage = 'Import cancelled.';
          notifyListeners();
          return false;
        }
        out.add(chunk);
        s.downloadedBytes += chunk.length;
        s.progress = s.totalBytes > 0 ? (s.downloadedBytes / s.totalBytes).clamp(0.0, 1.0) : 0;
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - lastNotifyMs >= 200) {
          lastNotifyMs = now;
          notifyListeners();
        }
      }
      await out.flush();
      await out.close();
      sink = null;

      return await _verifyAndRegisterPart(id, part);
    } catch (e) {
      if (await part.exists()) await part.delete();
      s.state = GemmaLifecycleState.recoverableError;
      s.errorMessage = 'Import failed: $e';
      notifyListeners();
      return false;
    } finally {
      await sink?.close();
      _activeTransferId = null;
    }
  }

  Future<bool> _verifyAndRegisterPart(GemmaModelId id, File part) async {
    final s = _slots[id]!;
    final spec = s.spec;

    s.state = GemmaLifecycleState.verifying;
    s.progress = 1.0;
    notifyListeners();

    final len = await part.length();
    if (len != spec.expectedSizeBytes) {
      await part.delete();
      s.state = GemmaLifecycleState.recoverableError;
      s.errorMessage =
          'Corrupted or wrong model file ($len bytes, expected ${spec.expectedSizeBytes} bytes for ${spec.filename}).';
      notifyListeners();
      return false;
    }

    final digest = await sha256.bind(part.openRead()).first;
    final hex = digest.toString();
    if (hex != spec.expectedSha256) {
      await part.delete();
      s.state = GemmaLifecycleState.recoverableError;
      s.errorMessage =
          'SHA-256 checksum mismatch (${hex.substring(0, 12)}… != ${spec.expectedSha256.substring(0, 12)}…).';
      notifyListeners();
      return false;
    }

    final target = await _finalFile(spec);
    if (await target.exists()) await target.delete();
    await part.rename(target.path);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefShaKey(id), hex);
    await prefs.setString(_prefPathKey(id), target.path);

    s.installedPath = target.path;
    s.downloadedBytes = len;
    s.totalBytes = len;
    s.checksumVerified = true;
    s.fileVerifiedOnDisk = true;

    s.state = GemmaLifecycleState.registering;
    notifyListeners();

    try {
      await _installer.registerLocalFile(spec, target.path);
      s.registeredInRuntime = true;
      s.state = GemmaLifecycleState.ready;
      s.errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      s.registeredInRuntime = false;
      s.state = GemmaLifecycleState.recoverableError;
      s.errorMessage =
          'Model verified on disk, but runtime registration failed: $e';
      notifyListeners();
      return false;
    }
  }

  void cancelOperation() {
    _cancelled = true;
    _activeClient?.close();
    _activeClient = null;
  }

  Future<void> deleteModel(GemmaModelId id) async {
    if (_activeTransferId == id) cancelOperation();
    final s = _slots[id]!;
    await _installer.unregisterModel(s.spec);
    final file = await _finalFile(s.spec);
    if (await file.exists()) await file.delete();
    final part = await _partFile(s.spec);
    if (await part.exists()) await part.delete();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefShaKey(id));
    await prefs.remove(_prefPathKey(id));

    s.installedPath = null;
    s.downloadedBytes = 0;
    s.totalBytes = s.spec.expectedSizeBytes;
    s.progress = 0;
    s.checksumVerified = false;
    s.fileVerifiedOnDisk = false;
    s.registeredInRuntime = false;
    s.errorMessage = null;
    s.state = GemmaLifecycleState.notInstalled;
    notifyListeners();
  }
}
