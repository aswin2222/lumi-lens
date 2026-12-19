/// Supported on-device Gemma models.
enum GemmaModelId {
  gemma3_270m,
  gemma3_1b,
}

/// User-configurable AI performance mode.
enum AiPerformanceMode {
  fast('Fast (270M)', 'Lightweight & low-latency default for 4-8 GB phones'),
  advanced('Advanced (1B)', 'Richer reasoning when sufficient RAM is free'),
  automatic('Automatic', 'Selects 270M or 1B from real device RAM & thermals');

  const AiPerformanceMode(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

/// Lifecycle state of an individual model or active AI runtime.
enum GemmaLifecycleState {
  notInstalled('Not installed'),
  downloading('Downloading'),
  paused('Paused'),
  verifying('Verifying'),
  registering('Registering'),
  ready('Ready'),
  loading('Loading'),
  running('Running'),
  recoverableError('Recoverable error');

  const GemmaLifecycleState(this.label);
  final String label;
}

enum GemmaBackend {
  unknown('Unknown'),
  gpu('GPU (LiteRT-LM)'),
  cpu('CPU (LiteRT-LM)'),
  npu('NPU (LiteRT-LM)');

  const GemmaBackend(this.label);
  final String label;
}

/// Specification for a pinned LiteRT-LM `.litertlm` model.
class GemmaModelSpec {
  const GemmaModelSpec({
    required this.id,
    required this.modelId,
    required this.displayName,
    required this.architecture,
    required this.quantization,
    required this.filename,
    required this.repo,
    required this.revision,
    required this.downloadUrl,
    required this.license,
    required this.expectedSizeBytes,
    required this.expectedSha256,
    required this.minRequiredFreeBytes,
    required this.contextBudgetTokens,
    required this.maxDescriptionOutputTokens,
    required this.maxQaOutputTokens,
    required this.temperature,
  });

  final GemmaModelId id;
  final String modelId;
  final String displayName;
  final String architecture;
  final String quantization;
  final String filename;
  final String repo;
  final String revision;
  final String downloadUrl;
  final String license;
  final int expectedSizeBytes;
  final String expectedSha256;
  final int minRequiredFreeBytes;
  final int contextBudgetTokens;
  final int maxDescriptionOutputTokens;
  final int maxQaOutputTokens;
  final double temperature;

  static const int promptVersion = 2;

  /// Primary lightweight model: Gemma 3 270M IT (Q8, ~304 MB).
  static const gemma3_270m = GemmaModelSpec(
    id: GemmaModelId.gemma3_270m,
    modelId: 'gemma-3-270m-it-q8',
    displayName: 'Gemma 3 270M IT',
    architecture: 'Gemma 3 (270M, Instruction-Tuned)',
    quantization: '8-bit (Q8) LiteRT-LM',
    filename: 'gemma3-270m-it-q8.litertlm',
    repo: 'litert-community/gemma-3-270m-it',
    revision: '9d2093270fb5aa49a986b49b5779d763dde7b630',
    downloadUrl:
        'https://huggingface.co/litert-community/gemma-3-270m-it/resolve/'
        '9d2093270fb5aa49a986b49b5779d763dde7b630/'
        'gemma3-270m-it-q8.litertlm',
    license: 'Gemma Terms of Use (license:gemma)',
    expectedSizeBytes: 304005120,
    expectedSha256:
        '757e9119fa5bd667a2774fb470ac4afcd3190a21c677f8e69a5d6bc908abdd63',
    minRequiredFreeBytes: 360 * 1024 * 1024,
    contextBudgetTokens: 1024,
    maxDescriptionOutputTokens: 128,
    maxQaOutputTokens: 128,
    temperature: 0.25,
  );

  /// Optional advanced model: Gemma 3 1B IT (Q4, ~584 MB).
  static const gemma3_1b = GemmaModelSpec(
    id: GemmaModelId.gemma3_1b,
    modelId: 'gemma-3-1b-it-q4',
    displayName: 'Gemma 3 1B IT Q4',
    architecture: 'Gemma 3 (1B, Instruction-Tuned)',
    quantization: '4-bit (Q4) LiteRT-LM',
    filename: 'Gemma3-1B-IT_multi-prefill-seq_q4_ekv4096.litertlm',
    repo: 'litert-community/Gemma3-1B-IT',
    revision: 'a9bd85643f05cdb1e5cd5af7ba4e74b0e8210ca0',
    downloadUrl:
        'https://huggingface.co/litert-community/Gemma3-1B-IT/resolve/'
        'a9bd85643f05cdb1e5cd5af7ba4e74b0e8210ca0/'
        'Gemma3-1B-IT_multi-prefill-seq_q4_ekv4096.litertlm',
    license: 'Gemma Terms of Use (license:gemma)',
    expectedSizeBytes: 584417280,
    expectedSha256:
        '1325ae366d31950f137c9c357b9fa89448b176d76998180c08ceaca78bba98be',
    minRequiredFreeBytes: 650 * 1024 * 1024,
    contextBudgetTokens: 1024,
    maxDescriptionOutputTokens: 192,
    maxQaOutputTokens: 192,
    temperature: 0.35,
  );

  static GemmaModelSpec of(GemmaModelId id) => switch (id) {
        GemmaModelId.gemma3_270m => gemma3_270m,
        GemmaModelId.gemma3_1b => gemma3_1b,
      };
}
