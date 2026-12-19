import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'gemma_response.dart';
import 'gemma_status.dart';

/// Bounded local cache of Gemma object explanations keyed by
/// (label, language, modelId, promptVersion).
class GemmaCache {
  GemmaCache({SharedPreferences? prefs}) : _prefs = prefs;

  static const _prefsKey = 'gemma_object_cache_v1';
  static const _maxEntries = 80;

  SharedPreferences? _prefs;
  final Map<String, GemmaObjectInfo> _mem = {};
  bool _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    final p = _prefs ??= await SharedPreferences.getInstance();
    final raw = p.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        if (entry.value is Map<String, dynamic>) {
          _mem[entry.key] = GemmaObjectInfo.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
    } catch (_) {
      _mem.clear();
    }
  }

  static String makeKey(String label, String langCode, {String modelId = 'gemma-3-270m-it-q8'}) =>
      '${label.trim().toLowerCase()}|$langCode|$modelId|v${GemmaModelSpec.promptVersion}';

  Future<GemmaObjectInfo?> get(String label, String langCode, {String modelId = 'gemma-3-270m-it-q8'}) async {
    await _ensureLoaded();
    final hit = _mem[makeKey(label, langCode, modelId: modelId)];
    if (hit == null) return null;
    return GemmaObjectInfo(
      description: hit.description,
      use: hit.use,
      fact: hit.fact,
      source: AiResponseSource.gemmaCached,
      modelId: hit.modelId,
    );
  }

  Future<void> put(String label, String langCode, GemmaObjectInfo info) async {
    await _ensureLoaded();
    final key = makeKey(label, langCode, modelId: info.modelId);
    _mem.remove(key);
    _mem[key] = GemmaObjectInfo(
      description: info.description,
      use: info.use,
      fact: info.fact,
      source: AiResponseSource.gemmaCached,
      modelId: info.modelId,
    );
    while (_mem.length > _maxEntries) {
      _mem.remove(_mem.keys.first);
    }
    await _persist();
  }

  Future<void> clear() async {
    await _ensureLoaded();
    _mem.clear();
    await _persist();
  }

  Future<void> _persist() async {
    final p = _prefs ??= await SharedPreferences.getInstance();
    final encoded = jsonEncode({
      for (final e in _mem.entries) e.key: e.value.toJson(),
    });
    await p.setString(_prefsKey, encoded);
  }
}
