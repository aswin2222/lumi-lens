import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

/// Centralized, race-free lifecycle manager for `FlutterEdgeAi` + `LiteRtLmEngine`.
///
/// Guarantees `FlutterEdgeAi.initialize(...)` completes before any model
/// registration, activation, or inference call, preventing
/// `Bad state: FlutterEdgeAi not initialized!`.
class EdgeAiRuntimeManager extends ChangeNotifier {
  EdgeAiRuntimeManager({Future<void> Function()? initializer})
      : _initializer = initializer ?? _defaultInitialize;

  static final EdgeAiRuntimeManager instance = EdgeAiRuntimeManager();

  final Future<void> Function() _initializer;

  bool _initialized = false;
  Future<void>? _inFlight;
  int? initDurationMs;
  String? lastError;

  bool get isInitialized => _initialized;
  bool get isInitializing => _inFlight != null;

  static Future<void> _defaultInitialize() => FlutterEdgeAi.initialize(
        inferenceEngines: const [LiteRtLmEngine()],
      );

  /// Ensures `FlutterEdgeAi` is initialized exactly once. Safe to call
  /// concurrently from startup, model manager, and inference service.
  Future<bool> ensureInitialized() async {
    if (_initialized) return true;
    final pending = _inFlight;
    if (pending != null) {
      await pending;
      return _initialized;
    }

    final completer = Completer<void>();
    _inFlight = completer.future;
    final sw = Stopwatch()..start();
    try {
      await _initializer();
      sw.stop();
      initDurationMs = sw.elapsedMilliseconds;
      _initialized = true;
      lastError = null;
      notifyListeners();
      return true;
    } catch (e) {
      sw.stop();
      initDurationMs = sw.elapsedMilliseconds;
      _initialized = false;
      lastError = 'Runtime initialization failed: $e';
      notifyListeners();
      return false;
    } finally {
      _inFlight = null;
      if (!completer.isCompleted) completer.complete();
    }
  }

  /// Clears error state and retries initialization cleanly.
  Future<bool> retryInitialization() async {
    _initialized = false;
    lastError = null;
    notifyListeners();
    return ensureInitialized();
  }
}
