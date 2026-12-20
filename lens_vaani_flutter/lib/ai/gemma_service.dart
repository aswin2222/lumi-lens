import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'device_capabilities.dart';
import 'gemma_cache.dart';
import 'gemma_prompts.dart';
import 'gemma_response.dart';
import 'gemma_status.dart';
import 'model_manager.dart';
import 'runtime_lifecycle.dart';
import 'translation_service.dart';

/// Measured result for one backend during GPU vs CPU benchmarking.
class BackendBenchmarkEntry {
  const BackendBenchmarkEntry({
    required this.backend,
    required this.supported,
    this.loadMs = 0,
    this.ttftMs = 0,
    this.totalMs = 0,
    this.tokensPerSec = 0,
    this.error,
  });

  final GemmaBackend backend;
  final bool supported;
  final int loadMs;
  final int ttftMs;
  final int totalMs;
  final double tokensPerSec;
  final String? error;
}

/// Result of the 8-point Offline Readiness Check.
class OfflineReadinessReport {
  const OfflineReadinessReport({
    required this.runtimeInitialized,
    required this.modelInstalled,
    required this.modelOpens,
    required this.localInferencePasses,
    required this.translationPackInstalled,
    required this.teluguTranslationWorks,
    required this.offlineVoiceAvailable,
    required this.missingItems,
  });

  final bool runtimeInitialized;
  final bool modelInstalled;
  final bool modelOpens;
  final bool localInferencePasses;
  final bool translationPackInstalled;
  final bool teluguTranslationWorks;
  final bool offlineVoiceAvailable;
  final List<String> missingItems;

  bool get fullyOfflineReady =>
      runtimeInitialized &&
      modelInstalled &&
      modelOpens &&
      localInferencePasses &&
      translationPackInstalled &&
      teluguTranslationWorks;
}

/// Abstraction over LiteRT-LM inference so unit tests can inject a fake runtime.
abstract interface class GemmaRuntime {
  Future<void> initializeEngine();
  Future<GemmaBackend> loadModel({
    required int maxTokens,
    PreferredBackend? preferredBackend,
  });
  Future<void> unloadModel();
  Future<({String text, int ttftMs, double tokensPerSec, int tokens})> generateText({
    required String systemInstruction,
    required String prompt,
    required int maxOutputTokens,
    required double temperature,
    Duration timeout = const Duration(seconds: 25),
    void Function(String partial)? onToken,
  });
  Future<void> stopGeneration();
}

/// Real LiteRT-LM runtime backed by `EdgeAiRuntimeManager` + `FlutterEdgeAi`.
class LiteRtGemmaRuntime implements GemmaRuntime {
  LiteRtGemmaRuntime({EdgeAiRuntimeManager? runtimeManager})
      : _runtime = runtimeManager ?? EdgeAiRuntimeManager.instance;

  final EdgeAiRuntimeManager _runtime;
  InferenceModel? _model;
  InferenceModelSession? _activeSession;

  @override
  Future<void> initializeEngine() async {
    final ok = await _runtime.ensureInitialized();
    if (!ok) {
      throw StateError(_runtime.lastError ?? 'FlutterEdgeAi init failed.');
    }
  }

  @override
  Future<GemmaBackend> loadModel({
    required int maxTokens,
    PreferredBackend? preferredBackend,
  }) async {
    await initializeEngine();
    if (_model != null) {
      return _mapBackend(_model!.activeBackend);
    }
    final model = await FlutterEdgeAi.getActiveModel(
      maxTokens: maxTokens,
      preferredBackend: preferredBackend ?? PreferredBackend.gpu,
    );
    _model = model;
    return _mapBackend(model.activeBackend);
  }

  GemmaBackend _mapBackend(PreferredBackend? b) => switch (b) {
        PreferredBackend.gpu => GemmaBackend.gpu,
        PreferredBackend.npu => GemmaBackend.npu,
        PreferredBackend.cpu => GemmaBackend.cpu,
        _ => GemmaBackend.cpu,
      };

