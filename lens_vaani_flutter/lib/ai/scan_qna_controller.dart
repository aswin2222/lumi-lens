import 'dart:async';

import 'package:flutter/foundation.dart';

import '../brain.dart';
import 'ai_response_controller.dart';
import 'ai_session_manager.dart';
import 'gemma_service.dart';
import 'scan_context_builder.dart';
import 'translation_service.dart';

/// Result returned by [ScanQnaController.askQuestion].
class QnaAskResult {
  const QnaAskResult({
    this.answer,
    this.errorMessage,
    this.modelMissing = false,
    this.cancelled = false,
  });

  final String? answer;
  final String? errorMessage;
  final bool modelMissing;
  final bool cancelled;

  bool get isSuccess => answer != null && answer!.isNotEmpty;
}

/// Exclusive coordinator for Scan Q&A (text chat + dedicated Q&A microphone).
///
/// Enforces lazy initialization, per-scan session isolation, structured visual
/// context building, streaming generation, cancellation, and automatic resource
/// release when Scan Q&A closes or goes idle.
class ScanQnaController extends ChangeNotifier {
  ScanQnaController({
    required GemmaService gemma,
    required OfflineTranslationService translation,
    Duration inactivityTimeout = const Duration(minutes: 2),
  })  : _gemma = gemma,
        _translation = translation,
        response = AiResponseController(),
        session = AiSessionManager(
          inactivityTimeout: inactivityTimeout,
          onInactivityUnload: gemma.unloadModel,
        ) {
    response.addListener(notifyListeners);
    session.addListener(notifyListeners);
  }

  final GemmaService _gemma;
  final OfflineTranslationService _translation;
  final AiResponseController response;
  final AiSessionManager session;

  GemmaService get gemma => _gemma;

  static SupportedTranslationLang _toSupported(Lang lang) => switch (lang) {
        Lang.en => SupportedTranslationLang.en,
        Lang.te => SupportedTranslationLang.te,
        Lang.hi => SupportedTranslationLang.hi,
        Lang.ta => SupportedTranslationLang.ta,
      };

  static Lang? _detectRequestedReplyLang(String question, Lang appLang) {
    final lower = question.toLowerCase();
    if (lower.contains('in telugu') || lower.contains('telugu')) return Lang.te;
    if (lower.contains('in hindi') || lower.contains('hindi')) return Lang.hi;
    if (lower.contains('in tamil') || lower.contains('tamil')) return Lang.ta;
    if (lower.contains('in english')) return Lang.en;
    return appLang;
  }

  /// Starts a fresh scan session without touching or loading Gemma.
  Future<void> startNewScan(ScanObservation observation) async {
    await cancelGeneration();
    response.reset();
    session.startNewScan(observation);
  }

  /// Updates the current scan's observation (e.g., OCR text) without clearing Q&A.
  void updateObservation(ScanObservation observation) {
    session.updateObservation(observation);
  }

