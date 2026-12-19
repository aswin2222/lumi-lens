import 'dart:convert';

import 'gemma_status.dart';

/// Where an object explanation or Q&A answer came from.
enum AiResponseSource {
  gemmaLive,
  gemmaCached,
  builtinFallback,
}

/// Structured educational info for a recognized object.
class GemmaObjectInfo {
  const GemmaObjectInfo({
    required this.description,
    required this.use,
    required this.fact,
    this.source = AiResponseSource.gemmaLive,
    this.modelId = 'gemma-3-270m-it-q8',
  });

  final String description;
  final String use;
  final String fact;
  final AiResponseSource source;
  final String modelId;

  Map<String, dynamic> toJson() => {
        'description': description,
        'use': use,
        'fact': fact,
        'source': source.name,
        'modelId': modelId,
      };

  static GemmaObjectInfo fromJson(Map<String, dynamic> json) => GemmaObjectInfo(
        description: (json['description'] as String? ?? '').trim(),
        use: (json['use'] as String? ?? '').trim(),
        fact: (json['fact'] as String? ?? '').trim(),
        source: AiResponseSource.values.asNameMap()[json['source']] ??
            AiResponseSource.gemmaCached,
        modelId: (json['modelId'] as String? ?? 'gemma-3-270m-it-q8'),
      );
}

/// Result of a live diagnostic or benchmark run.
class GemmaDiagnosticResult {
  const GemmaDiagnosticResult({
    required this.success,
    required this.output,
    required this.loadDurationMs,
    required this.inferenceDurationMs,
    required this.backend,
    this.ttftMs,
    this.tokensPerSec,
    this.generatedTokens = 0,
    this.modelId = '',
    this.error,
  });

  final bool success;
  final String output;
  final int loadDurationMs;
  final int inferenceDurationMs;
  final int? ttftMs;
  final double? tokensPerSec;
  final int generatedTokens;
  final String modelId;
  final GemmaBackend backend;
  final String? error;
}

/// Parses and repairs JSON output from Gemma 3 1B IT without ever throwing.
class GemmaResponseParser {
  const GemmaResponseParser._();

  static const _maxFieldLength = 260;

  static GemmaObjectInfo? parseObjectInfo(String raw) {
    final cleaned = _extractJsonObject(raw);
    if (cleaned == null) return null;
    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is! Map) return null;
      final desc = _cleanSentence(decoded['description']?.toString() ?? '');
      final use = _cleanSentence(decoded['use']?.toString() ?? '');
      final fact = _cleanSentence(
        (decoded['fact'] ?? decoded['fun_fact'])?.toString() ?? '',
      );
      if (desc.isEmpty) return null;
      return GemmaObjectInfo(
        description: desc,
        use: use,
        fact: fact,
        source: AiResponseSource.gemmaLive,
      );
    } catch (_) {
      return null;
    }
  }

  /// Cleans plain-text fallback when JSON fails.
  static GemmaObjectInfo? parsePlainTextFallback(String raw) {
    final text = raw
        .replaceAll(RegExp(r'```[a-zA-Z]*'), '')
        .replaceAll('```', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.length < 8) return null;
    if (text.startsWith('{') && text.endsWith('}')) return null;
    final clipped =
        text.length > _maxFieldLength ? '${text.substring(0, _maxFieldLength).trim()}…' : text;
    return GemmaObjectInfo(
      description: clipped,
      use: '',
      fact: '',
      source: AiResponseSource.gemmaLive,
    );
  }

  static String cleanAnswerText(String raw) {
    var s = raw
        .replaceAll(RegExp(r'```[a-zA-Z]*'), '')
        .replaceAll('```', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (s.length > 420) {
      s = '${s.substring(0, 420).trim()}…';
    }
    return s;
  }

  static String? _extractJsonObject(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return null;
    s = s.replaceAll('“', '"').replaceAll('”', '"').replaceAll("’", "'");
    final start = s.indexOf('{');
    final end = s.lastIndexOf('}');
    if (start < 0 || end <= start) return null;
    var candidate = s.substring(start, end + 1);
    // Repair trailing commas before closing brace.
    candidate = candidate.replaceAll(RegExp(r',\s*}'), '}');
    return candidate;
  }

  static String _cleanSentence(String s) {
    final normalized = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) return '';
    if (normalized.length <= _maxFieldLength) return normalized;
    return '${normalized.substring(0, _maxFieldLength).trim()}…';
  }
}