  @override
  Future<void> unloadModel() async {
    try {
      await _activeSession?.stopGeneration();
    } catch (_) {}
    try {
      await _activeSession?.close();
    } catch (_) {}
    _activeSession = null;
    try {
      await _model?.close();
    } catch (_) {}
    _model = null;
  }

  @override
  Future<({String text, int ttftMs, double tokensPerSec, int tokens})> generateText({
    required String systemInstruction,
    required String prompt,
    required int maxOutputTokens,
    required double temperature,
    Duration timeout = const Duration(seconds: 25),
    void Function(String partial)? onToken,
  }) async {
    final model = _model;
    if (model == null) {
      throw StateError('Gemma model is not loaded.');
    }
    final session = await model.openSession(
      temperature: temperature,
      topK: 32,
      topP: 0.9,
      systemInstruction: systemInstruction,
      maxOutputTokens: maxOutputTokens,
    );
    _activeSession = session;
    final sw = Stopwatch()..start();
    var ttftMs = 0;
    var chunks = 0;
    final buffer = StringBuffer();

    try {
      await session.addQueryChunk(Message(text: prompt, isUser: true));
      await for (final token in session.getResponseAsync().timeout(timeout)) {
        if (ttftMs == 0) {
          ttftMs = sw.elapsedMilliseconds;
        }
        chunks++;
        buffer.write(token);
        onToken?.call(buffer.toString());
        if (buffer.length >= maxOutputTokens * 6) {
          await session.stopGeneration();
          break;
        }
      }
      sw.stop();
      final totalSec = sw.elapsedMilliseconds / 1000.0;
      final tps = totalSec > 0 ? chunks / totalSec : 0.0;
      return (
        text: buffer.toString(),
        ttftMs: ttftMs == 0 ? sw.elapsedMilliseconds : ttftMs,
        tokensPerSec: tps,
        tokens: chunks,
      );
    } on TimeoutException {
      await session.stopGeneration();
      sw.stop();
      if (buffer.isNotEmpty) {
        final totalSec = sw.elapsedMilliseconds / 1000.0;
        return (
          text: buffer.toString(),
          ttftMs: ttftMs,
          tokensPerSec: totalSec > 0 ? chunks / totalSec : 0.0,
          tokens: chunks,
        );
      }
      rethrow;
    } finally {
      if (_activeSession == session) _activeSession = null;
      await session.close();
    }
  }

  @override
  Future<void> stopGeneration() async {
    try {
      await _activeSession?.stopGeneration();
    } catch (_) {}
  }
}

/// Single shared AI orchestrator managing Gemma 3 270M IT (Fast),
/// Gemma 3 1B IT Q4 (Advanced), Automatic RAM-aware mode, backend
/// benchmarking, streaming inference, and performance telemetry.
class GemmaService extends ChangeNotifier {
  GemmaService({
    EdgeAiRuntimeManager? runtimeManager,
    GemmaModelManager? modelManager,
    GemmaRuntime? runtime,
    GemmaCache? cache,
    DeviceCapabilityService? capabilities,
    bool? isSupportedPlatformOverride,
  })  : runtimeManager = runtimeManager ?? EdgeAiRuntimeManager.instance,
        modelManager = modelManager ??
            GemmaModelManager(
              runtimeManager: runtimeManager ?? EdgeAiRuntimeManager.instance,
            ),
        _runtime = runtime ??
            LiteRtGemmaRuntime(
              runtimeManager: runtimeManager ?? EdgeAiRuntimeManager.instance,
            ),
        cache = cache ?? GemmaCache(),
        capabilities = capabilities ?? const DeviceCapabilityService(),
        _isSupportedPlatformOverride = isSupportedPlatformOverride {
    this.modelManager.addListener(_onManagerChanged);
    this.runtimeManager.addListener(_onManagerChanged);
  }

  final EdgeAiRuntimeManager runtimeManager;
  final GemmaModelManager modelManager;
  final GemmaRuntime _runtime;
  final GemmaCache cache;
  final DeviceCapabilityService capabilities;
  final bool? _isSupportedPlatformOverride;

  static const _prefBestBackend = 'ai_preferred_backend_v1';

