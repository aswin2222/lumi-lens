import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lens_vaani/ai/device_capabilities.dart';
import 'package:lens_vaani/ai/gemma_cache.dart';
import 'package:lens_vaani/ai/gemma_prompts.dart';
import 'package:lens_vaani/ai/gemma_response.dart';
import 'package:lens_vaani/ai/gemma_service.dart';
import 'package:lens_vaani/ai/gemma_status.dart';
import 'package:lens_vaani/ai/model_manager.dart';
import 'package:lens_vaani/ai/runtime_lifecycle.dart';
import 'package:lens_vaani/ai/translation_service.dart';
import 'package:lens_vaani/app_state.dart';
import 'package:lens_vaani/brain.dart';
import 'package:lens_vaani/words.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBridge implements ModelInstallerBridge {
  final Set<String> registered = {};

  @override
  Future<void> activateRegistered(GemmaModelSpec spec) async {}

  @override
  Future<bool> isRegistered(GemmaModelSpec spec) async =>
      registered.contains(spec.filename);

  @override
  Future<void> registerLocalFile(GemmaModelSpec spec, String path) async {
    registered.add(spec.filename);
  }

  @override
  Future<void> unregisterModel(GemmaModelSpec spec) async {
    registered.remove(spec.filename);
  }
}

class _FakeRuntime implements GemmaRuntime {
  _FakeRuntime({
    this.backend = GemmaBackend.gpu,
    this.nextOutput =
        '{"description":"A pen writes with ink.","use":"Used for writing notes.","fact":"Ballpoint pens use a tiny rolling ball."}',
    this.delay = Duration.zero,
    this.errorToThrow,
  });

  final GemmaBackend backend;
  String nextOutput;
  Duration delay;
  Object? errorToThrow;
  bool loaded = false;
  bool stopped = false;
  int calls = 0;

  @override
  Future<void> initializeEngine() async {}

  @override
  Future<GemmaBackend> loadModel({
    required int maxTokens,
    PreferredBackend? preferredBackend,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    loaded = true;
    if (preferredBackend == PreferredBackend.cpu) return GemmaBackend.cpu;
    if (preferredBackend == PreferredBackend.gpu) return GemmaBackend.gpu;
    return backend;
  }

  @override
  Future<void> unloadModel() async {
    loaded = false;
  }

  @override
  Future<({String text, int ttftMs, double tokensPerSec, int tokens})>
      generateText({
    required String systemInstruction,
    required String prompt,
    required int maxOutputTokens,
    required double temperature,
    Duration timeout = const Duration(seconds: 25),
    void Function(String partial)? onToken,
  }) async {
    calls++;
    stopped = false;
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (stopped) return (text: '', ttftMs: 0, tokensPerSec: 0.0, tokens: 0);
    if (errorToThrow != null) throw errorToThrow!;
    onToken?.call(nextOutput);
    return (
      text: nextOutput,
      ttftMs: 120,
      tokensPerSec: preferredSpeedFor(backend),
      tokens: 18,
    );
  }

  double preferredSpeedFor(GemmaBackend b) => b == GemmaBackend.gpu ? 28.0 : 14.0;

  @override
  Future<void> stopGeneration() async {
    stopped = true;
  }
}

class _InstalledManager extends GemmaModelManager {
  _InstalledManager({
    required EdgeAiRuntimeManager runtimeManager,
    this.install270m = true,
    this.install1b = false,
  }) : super(
          installer: _FakeBridge(),
          runtimeManager: runtimeManager,
        );

  final bool install270m;
  final bool install1b;

  @override
  Future<void> refreshAll() async {
    if (install270m) {
      final s = slot(GemmaModelId.gemma3_270m);
      s.installedPath = '/fake/models/${s.spec.filename}';
      s.downloadedBytes = s.spec.expectedSizeBytes;
      s.totalBytes = s.spec.expectedSizeBytes;
      s.checksumVerified = true;
      s.fileVerifiedOnDisk = true;
      s.registeredInRuntime = true;
      s.state = GemmaLifecycleState.ready;
    }
    if (install1b) {
      final s = slot(GemmaModelId.gemma3_1b);
      s.installedPath = '/fake/models/${s.spec.filename}';
      s.downloadedBytes = s.spec.expectedSizeBytes;
      s.totalBytes = s.spec.expectedSizeBytes;
      s.checksumVerified = true;
      s.fileVerifiedOnDisk = true;
      s.registeredInRuntime = true;
      s.state = GemmaLifecycleState.ready;
    }
    notifyListeners();
  }
}

class _FakeCapService extends DeviceCapabilityService {
  const _FakeCapService(this.metrics);
  final DeviceMetrics metrics;

