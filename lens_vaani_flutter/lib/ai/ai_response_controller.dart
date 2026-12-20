import 'package:flutter/foundation.dart';

/// Processing phases displayed to the user during Scan Q&A.
enum QnaPhase {
  idle,
  loadingModel,
  understanding,
  generating,
  cancelled,
  error,
}

/// Manages active Q&A generation state, streaming text, cancellation tokens,
/// and user-facing status messages.
class AiResponseController extends ChangeNotifier {
  QnaPhase _phase = QnaPhase.idle;
  String _streamingText = '';
  String? _errorMessage;
  int _runToken = 0;

  QnaPhase get phase => _phase;
  String get streamingText => _streamingText;
  String? get errorMessage => _errorMessage;
  int get runToken => _runToken;

  bool get isBusy =>
      _phase == QnaPhase.loadingModel ||
      _phase == QnaPhase.understanding ||
      _phase == QnaPhase.generating;

  int beginRun() {
    _runToken++;
    _streamingText = '';
    _errorMessage = null;
    _phase = QnaPhase.understanding;
    notifyListeners();
    return _runToken;
  }

  void setPhase(int token, QnaPhase next) {
    if (token != _runToken) return;
    _phase = next;
    notifyListeners();
  }

  void updateStreaming(int token, String text) {
    if (token != _runToken) return;
    _phase = QnaPhase.generating;
    _streamingText = text;
    notifyListeners();
  }

  void complete(int token) {
    if (token != _runToken) return;
    _phase = QnaPhase.idle;
    _streamingText = '';
    notifyListeners();
  }

  void fail(int token, String message) {
    if (token != _runToken) return;
    _phase = QnaPhase.error;
    _errorMessage = message;
    _streamingText = '';
    notifyListeners();
  }

  int cancel() {
    _runToken++;
    if (isBusy) {
      _phase = QnaPhase.cancelled;
    } else {
      _phase = QnaPhase.idle;
    }
    _streamingText = '';
    notifyListeners();
    return _runToken;
  }

  void reset() {
    _runToken++;
    _phase = QnaPhase.idle;
    _streamingText = '';
    _errorMessage = null;
    notifyListeners();
  }
}