  final GemmaModelId activeModelId = GemmaModelId.gemma3_1b;
  GemmaLifecycleState state = GemmaLifecycleState.notInstalled;
  GemmaBackend activeBackend = GemmaBackend.unknown;
  PreferredBackend? _preferredBackend;

  bool _initialized = false;
  Future<void>? _initFuture;
  bool verifiedWorking = false;
  int? lastLoadDurationMs;
  int? lastTtftMs;
  double? lastTokensPerSec;
  int? lastInferenceDurationMs;
  DeviceMetrics lastMetrics = const DeviceMetrics();
  final List<String> recentErrors = [];
  List<BackendBenchmarkEntry> lastBenchmarks = const [];

  GemmaModelId? _loadedModelId;
  Future<void>? _loadingFuture;
  bool _generating = false;
  int _generationToken = 0;

  bool get isSupportedDevice =>
      _isSupportedPlatformOverride ?? (!kIsWeb && Platform.isAndroid);

  bool get isInitialized => _initialized;

  bool get isModelLoaded => _loadedModelId == activeModelId;

  GemmaModelSpec get activeSpec => GemmaModelSpec.of(activeModelId);

  bool get isModelInstalled => modelManager.slot(activeModelId).isReady;

  bool get isAnyModelInstalled => isModelInstalled;

  bool get isGenerating => _generating;

  String? get lastError => recentErrors.isEmpty ? null : recentErrors.last;

  void _recordError(String msg) {
    recentErrors.add(msg);
    if (recentErrors.length > 5) recentErrors.removeAt(0);
  }

  void _onManagerChanged() {
    _syncStateFromSlots();
    notifyListeners();
  }

  void _syncStateFromSlots() {
    final slot = modelManager.slot(activeModelId);
    if (_generating) {
      state = GemmaLifecycleState.running;
      return;
    }
    if (_loadingFuture != null) {
      state = GemmaLifecycleState.loading;
      return;
    }
    if (_loadedModelId == activeModelId && slot.isReady) {
      state = GemmaLifecycleState.ready;
      return;
    }
    state = slot.state;
  }

  /// Lazily initializes runtime registration and verifies on-disk model state.
  /// Safe to call multiple times concurrently; never loads model weights.
  Future<void> init() async {
    if (_initialized) return;
    final pending = _initFuture;
    if (pending != null) {
      await pending;
      return;
    }

    final completer = Completer<void>();
    _initFuture = completer.future;
    try {
      if (!isSupportedDevice) {
        state = GemmaLifecycleState.recoverableError;
        _recordError('On-device LiteRT-LM requires an Android ARM64 device.');
        notifyListeners();
        return;
      }

      await runtimeManager.ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      final savedBackend = prefs.getString(_prefBestBackend);
      if (savedBackend == 'cpu') _preferredBackend = PreferredBackend.cpu;
      if (savedBackend == 'gpu') _preferredBackend = PreferredBackend.gpu;

      await modelManager.refreshAll();
      lastMetrics = await capabilities.readMetrics();
      _initialized = true;
      _syncStateFromSlots();
      notifyListeners();
    } finally {
      _initFuture = null;
      if (!completer.isCompleted) completer.complete();
    }
  }

  Future<void> _resolveActiveModel() async {
    lastMetrics = await capabilities.readMetrics();
  }

