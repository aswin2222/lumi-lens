import 'dart:collection';
import 'dart:convert';

import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Supported offline translation languages backed by `google_mlkit_translation`.
/// Note: Malayalam is not included in `google_mlkit_translation` 1.0.3.
enum SupportedTranslationLang {
  en('English', TranslateLanguage.english),
  te('తెలుగు (Telugu)', TranslateLanguage.telugu),
  hi('हिन्दी (Hindi)', TranslateLanguage.hindi),
  ta('தமிழ் (Tamil)', TranslateLanguage.tamil),
  kn('ಕನ್ನಡ (Kannada)', TranslateLanguage.kannada),
  mr('मराठी (Marathi)', TranslateLanguage.marathi),
  bn('বাংলা (Bengali)', TranslateLanguage.bengali),
  gu('ગુજરાતી (Gujarati)', TranslateLanguage.gujarati),
  ur('اردو (Urdu)', TranslateLanguage.urdu);

  const SupportedTranslationLang(this.displayName, this.mlKit);
  final String displayName;
  final TranslateLanguage mlKit;
}

enum DetectedScript {
  telugu,
  devanagari,
  tamil,
  kannada,
  bengali,
  gujarati,
  arabicUrdu,
  latin,
  mixed,
  other,
}

/// Telugu-aware script detection, placeholder protection (URLs/emails/numbers),
/// and paragraph segmentation so ML Kit preserves Telugu Unicode & formatting.
class TeluguTextProcessor {
  const TeluguTextProcessor._();

  static final _urlOrEmail = RegExp(
    r'(https?:\/\/\S+|www\.\S+|\b[\w.+-]+@[\w-]+\.[\w.-]+\b)',
    caseSensitive: false,
  );
  static final _standaloneNumber = RegExp(r'(?<!\w)\d+(?:[.,:/-]\d+)*(?!\w)');

  static DetectedScript detectScript(String text) {
    var te = 0, hi = 0, ta = 0, kn = 0, bn = 0, gu = 0, ur = 0, lat = 0;
    for (final r in text.runes) {
      if (r >= 0x0C00 && r <= 0x0C7F) {
        te++;
      } else if (r >= 0x0900 && r <= 0x097F) {
        hi++;
      } else if (r >= 0x0B80 && r <= 0x0BFF) {
        ta++;
      } else if (r >= 0x0C80 && r <= 0x0CFF) {
        kn++;
      } else if (r >= 0x0980 && r <= 0x09FF) {
        bn++;
      } else if (r >= 0x0A80 && r <= 0x0AFF) {
        gu++;
      } else if (r >= 0x0600 && r <= 0x06FF) {
        ur++;
      } else if ((r >= 0x41 && r <= 0x5A) || (r >= 0x61 && r <= 0x7A)) {
        lat++;
      }
    }
    final counts = <DetectedScript, int>{
      DetectedScript.telugu: te,
      DetectedScript.devanagari: hi,
      DetectedScript.tamil: ta,
      DetectedScript.kannada: kn,
      DetectedScript.bengali: bn,
      DetectedScript.gujarati: gu,
      DetectedScript.arabicUrdu: ur,
      DetectedScript.latin: lat,
    };
    final nonZero = counts.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (nonZero.isEmpty) return DetectedScript.other;
    if (nonZero.length > 1 && nonZero[1].value >= 2 && nonZero[0].value < nonZero[1].value * 3) {
      return DetectedScript.mixed;
    }
    return nonZero.first.key;
  }

  static bool isAlreadyInTargetScript(String text, SupportedTranslationLang target) {
    final script = detectScript(text);
    return switch (target) {
      SupportedTranslationLang.te => script == DetectedScript.telugu,
      SupportedTranslationLang.hi || SupportedTranslationLang.mr =>
        script == DetectedScript.devanagari,
      SupportedTranslationLang.ta => script == DetectedScript.tamil,
      SupportedTranslationLang.kn => script == DetectedScript.kannada,
      SupportedTranslationLang.bn => script == DetectedScript.bengali,
      SupportedTranslationLang.gu => script == DetectedScript.gujarati,
      SupportedTranslationLang.ur => script == DetectedScript.arabicUrdu,
      SupportedTranslationLang.en => script == DetectedScript.latin,
    };
  }

  /// Replaces URLs, emails, and numbers with stable tokens before translation.
  static ({String masked, Map<String, String> tokens}) protectStructuredTokens(String text) {
    final tokens = <String, String>{};
    var idx = 0;
    var out = text.replaceAllMapped(_urlOrEmail, (m) {
      final key = 'XURL${idx++}X';
      tokens[key] = m.group(0)!;
      return key;
    });
    out = out.replaceAllMapped(_standaloneNumber, (m) {
      final key = 'XNUM${idx++}X';
      tokens[key] = m.group(0)!;
      return key;
    });
    return (masked: out, tokens: tokens);
  }