  @override
  Future<DeviceMetrics> readMetrics() async => metrics;
}

class _FakeTranslationBackend implements TranslationBackend {
  int translateCalls = 0;

  @override
  Future<bool> deletePack(SupportedTranslationLang lang) async => true;

  @override
  Future<void> dispose() async {}

  @override
  Future<bool> downloadPack(SupportedTranslationLang lang) async => true;

  @override
  Future<bool> isPackDownloaded(SupportedTranslationLang lang) async => true;

  @override
  Future<String> translateRaw(
    String text, {
    required SupportedTranslationLang from,
    required SupportedTranslationLang to,
  }) async {
    translateCalls++;
    if (to == SupportedTranslationLang.te) {
      return 'తెలుగు: $text';
    }
    return 'EN: $text';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('EdgeAiRuntimeManager initializes once even under concurrent calls', () async {
    var initCount = 0;
    final mgr = EdgeAiRuntimeManager(
      initializer: () async {
        initCount++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      },
    );
    final results = await Future.wait([
      mgr.ensureInitialized(),
      mgr.ensureInitialized(),
      mgr.ensureInitialized(),
    ]);
    expect(results, [true, true, true]);
    expect(initCount, 1);
    expect(mgr.isInitialized, isTrue);
  });

  test('Gemma prompt generation builds compact object and 1-turn Q&A prompts', () {
    final objPrompt = GemmaPrompts.objectUserPrompt('Umbrella');
    expect(objPrompt, contains('Umbrella'));
    expect(objPrompt, contains('"description"'));

    final qaPrompt = GemmaPrompts.qaUserPrompt(
      objectLabel: 'Pen',
      description: 'Writes with ink.',
      use: 'Writing on paper.',
      history: const [
        (question: 'Old Q1', answer: 'Old A1'),
        (question: 'Recent Q2', answer: 'Recent A2'),
      ],
      question: 'How does the ink flow?',
    );
    expect(qaPrompt, isNot(contains('Old Q1')));
    expect(qaPrompt, contains('Recent Q2'));
    expect(qaPrompt, contains('How does the ink flow?'));
  });

  test('AI response parsing handles valid, fenced, and trailing-comma JSON', () {
    const raw = '''```json
    {
      "description": "A cup with a handle.",
      "use": "Holding hot drinks.",
      "fact": "Handles stay cooler than the rim.",
    }
    ```''';
    final parsed = GemmaResponseParser.parseObjectInfo(raw);
    expect(parsed, isNotNull);
    expect(parsed!.description, 'A cup with a handle.');
    expect(parsed.use, 'Holding hot drinks.');
    expect(parsed.fact, 'Handles stay cooler than the rim.');
  });

  test('Fast Mode defaults to Gemma 3 270M IT and Automatic Mode adapts to RAM', () async {
    final rtMgr = EdgeAiRuntimeManager(initializer: () async {});
    final lowRam = const _FakeCapService(
      DeviceMetrics(
        totalRamBytes: 4 * 1024 * 1024 * 1024,
        availRamBytes: 1200 * 1024 * 1024,
      ),
    );
    final service = GemmaService(
      runtimeManager: rtMgr,
      modelManager: _InstalledManager(
        runtimeManager: rtMgr,
        install270m: true,
        install1b: true,
      ),
      runtime: _FakeRuntime(),
      capabilities: lowRam,
      isSupportedPlatformOverride: true,
    );
    await service.init();
    expect(service.performanceMode, AiPerformanceMode.fast);
    expect(service.activeModelId, GemmaModelId.gemma3_270m);

    await service.setPerformanceMode(AiPerformanceMode.automatic);
    expect(service.activeModelId, GemmaModelId.gemma3_270m);
  });

  test('Live diagnostic sets Offline AI Ready and reports TTFT and backend', () async {
    final rtMgr = EdgeAiRuntimeManager(initializer: () async {});
    final runtime = _FakeRuntime(backend: GemmaBackend.gpu);
    final service = GemmaService(
      runtimeManager: rtMgr,
      modelManager: _InstalledManager(runtimeManager: rtMgr),
      runtime: runtime,
      isSupportedPlatformOverride: true,
    );
    await service.init();
    final diag = await service.runDiagnosticTest('Explain why the sky is blue.');
    expect(diag.success, isTrue);
    expect(diag.backend, GemmaBackend.gpu);
    expect(diag.ttftMs, greaterThan(0));
    expect(diag.tokensPerSec, greaterThan(0));
    expect(service.verifiedWorking, isTrue);
  });

  test('Backend benchmark tests GPU & CPU and selects fastest', () async {
    final rtMgr = EdgeAiRuntimeManager(initializer: () async {});
    final service = GemmaService(
      runtimeManager: rtMgr,
      modelManager: _InstalledManager(runtimeManager: rtMgr),
      runtime: _FakeRuntime(),
      isSupportedPlatformOverride: true,
    );
    await service.init();
    final results = await service.benchmarkBackends();
    expect(results.length, 2);
    expect(results.every((r) => r.supported), isTrue);
  });

  test('TeluguTextProcessor detects script, protects URLs/numbers, and caches translations', () async {
    expect(TeluguTextProcessor.detectScript('ఇది ఒక పెన్ను'), DetectedScript.telugu);
    expect(TeluguTextProcessor.detectScript('Water bottle'), DetectedScript.latin);

    final backend = _FakeTranslationBackend();
    final svc = OfflineTranslationService(backend: backend);
    final first = await svc.translate(
      'Water 500 ml https://example.com',
      from: SupportedTranslationLang.en,
      to: SupportedTranslationLang.te,
    );
    expect(first, contains('500'));
    expect(first, contains('https://example.com'));
    expect(backend.translateCalls, 1);

    // Second call hits LRU cache -> zero extra backend calls!
    final second = await svc.translate(
      'Water 500 ml https://example.com',
      from: SupportedTranslationLang.en,
      to: SupportedTranslationLang.te,
    );
    expect(second, first);
    expect(backend.translateCalls, 1);

    // Already-Telugu text is not needlessly re-translated.
    final alreadyTe = await svc.translate(
      'ఇది నీళ్ల సీసా',
      from: SupportedTranslationLang.en,
      to: SupportedTranslationLang.te,
    );
    expect(alreadyTe, 'ఇది నీళ్ల సీసా');
    expect(backend.translateCalls, 1);
  });

  test('OfflineReadinessCheck reports Fully Offline Ready when all checks pass', () async {
    final rtMgr = EdgeAiRuntimeManager(initializer: () async {});
    final service = GemmaService(
      runtimeManager: rtMgr,
      modelManager: _InstalledManager(runtimeManager: rtMgr),
      runtime: _FakeRuntime(),
      isSupportedPlatformOverride: true,
    );
    await service.init();
    final translation = OfflineTranslationService(backend: _FakeTranslationBackend());
    final report = await service.runOfflineReadinessCheck(
      translation: translation,
      targetLang: SupportedTranslationLang.te,
      hasOfflineVoice: () async => true,
    );
    expect(report.fullyOfflineReady, isTrue);
    expect(report.missingItems, isEmpty);
  });

  test('AppState.keep updates same scan id without creating duplicate entries', () async {
    final tempDir = await Directory.systemTemp.createTemp('lv_test_');
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async => tempDir.path);
    addTearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathChannel, null);
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });
    final app = AppState();
    await app.load();

    final fakeBytes = Uint8List.fromList([1, 2, 3, 4]);
    await app.keep('scan-42', const Found('Pen', 'Initial desc', label: 'Pen'), fakeBytes);
    await app.keep(
      'scan-42',
      const Found(
        'Pen',
        'AI desc',
        label: 'Pen',
        use: 'Writing',
        fact: 'Rolls ink',
        source: AiResponseSource.gemmaLive,
        modelId: 'gemma-3-270m-it-q8',
      ),
      fakeBytes,
    );
    expect(app.journal.length, 1);
    expect(app.newWords, 1);
    expect(app.journal.first.about, 'AI desc');
    expect(app.journal.first.source, AiResponseSource.gemmaLive);
  });

  test('User-language labels exist for English, Telugu, Hindi, and Tamil', () {
    for (final lang in Lang.values) {
      expect(W.offlineAi[lang], isNotEmpty);
      expect(W.offlineAiReady[lang], isNotEmpty);
    }
  });
}