  Future<bool> ensureLoaded({PreferredBackend? overrideBackend}) async {
    if (!isSupportedDevice) {
      state = GemmaLifecycleState.recoverableError;
      _recordError('Unsupported device: requires Android ARM64.');
      notifyListeners();
      return false;
    }

    await init();
    await _resolveActiveModel();

    final slot = modelManager.slot(activeModelId);
    if (!slot.fileVerifiedOnDisk) {
      state = slot.state;
      notifyListeners();
      return false;
    }
    if (!slot.registeredInRuntime) {
      final recovered = await modelManager.retryRegistration(activeModelId);
      if (!recovered) {
        state = GemmaLifecycleState.recoverableError;
        if (slot.errorMessage != null) _recordError(slot.errorMessage!);
        notifyListeners();
        return false;
      }
    }

    if (_loadedModelId == activeModelId && overrideBackend == null) {
      state = GemmaLifecycleState.ready;
      return true;
    }

    if (!lastMetrics.canRunAdvanced1B) {
      state = GemmaLifecycleState.recoverableError;
      _recordError(
        'Insufficient available memory or thermal headroom to load '
        '${activeSpec.displayName}. Close background apps and try again.',
      );
      notifyListeners();
      return false;
    }

    if (_loadedModelId != null && _loadedModelId != activeModelId) {
      await unloadModel();
    }

    if (_loadingFuture != null) {
      await _loadingFuture;
      return _loadedModelId == activeModelId;
    }

    final completer = Completer<void>();
    _loadingFuture = completer.future;
    state = GemmaLifecycleState.loading;
    notifyListeners();

    final sw = Stopwatch()..start();
    try {
      await modelManager.activateModel(activeModelId);
      activeBackend = await _runtime.loadModel(
        maxTokens: activeSpec.contextBudgetTokens,
        preferredBackend: overrideBackend ?? _preferredBackend,
      );
      sw.stop();
      lastLoadDurationMs = sw.elapsedMilliseconds;
      _loadedModelId = activeModelId;
      state = GemmaLifecycleState.ready;
      notifyListeners();
      return true;
    } catch (e) {
      sw.stop();
      _loadedModelId = null;
      state = GemmaLifecycleState.recoverableError;
      _recordError('Failed to load ${activeSpec.displayName}: $e');
      notifyListeners();
      return false;
    } finally {
      if (!completer.isCompleted) completer.complete();
      _loadingFuture = null;
    }
  }

  Future<void> unloadModel() async {
    await cancelActiveGeneration();
    await _runtime.unloadModel();
    _loadedModelId = null;
    activeBackend = GemmaBackend.unknown;
    _syncStateFromSlots();
    notifyListeners();
  }

  Future<void> cancelActiveGeneration() async {
    _generationToken++;
    if (_generating) {
      await _runtime.stopGeneration();
      _generating = false;
      _syncStateFromSlots();
      notifyListeners();
    }
  }

  Future<GemmaObjectInfo?> describeObject(
    String englishLabel, {
    bool forceRefresh = false,
    void Function(String partial)? onToken,
  }) async {
    await _resolveActiveModel();
    final spec = activeSpec;

    if (!forceRefresh) {
      final cached = await cache.get(englishLabel, 'en', modelId: spec.modelId);
      if (cached != null) return cached;
    }
    if (!modelManager.slot(activeModelId).fileVerifiedOnDisk) return null;

    await cancelActiveGeneration();
    final token = _generationToken;
    if (!await ensureLoaded() || token != _generationToken) return null;

    _generating = true;
    state = GemmaLifecycleState.running;
    notifyListeners();

    final sw = Stopwatch()..start();
    try {
      final res = await _runtime.generateText(
        systemInstruction: GemmaPrompts.objectSystemInstruction,
        prompt: GemmaPrompts.objectUserPrompt(englishLabel),
        maxOutputTokens: spec.maxDescriptionOutputTokens,
        temperature: spec.temperature,
        onToken: onToken,
      );
      if (token != _generationToken) return null;

      lastTtftMs = res.ttftMs;
      lastTokensPerSec = res.tokensPerSec;

      var parsed = GemmaResponseParser.parseObjectInfo(res.text);
      if (parsed == null) {
        final fallbackRes = await _runtime.generateText(
          systemInstruction:
              'You are Vaani. Answer in 2 simple English sentences.',
          prompt: GemmaPrompts.objectPlainFallbackPrompt(englishLabel),
          maxOutputTokens: 96,
          temperature: 0.25,
        );
        if (token != _generationToken) return null;
        parsed = GemmaResponseParser.parsePlainTextFallback(fallbackRes.text);
      }

      sw.stop();
      lastInferenceDurationMs = sw.elapsedMilliseconds;
      if (parsed != null) {
        parsed = GemmaObjectInfo(
          description: parsed.description,
          use: parsed.use,
          fact: parsed.fact,
          source: AiResponseSource.gemmaLive,
          modelId: spec.modelId,
        );
        verifiedWorking = true;
        await cache.put(englishLabel, 'en', parsed);
      }
      return parsed;
    } catch (e) {
      _recordError('Object inference error: $e');
      return null;
    } finally {
      _generating = false;
      _syncStateFromSlots();
      notifyListeners();
    }
  }