  static String restoreStructuredTokens(String text, Map<String, String> tokens) {
    var out = text;
    for (final entry in tokens.entries) {
      out = out.replaceAll(entry.key, entry.value);
    }
    return out;
  }

  /// Splits long paragraphs into sentence chunks while preserving line breaks.
  static List<String> segmentLines(String text) => text.split('\n');

  static List<String> segmentSentences(String line, {int maxChunkChars = 280}) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return const [''];
    if (trimmed.length <= maxChunkChars) return [trimmed];
    final parts = trimmed.split(RegExp(r'(?<=[.!?।॥])\s+'));
    final chunks = <String>[];
    final current = StringBuffer();
    for (final p in parts) {
      if (current.isNotEmpty && current.length + p.length + 1 > maxChunkChars) {
        chunks.add(current.toString().trim());
        current.clear();
      }
      if (current.isNotEmpty) current.write(' ');
      current.write(p);
    }
    if (current.isNotEmpty) chunks.add(current.toString().trim());
    return chunks;
  }
}

/// Abstract backend so unit tests can verify caching, segmentation, and
/// Telugu optimization without native ML Kit bindings.
abstract interface class TranslationBackend {
  Future<bool> isPackDownloaded(SupportedTranslationLang lang);
  Future<bool> downloadPack(SupportedTranslationLang lang);
  Future<bool> deletePack(SupportedTranslationLang lang);
  Future<String> translateRaw(
    String text, {
    required SupportedTranslationLang from,
    required SupportedTranslationLang to,
  });
  Future<void> dispose();
}

/// Native ML Kit translation backend that reuses `OnDeviceTranslator`
/// instances instead of recreating them on every call.
class MlKitTranslationBackend implements TranslationBackend {
  final _packs = OnDeviceTranslatorModelManager();
  final _pool = LinkedHashMap<String, OnDeviceTranslator>();
  static const _maxPoolSize = 4;

  @override
  Future<bool> isPackDownloaded(SupportedTranslationLang lang) async {
    if (lang == SupportedTranslationLang.en) return true;
    return _packs.isModelDownloaded(lang.mlKit.bcpCode);
  }

  @override
  Future<bool> downloadPack(SupportedTranslationLang lang) async {
    final enOk = await _packs.downloadModel(
      TranslateLanguage.english.bcpCode,
      isWifiRequired: false,
    );
    if (lang == SupportedTranslationLang.en) return enOk;
    final targetOk = await _packs.downloadModel(
      lang.mlKit.bcpCode,
      isWifiRequired: false,
    );
    return enOk && targetOk;
  }

  @override
  Future<bool> deletePack(SupportedTranslationLang lang) async {
    if (lang == SupportedTranslationLang.en) return false;
    final keys = _pool.keys
        .where((k) => k.contains('|${lang.name}') || k.contains('${lang.name}|'))
        .toList();
    for (final k in keys) {
      await _pool.remove(k)?.close();
    }
    return _packs.deleteModel(lang.mlKit.bcpCode);
  }

  Future<OnDeviceTranslator> _getTranslator(
    SupportedTranslationLang from,
    SupportedTranslationLang to,
  ) async {
    final key = '${from.name}|${to.name}';
    final existing = _pool.remove(key);
    if (existing != null) {
      _pool[key] = existing;
      return existing;
    }
    if (_pool.length >= _maxPoolSize) {
      final oldestKey = _pool.keys.first;
      await _pool.remove(oldestKey)?.close();
    }
    final created = OnDeviceTranslator(
      sourceLanguage: from.mlKit,
      targetLanguage: to.mlKit,
    );
    _pool[key] = created;
    return created;
  }

  @override
  Future<String> translateRaw(
    String text, {
    required SupportedTranslationLang from,
    required SupportedTranslationLang to,
  }) async {
    final translator = await _getTranslator(from, to);
    return translator.translateText(text);
  }

  @override
  Future<void> dispose() async {
    for (final t in _pool.values) {
      await t.close();
    }
    _pool.clear();
  }
}

/// Dedicated offline translation service with persistent LRU cache,
/// translator instance reuse, preloading, and Telugu Unicode optimization.
class OfflineTranslationService {
  OfflineTranslationService({
    TranslationBackend? backend,
    SharedPreferences? prefs,
  })  : _backend = backend ?? MlKitTranslationBackend(),
        _prefs = prefs;