  Future<QnaAskResult> askQuestion({
    required String rawQuestion,
    required Lang appLang,
    String? displayObjectName,
    bool Function(String question, String objectName)? isEcho,
  }) async {
    final question = rawQuestion.trim();
    if (question.isEmpty) {
      return const QnaAskResult(errorMessage: 'Please enter or speak a question.');
    }

    final obs = session.observation;
    if (obs == null) {
      return const QnaAskResult(
        errorMessage: 'Scan an object first so Lumi Lens has context to answer.',
      );
    }

    if (isEcho != null &&
        displayObjectName != null &&
        displayObjectName.isNotEmpty &&
        isEcho(question, displayObjectName)) {
      final praise = _praise[appLang]!;
      session.addTurn(SessionQnaEntry(
        question: question,
        answer: praise,
        englishQuestion: question,
        englishAnswer: praise,
      ));
      return QnaAskResult(answer: praise);
    }

    final token = response.beginRun();
    session.cancelIdleTimer();

    try {
      // Lazy initialization on first explicit Q&A request.
      if (!_gemma.isInitialized || !_gemma.isModelLoaded) {
        response.setPhase(token, QnaPhase.loadingModel);
      }
      await _gemma.init();
      if (token != response.runToken) {
        return const QnaAskResult(cancelled: true);
      }

      if (!_gemma.isSupportedDevice) {
        final msg = _gemma.lastError ??
            'On-device Gemma 3 1B IT Q4 requires an Android ARM64 device.';
        response.fail(token, msg);
        return QnaAskResult(errorMessage: msg);
      }

      if (!_gemma.isModelInstalled) {
        const msg =
            'Gemma 3 1B IT Q4 is not installed. Open Offline AI settings to download or import it.';
        response.fail(token, msg);
        return const QnaAskResult(errorMessage: msg, modelMissing: true);
      }

      if (!_gemma.isModelLoaded) {
        final loaded = await _gemma.ensureLoaded();
        if (token != response.runToken) {
          return const QnaAskResult(cancelled: true);
        }
        if (!loaded) {
          final msg = _gemma.lastError ??
              'Could not load Gemma 3 1B IT Q4. Check available memory and try again.';
          response.fail(token, msg);
          return QnaAskResult(errorMessage: msg);
        }
      }

      response.setPhase(token, QnaPhase.understanding);

      final englishQuestion = appLang == Lang.en
          ? question
          : await _translation.translate(
              question,
              from: _toSupported(appLang),
              to: SupportedTranslationLang.en,
            );
      if (token != response.runToken) {
        return const QnaAskResult(cancelled: true);
      }

      final replyLang = _detectRequestedReplyLang(englishQuestion, appLang) ?? appLang;
      final ctx = ScanContextBuilder.build(
        observation: obs,
        question: englishQuestion,
        history: session.modelHistory,
        requestedLanguageName: replyLang == Lang.en ? null : replyLang.label,
      );

      final spec = _gemma.activeSpec;
      final maxOut = ctx.wantsDetailedAnswer
          ? spec.maxDetailedOutputTokens
          : spec.maxQaOutputTokens;

      final englishAnswer = await _gemma.answerWithContext(
        systemInstruction: ctx.systemInstruction,
        prompt: ctx.userPrompt,
        maxOutputTokens: maxOut,
        temperature: spec.temperature,
        onToken: replyLang == Lang.en
            ? (partial) => response.updateStreaming(token, partial)
            : (_) => response.setPhase(token, QnaPhase.generating),
      );

      if (token != response.runToken) {
        return const QnaAskResult(cancelled: true);
      }

      if (englishAnswer == null || englishAnswer.isEmpty) {
        final msg = _gemma.lastError ??
            'Gemma could not generate an answer for this question. Please try again.';
        response.fail(token, msg);
        return QnaAskResult(errorMessage: msg);
      }

      final finalAnswer = replyLang == Lang.en
          ? englishAnswer
          : await _translation.translate(
              englishAnswer,
              from: SupportedTranslationLang.en,
              to: _toSupported(replyLang),
            );
      if (token != response.runToken) {
        return const QnaAskResult(cancelled: true);
      }

      session.addTurn(SessionQnaEntry(
        question: question,
        answer: finalAnswer,
        englishQuestion: englishQuestion,
        englishAnswer: englishAnswer,
      ));
      response.complete(token);
      return QnaAskResult(answer: finalAnswer);
    } catch (e) {
      if (token != response.runToken) {
        return const QnaAskResult(cancelled: true);
      }
      final msg = 'Q&A failed: $e';
      response.fail(token, msg);
      return QnaAskResult(errorMessage: msg);
    }
  }

  Future<void> cancelGeneration() async {
    response.cancel();
    await _gemma.cancelActiveGeneration();
  }

  Future<void> clearConversation() async {
    await cancelGeneration();
    response.reset();
    session.clearConversation();
  }

  Future<void> closeScanQna() async {
    await cancelGeneration();
    response.reset();
    await session.closeSession();
  }

  @override
  void dispose() {
    response.removeListener(notifyListeners);
    session.removeListener(notifyListeners);
    response.dispose();
    session.dispose();
    super.dispose();
  }

  static const _praise = {
    Lang.en: 'Well said! That is exactly right.',
    Lang.te: 'చాలా బాగా చెప్పారు! సరిగ్గా అదే.',
    Lang.hi: 'बहुत बढ़िया! बिल्कुल सही बोला।',
    Lang.ta: 'மிக நன்றாகச் சொன்னீர்கள்! சரியாக அதேதான்.',
  };
}