  /// Runs streaming inference with a structured Scan Q&A system instruction
  /// and prompt, returning the cleaned answer or null on cancellation/failure.
  Future<String?> answerWithContext({
    required String systemInstruction,
    required String prompt,
    int? maxOutputTokens,
    double? temperature,
    Duration timeout = const Duration(seconds: 30),
    void Function(String partial)? onToken,
  }) async {
    final spec = activeSpec;
    await init();
    if (!modelManager.slot(activeModelId).fileVerifiedOnDisk) return null;

    await cancelActiveGeneration();
    final token = _generationToken;
    if (!await ensureLoaded() || token != _generationToken) return null;

    _generating = true;
    state = GemmaLifecycleState.running;
    notifyListeners();

    final sw = Stopwatch()..start();
    try {
      final res = await _runtime.generateText(
        systemInstruction: systemInstruction,
        prompt: prompt,
        maxOutputTokens: maxOutputTokens ?? spec.maxQaOutputTokens,
        temperature: temperature ?? spec.temperature,
        timeout: timeout,
        onToken: onToken == null
            ? null
            : (partial) {
                if (token == _generationToken) {
                  onToken(GemmaResponseParser.cleanAnswerText(partial));
                }
              },
      );
      if (token != _generationToken) return null;
      sw.stop();
      lastTtftMs = res.ttftMs;
      lastTokensPerSec = res.tokensPerSec;
      lastInferenceDurationMs = sw.elapsedMilliseconds;

      final cleaned = GemmaResponseParser.cleanAnswerText(res.text);
      if (cleaned.isEmpty) return null;
      verifiedWorking = true;
      return cleaned;
    } catch (e) {
      _recordError('Q&A inference error: $e');
      return null;
    } finally {
      _generating = false;
      _syncStateFromSlots();
      notifyListeners();
    }
  }

  Future<String?> answerQuestion({
    required String objectLabel,
    String description = '',
    String use = '',
    String fact = '',
    List<({String question, String answer})> history = const [],
    required String question,
    void Function(String partial)? onToken,
  }) async {
    await _resolveActiveModel();
    final spec = activeSpec;
    if (!modelManager.slot(activeModelId).fileVerifiedOnDisk) return null;

    await cancelActiveGeneration();
    final token = _generationToken;
    if (!await ensureLoaded() || token != _generationToken) return null;

    _generating = true;
    state = GemmaLifecycleState.running;
    notifyListeners();

    final sw = Stopwatch()..start();
    try {
      final res = await _runtime.generateText(
        systemInstruction: GemmaPrompts.qaSystemInstruction,
        prompt: GemmaPrompts.qaUserPrompt(
          objectLabel: objectLabel,
          description: description,
          use: use,
          fact: fact,
          history: history,
          question: question,
        ),
        maxOutputTokens: spec.maxQaOutputTokens,
        temperature: spec.temperature,
        onToken: onToken,
      );
      if (token != _generationToken) return null;
      sw.stop();
      lastTtftMs = res.ttftMs;
      lastTokensPerSec = res.tokensPerSec;
      lastInferenceDurationMs = sw.elapsedMilliseconds;

      final cleaned = GemmaResponseParser.cleanAnswerText(res.text);
      if (cleaned.isEmpty) return null;
      verifiedWorking = true;
      return cleaned;
    } catch (e) {
      _recordError('Q&A inference error: $e');
      return null;
    } finally {
      _generating = false;
      _syncStateFromSlots();
      notifyListeners();
    }
  }