  final TranslationBackend _backend;
  SharedPreferences? _prefs;

  static const _cachePrefsKey = 'offline_translation_cache_v1';
  static const _maxCacheEntries = 300;

  final _cache = LinkedHashMap<String, String>();
  bool _cacheLoaded = false;
  int? lastTranslationDurationMs;
  String? lastError;

  Future<void> _ensureCacheLoaded() async {
    if (_cacheLoaded) return;
    _cacheLoaded = true;
    final p = _prefs ??= await SharedPreferences.getInstance();
    final raw = p.getString(_cachePrefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      for (final e in map.entries) {
        if (e.value is String) _cache[e.key] = e.value as String;
      }
    } catch (_) {
      _cache.clear();
    }
  }

  Future<void> _persistCache() async {
    final p = _prefs ??= await SharedPreferences.getInstance();
    await p.setString(_cachePrefsKey, jsonEncode(_cache));
  }

  Future<bool> isPackInstalled(SupportedTranslationLang lang) =>
      _backend.isPackDownloaded(lang);

  Future<bool> downloadPack(SupportedTranslationLang lang) =>
      _backend.downloadPack(lang);

  Future<bool> deletePack(SupportedTranslationLang lang) =>
      _backend.deletePack(lang);

  /// Warms up translator instances for [lang] <-> English when packs exist.
  Future<void> warmUp(SupportedTranslationLang lang) async {
    if (lang == SupportedTranslationLang.en) return;
    try {
      if (!await isPackInstalled(lang)) return;
      await _backend.translateRaw('hello', from: SupportedTranslationLang.en, to: lang);
    } catch (_) {}
  }

  /// Translates [text] completely offline if required packs are installed.
  /// Never triggers an automatic pack download.
  Future<String> translate(
    String text, {
    required SupportedTranslationLang from,
    required SupportedTranslationLang to,
  }) async {
    final sw = Stopwatch()..start();
    final trimmed = text.trim();
    if (trimmed.isEmpty || from == to) {
      sw.stop();
      lastTranslationDurationMs = sw.elapsedMilliseconds;
      return text;
    }

    // Avoid re-translating text already in the target script.
    if (TeluguTextProcessor.isAlreadyInTargetScript(trimmed, to)) {
      sw.stop();
      lastTranslationDurationMs = sw.elapsedMilliseconds;
      return text;
    }

    await _ensureCacheLoaded();
    final cacheKey = '${from.name}|${to.name}|$trimmed';
    final hit = _cache.remove(cacheKey);
    if (hit != null) {
      _cache[cacheKey] = hit;
      sw.stop();
      lastTranslationDurationMs = sw.elapsedMilliseconds;
      return hit;
    }

    if (!await isPackInstalled(from) || !await isPackInstalled(to)) {
      sw.stop();
      lastTranslationDurationMs = sw.elapsedMilliseconds;
      lastError = 'Language pack missing for ${from.displayName} → ${to.displayName}.';
      return text;
    }

    try {
      final lines = TeluguTextProcessor.segmentLines(text);
      final translatedLines = <String>[];
      for (final line in lines) {
        if (line.trim().isEmpty) {
          translatedLines.add('');
          continue;
        }
        final sentences = TeluguTextProcessor.segmentSentences(line);
        final outParts = <String>[];
        for (final s in sentences) {
          if (s.isEmpty) continue;
          if (TeluguTextProcessor.isAlreadyInTargetScript(s, to)) {
            outParts.add(s);
            continue;
          }
          final protected = TeluguTextProcessor.protectStructuredTokens(s);
          final rawOut = await _backend.translateRaw(
            protected.masked,
            from: from,
            to: to,
          );
          outParts.add(TeluguTextProcessor.restoreStructuredTokens(rawOut, protected.tokens));
        }
        translatedLines.add(outParts.join(' '));
      }

      final result = translatedLines.join('\n').trim();
      if (result.isNotEmpty) {
        _cache[cacheKey] = result;
        while (_cache.length > _maxCacheEntries) {
          _cache.remove(_cache.keys.first);
        }
        await _persistCache();
      }
      lastError = null;
      sw.stop();
      lastTranslationDurationMs = sw.elapsedMilliseconds;
      return result.isNotEmpty ? result : text;
    } catch (e) {
      sw.stop();
      lastTranslationDurationMs = sw.elapsedMilliseconds;
      lastError = 'Translation error: $e';
      return text;
    }
  }

  Future<void> clearCache() async {
    await _ensureCacheLoaded();
    _cache.clear();
    await _persistCache();
  }

  Future<void> dispose() => _backend.dispose();
}
