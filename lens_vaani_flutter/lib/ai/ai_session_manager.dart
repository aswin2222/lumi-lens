import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'scan_context_builder.dart';

/// Displayable + model-context Q&A turn for a single scan session.
class SessionQnaEntry {
  const SessionQnaEntry({
    required this.question,
    required this.answer,
    required this.englishQuestion,
    required this.englishAnswer,
  });

  final String question;
  final String answer;
  final String englishQuestion;
  final String englishAnswer;
}

/// Manages per-scan Q&A session state, conversation history, and inactivity-based
/// model resource release.
class AiSessionManager extends ChangeNotifier {
  AiSessionManager({
    this.inactivityTimeout = const Duration(minutes: 2),
    this.maxHistoryTurns = 6,
    Future<void> Function()? onInactivityUnload,
  }) : _onInactivityUnload = onInactivityUnload;

  final Duration inactivityTimeout;
  final int maxHistoryTurns;
  final Future<void> Function()? _onInactivityUnload;

  static const _uuid = Uuid();

  String _sessionId = '';
  ScanObservation? _observation;
  final List<SessionQnaEntry> _entries = [];
  Timer? _idleTimer;

  String get sessionId => _sessionId;
  ScanObservation? get observation => _observation;
  List<SessionQnaEntry> get entries => List.unmodifiable(_entries);
  bool get hasActiveSession => _sessionId.isNotEmpty && _observation != null;

  List<QnaTurn> get modelHistory => _entries
      .map((e) => QnaTurn(question: e.englishQuestion, answer: e.englishAnswer))
      .toList(growable: false);

  /// Starts a fresh scan session, clearing all previous object context and
  /// conversation history so prior scans never leak into new questions.
  String startNewScan(ScanObservation observation) {
    _idleTimer?.cancel();
    _sessionId = _uuid.v4();
    _observation = observation;
    _entries.clear();
    notifyListeners();
    return _sessionId;
  }

  /// Updates the current scan's observation (e.g., if OCR or position updates)
  /// without resetting the active session.
  void updateObservation(ScanObservation observation) {
    if (_sessionId.isEmpty) {
      startNewScan(observation);
      return;
    }
    _observation = observation;
    notifyListeners();
  }

  void addTurn(SessionQnaEntry entry) {
    _entries.add(entry);
    if (_entries.length > maxHistoryTurns) {
      _entries.removeAt(0);
    }
    touchActivity();
    notifyListeners();
  }

  void clearConversation() {
    _entries.clear();
    notifyListeners();
  }

  /// Resets the inactivity timer; when it expires, releases Gemma weights.
  void touchActivity() {
    _idleTimer?.cancel();
    if (inactivityTimeout <= Duration.zero) return;
    _idleTimer = Timer(inactivityTimeout, () {
      final unload = _onInactivityUnload;
      if (unload != null) {
        unawaited(unload());
      }
    });
  }

  void cancelIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  /// Ends the Scan Q&A session and releases model resources if loaded.
  Future<void> closeSession() async {
    cancelIdleTimer();
    _sessionId = '';
    _observation = null;
    _entries.clear();
    notifyListeners();
    final unload = _onInactivityUnload;
    if (unload != null) {
      await unload();
    }
  }

  @override
  void dispose() {
    cancelIdleTimer();
    super.dispose();
  }
}