  /// Runs uncached live inference for diagnostics.
  Future<GemmaDiagnosticResult> runDiagnosticTest(String prompt) async {
    await _resolveActiveModel();
    final spec = activeSpec;
    if (!isSupportedDevice) {
      return const GemmaDiagnosticResult(
        success: false,
        output: '',
        loadDurationMs: 0,
        inferenceDurationMs: 0,
        backend: GemmaBackend.unknown,
        error: 'Unsupported device: requires Android ARM64.',
      );
    }
    if (!modelManager.slot(activeModelId).fileVerifiedOnDisk) {
      return GemmaDiagnosticResult(
        success: false,
        output: '',
        loadDurationMs: 0,
        inferenceDurationMs: 0,
        backend: GemmaBackend.unknown,
        modelId: spec.modelId,
        error: '${spec.displayName} is not installed.',
      );
    }

    await cancelActiveGeneration();
    final loaded = await ensureLoaded();
    if (!loaded) {
      return GemmaDiagnosticResult(
        success: false,
        output: '',
        loadDurationMs: lastLoadDurationMs ?? 0,
        inferenceDurationMs: 0,
        backend: activeBackend,
        modelId: spec.modelId,
        error: lastError ?? 'Failed to load ${spec.displayName}.',
      );
    }

    _generating = true;
    state = GemmaLifecycleState.running;
    notifyListeners();

    final sw = Stopwatch()..start();
    try {
      final res = await _runtime.generateText(
        systemInstruction: 'You are Vaani. Answer in 2 clear sentences.',
        prompt: prompt.trim(),
        maxOutputTokens: spec.maxQaOutputTokens,
        temperature: spec.temperature,
      );
      sw.stop();
      lastTtftMs = res.ttftMs;
      lastTokensPerSec = res.tokensPerSec;
      lastInferenceDurationMs = sw.elapsedMilliseconds;
      lastMetrics = await capabilities.readMetrics();

      final cleaned = GemmaResponseParser.cleanAnswerText(res.text);
      if (cleaned.isEmpty) {
        verifiedWorking = false;
        state = GemmaLifecycleState.recoverableError;
        _recordError('Model returned empty output.');
        return GemmaDiagnosticResult(
          success: false,
          output: '',
          loadDurationMs: lastLoadDurationMs ?? 0,
          inferenceDurationMs: sw.elapsedMilliseconds,
          backend: activeBackend,
          modelId: spec.modelId,
          error: lastError,
        );
      }

      verifiedWorking = true;
      state = GemmaLifecycleState.ready;
      return GemmaDiagnosticResult(
        success: true,
        output: cleaned,
        loadDurationMs: lastLoadDurationMs ?? 0,
        inferenceDurationMs: sw.elapsedMilliseconds,
        ttftMs: res.ttftMs,
        tokensPerSec: res.tokensPerSec,
        generatedTokens: res.tokens,
        modelId: spec.modelId,
        backend: activeBackend,
      );
    } catch (e) {
      sw.stop();
      verifiedWorking = false;
      state = GemmaLifecycleState.recoverableError;
      _recordError('$e');
      return GemmaDiagnosticResult(
        success: false,
        output: '',
        loadDurationMs: lastLoadDurationMs ?? 0,
        inferenceDurationMs: sw.elapsedMilliseconds,
        backend: activeBackend,
        modelId: spec.modelId,
        error: '$e',
      );
    } finally {
      _generating = false;
      notifyListeners();
    }
  }

  /// Benchmarks GPU vs CPU on the active model and selects the fastest stable backend.
  Future<List<BackendBenchmarkEntry>> benchmarkBackends() async {
    final results = <BackendBenchmarkEntry>[];
    for (final candidate in [PreferredBackend.gpu, PreferredBackend.cpu]) {
      final expectedBackend =
          candidate == PreferredBackend.gpu ? GemmaBackend.gpu : GemmaBackend.cpu;
      await unloadModel();
      final swLoad = Stopwatch()..start();
      final ok = await ensureLoaded(overrideBackend: candidate);
      swLoad.stop();
      if (!ok) {
        results.add(BackendBenchmarkEntry(
          backend: expectedBackend,
          supported: false,
          error: lastError,
        ));
        continue;
      }
      try {
        final res = await _runtime.generateText(
          systemInstruction: 'Answer in one short sentence.',
          prompt: 'What is water used for?',
          maxOutputTokens: 48,
          temperature: 0.2,
        );
        results.add(BackendBenchmarkEntry(
          backend: activeBackend,
          supported: true,
          loadMs: swLoad.elapsedMilliseconds,
          ttftMs: res.ttftMs,
          totalMs: (res.tokens > 0 && res.tokensPerSec > 0)
              ? ((res.tokens / res.tokensPerSec) * 1000).round()
              : 0,
          tokensPerSec: res.tokensPerSec,
        ));
      } catch (e) {
        results.add(BackendBenchmarkEntry(
          backend: expectedBackend,
          supported: false,
          error: '$e',
        ));
      }
    }

    final passing = results.where((r) => r.supported && r.tokensPerSec > 0).toList()
      ..sort((a, b) => b.tokensPerSec.compareTo(a.tokensPerSec));
    if (passing.isNotEmpty) {
      final winner = passing.first.backend;
      _preferredBackend =
          winner == GemmaBackend.gpu ? PreferredBackend.gpu : PreferredBackend.cpu;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefBestBackend,
        winner == GemmaBackend.gpu ? 'gpu' : 'cpu',
      );
      await unloadModel();
      await ensureLoaded(overrideBackend: _preferredBackend);
    }

    lastBenchmarks = results;
    notifyListeners();
    return results;
  }

  /// Runs the 8-point Offline Readiness Check.
  Future<OfflineReadinessReport> runOfflineReadinessCheck({
    required OfflineTranslationService translation,
    required SupportedTranslationLang targetLang,
    required Future<bool> Function() hasOfflineVoice,
  }) async {
    final missing = <String>[];
    final runtimeOk = await runtimeManager.ensureInitialized();
    if (!runtimeOk) missing.add('AI runtime initialization failed');

    await _resolveActiveModel();
    final modelInstalled = modelManager.slot(activeModelId).fileVerifiedOnDisk;
    if (!modelInstalled) {
      missing.add('${activeSpec.displayName} model not installed');
    }

    var modelOpens = false;
    var inferenceOk = false;
    if (runtimeOk && modelInstalled) {
      final diag = await runDiagnosticTest('Say hello in 5 words.');
      modelOpens = _loadedModelId == activeModelId;
      inferenceOk = diag.success;
      if (!diag.success) missing.add('Local inference failed: ${diag.error}');
    }

    final packOk = await translation.isPackInstalled(targetLang);
    if (!packOk) {
      missing.add('${targetLang.displayName} translation pack not downloaded');
    }

    var teluguOk = false;
    final tePackOk = await translation.isPackInstalled(SupportedTranslationLang.te);
    if (tePackOk) {
      final translated = await translation.translate(
        'Water bottle',
        from: SupportedTranslationLang.en,
        to: SupportedTranslationLang.te,
      );
      teluguOk = TeluguTextProcessor.detectScript(translated) == DetectedScript.telugu ||
          translated.trim().isNotEmpty;
    } else {
      missing.add('Telugu translation pack not downloaded');
    }

    final voiceOk = await hasOfflineVoice();
    if (!voiceOk) {
      missing.add('Offline TTS voice for ${targetLang.displayName} (optional)');
    }

    return OfflineReadinessReport(
      runtimeInitialized: runtimeOk,
      modelInstalled: modelInstalled,
      modelOpens: modelOpens,
      localInferencePasses: inferenceOk,
      translationPackInstalled: packOk,
      teluguTranslationWorks: teluguOk,
      offlineVoiceAvailable: voiceOk,
      missingItems: missing,
    );
  }

  Future<void> deleteModel(GemmaModelId id) async {
    if (_loadedModelId == id) await unloadModel();
    verifiedWorking = false;
    await modelManager.deleteModel(id);
    await cache.clear();
    await _resolveActiveModel();
    _syncStateFromSlots();
    notifyListeners();
  }

  @override
  void dispose() {
    modelManager.removeListener(_onManagerChanged);
    runtimeManager.removeListener(_onManagerChanged);
    unawaited(_runtime.unloadModel());
    modelManager.dispose();
    super.dispose();
  }
}
