import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'ai/gemma_service.dart';
import 'ai/scan_context_builder.dart';
import 'ai/scan_qna_controller.dart';
import 'ai/translation_service.dart';
import 'brain.dart';
import 'objects.dart';

/// Nothing in the picture was clear enough to name.
class NotSure implements Exception {}

/// The microphone was refused, or the phone has no speech service.
class NoMicrophone implements Exception {}

/// The real thing: names objects, talks and listens with what is on the phone.
/// Uses ML Kit for vision/translation and Gemma 3 (LiteRT-LM) when installed.
class PhoneBrain implements Brain {
  PhoneBrain({this.gemma, OfflineTranslationService? translation})
      : translation = translation ?? OfflineTranslationService() {
    if (gemma != null) {
      qna = ScanQnaController(gemma: gemma!, translation: this.translation);
    }
  }

  final GemmaService? gemma;
  final OfflineTranslationService translation;
  late final ScanQnaController? qna;
  ScanObservation? lastObservation;
  final _tts = FlutterTts();
  final _speech = SpeechToText();
  final _base = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: .6));
  ImageLabeler? _objects;
  Future<void>? _ttsReady;
  String _heard = '';
  bool _holding = false;

  Future<ImageLabeler> _objectLabeler() async {
    if (_objects != null) return _objects!;
    // ML Kit reads the model from a file, so copy it out of the app once.
    final file = File('${(await getApplicationSupportDirectory()).path}/objects-2.tflite');
    final data = await rootBundle.load('assets/models/objects.tflite');
    if (!await file.exists() || await file.length() != data.lengthInBytes) {
      await file.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
    }
    return _objects = ImageLabeler(
        options: LocalLabelerOptions(confidenceThreshold: .04, modelPath: file.path, maxCount: 10));
  }

  @override
  Future<Found> identify(Shot shot, Lang lang) async {
    if (shot.jpeg == null) {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      final found = _known(shelf[shot.demoId ?? 0], lang);
      lastObservation = ScanObservation(
        primaryLabel: found.label.isNotEmpty ? found.label : found.name,
        description: found.about,
        fact: found.fact,
      );
      return found;
    }
    final file = File('${(await getTemporaryDirectory()).path}/scan.jpg');
    await file.writeAsBytes(shot.jpeg!, flush: true);
    final input = InputImage.fromFilePath(file.path);
    final labels = await (await _objectLabeler()).processImage(input);
    final detected = labels
        .map((l) => DetectedLabel(label: l.label, confidence: l.confidence))
        .toList()
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    final guess = bestGuess({for (final l in labels) l.label: l.confidence});
    if (guess.known != null) {
      final found = _known(guess.known!, lang);
      lastObservation = ScanObservation(
        primaryLabel: found.label.isNotEmpty ? found.label : found.name,
        confidence: detected.isNotEmpty ? detected.first.confidence : null,
        detectedLabels: detected,
        description: found.about,
        fact: found.fact,
      );
      return found;
    }
    if (guess.label != null) {
      final found = await _other(guess.label!, lang);
      final match = detected.where((d) => d.label == guess.label).firstOrNull;
      lastObservation = ScanObservation(
        primaryLabel: found.label.isNotEmpty ? found.label : found.name,
        confidence: match?.confidence,
        detectedLabels: detected,
      );
      return found;
    }
    // People, food, flowers and places are not in the object model.
    final wide = await _base.processImage(input);
    if (wide.isEmpty) throw NotSure();
    wide.sort((a, b) => b.confidence.compareTo(a.confidence));
    final label = wide.first.label;
    final known = knownByLabel[label.toLowerCase()];
    final found = known == null ? await _other(label, lang) : _known(known, lang);
    lastObservation = ScanObservation(
      primaryLabel: found.label.isNotEmpty ? found.label : found.name,
      confidence: wide.first.confidence,
      detectedLabels: wide
          .map((w) => DetectedLabel(label: w.label, confidence: w.confidence))
          .toList(),
      description: found.about,
      fact: found.fact,
    );
    return found;
  }

  Found _known(Known k, Lang lang) {
    final (name, about, fact) = k.of(lang);
    return Found(name, about, label: k.en.$1, fact: fact);
  }

  /// Objects without hand-written words: the name comes from ML Kit's
  /// dedicated translation service, which works offline once its language pack is here.
  Future<Found> _other(String label, Lang lang) async {
    final english = label[0].toUpperCase() + label.substring(1);
    if (lang == Lang.en) return Found(english, '', label: english);
    if (!await hasPack(lang)) return Found(english, '', label: english);
    final translated = await translation.translate(
      label,
      from: SupportedTranslationLang.en,
      to: toSupportedLang(lang),
    );
    return Found(translated, english, label: english);
  }

  static SupportedTranslationLang toSupportedLang(Lang lang) => switch (lang) {
        Lang.en => SupportedTranslationLang.en,
        Lang.te => SupportedTranslationLang.te,
        Lang.hi => SupportedTranslationLang.hi,
        Lang.ta => SupportedTranslationLang.ta,
      };

  Future<bool> hasPack(Lang lang) => translation.isPackInstalled(toSupportedLang(lang));

  /// About 30 MB for each language.
  Future<bool> getPack(Lang lang) => translation.downloadPack(toSupportedLang(lang));

  /// Whether the phone has a voice for [lang].
  Future<bool> hasVoice(Lang lang) async => await _tts.isLanguageAvailable(lang.code) == true;

  /// Whether that voice is on the phone, so it also speaks without internet.
  /// Many phones fetch Indian voices from the internet until this is done.
  Future<bool> hasOfflineVoice(Lang lang) async => await _tts.isLanguageInstalled(lang.code) == true;

  /// Opens the phone's own page for downloading voices.
  Future<void> getVoices() => const MethodChannel('lens_vaani/phone').invokeMethod<void>('getVoices');

  @override
  Future<void> startListening(Lang lang) async {
    _heard = '';
    _holding = true;
    if (!await _speech.initialize(onError: (_) {}, onStatus: (_) {})) throw NoMicrophone();
    // The first time, the permission question outlives the button press.
    if (!_holding) return;
    await _speech.listen(
      onResult: (r) => _heard = r.recognizedWords,
      listenOptions: SpeechListenOptions(
        localeId: lang.code.replaceAll('-', '_'),
        listenMode: ListenMode.dictation,
        partialResults: true,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 10),
      ),
    );
  }

  @override
  Future<String> stopListening() async {
    _holding = false;
    if (!_speech.isListening && _heard.isEmpty) return '';
    await _speech.stop();
    // The last words arrive just after the microphone closes.
    for (var i = 0; i < 12 && _heard.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _heard;
  }

  /// Bidirectional offline translation using the dedicated pooled ML Kit engine.
  /// Never triggers an automatic download; falls back to [text] if pack is missing.
  Future<String> translateOffline(String text, {required Lang from, required Lang to}) =>
      translation.translate(
        text,
        from: toSupportedLang(from),
        to: toSupportedLang(to),
      );

  @override
  Future<Found?> enrichWithAi(Found base, Lang lang, {bool forceRefresh = false}) async {
    final service = gemma;
    if (service == null || !service.isModelInstalled) return null;
    final englishLabel = base.label.isNotEmpty ? base.label : base.name;
    final info = await service.describeObject(englishLabel, forceRefresh: forceRefresh);
    if (info == null) return null;

    final desc = await translateOffline(info.description, from: Lang.en, to: lang);
    final use = info.use.isNotEmpty
        ? await translateOffline(info.use, from: Lang.en, to: lang)
        : '';
    final fact = info.fact.isNotEmpty
        ? await translateOffline(info.fact, from: Lang.en, to: lang)
        : '';

    return Found(
      base.name,
      desc.isNotEmpty ? desc : base.about,
      label: base.label.isNotEmpty ? base.label : base.name,
      use: use,
      fact: fact.isNotEmpty ? fact : base.fact,
      source: info.source,
      modelId: info.modelId,
    );
  }

  @override
  Future<void> cancelAi() async {
    await qna?.cancelGeneration();
  }

  @override
  void resetConversation() {
    if (qna != null) {
      qna!.session.clearConversation();
      qna!.response.reset();
    }
  }

  @override
  Future<String> answer(Shot shot, String question, Lang lang, Found found) async {
    if (soundsLike(question, found.name)) return _praise[lang]!;
    final controller = qna;
    if (controller != null) {
      if (!controller.session.hasActiveSession) {
        final obs = lastObservation ??
            ScanObservation(
              primaryLabel: found.label.isNotEmpty ? found.label : found.name,
              description: found.about,
              fact: found.fact,
            );
        await controller.startNewScan(obs);
      }
      final res = await controller.askQuestion(
        rawQuestion: question,
        appLang: lang,
        displayObjectName: found.name,
        isEcho: soundsLike,
      );
      if (res.isSuccess) return res.answer!;
      if (res.errorMessage != null && res.errorMessage!.isNotEmpty) {
        return res.errorMessage!;
      }
    }
    if (found.fact.isNotEmpty) return found.fact;
    return found.about.isNotEmpty ? '${found.name}. ${found.about}' : found.name;
  }

  static const _praise = {
    Lang.en: 'Well said! That is exactly right.',
    Lang.te: 'చాలా బాగా చెప్పారు! సరిగ్గా అదే.',
    Lang.hi: 'बहुत बढ़िया! बिल्कुल सही बोला।',
    Lang.ta: 'மிக நன்றாகச் சொன்னீர்கள்! சரியாக அதேதான்.',
  };

  @override
  Future<void> speak(String text, Lang lang) async {
    await (_ttsReady ??= () async {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setSpeechRate(.48);
    }());
    await _tts.setLanguage(lang.code);
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    _holding = false;
    await _tts.stop();
    if (_speech.isListening) await _speech.cancel();
  }
}

/// Adds up the camera model's labels that mean the same object, so "coffee
/// mug" and "cup" support each other, and picks the strongest.
({Known? known, String? label}) bestGuess(Map<String, double> labels) {
  final sums = <Known, double>{};
  String? other;
  var otherSure = 0.0;
  for (final MapEntry(:key, :value) in labels.entries) {
    final k = knownByLabel[key];
    if (k != null) {
      sums[k] = (sums[k] ?? 0) + value;
    } else if (value > otherSure) {
      (other, otherSure) = (key, value);
    }
  }
  Known? known;
  var sure = 0.0;
  for (final MapEntry(:key, :value) in sums.entries) {
    if (value > sure) (known, sure) = (key, value);
  }
  if (known != null && sure >= .2 && sure >= otherSure * .8) return (known: known, label: null);
  if (other != null && otherSure >= .35) return (known: null, label: other);
  return (known: null, label: null);
}

/// Whether [said] is nothing more than [name], allowing small differences.
bool soundsLike(String said, String name) {
  String plain(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s.,!?।-]'), '');
  final a = plain(said), b = plain(name);
  if (a.isEmpty || b.isEmpty) return false;
  var row = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final next = [i];
    for (var j = 1; j <= b.length; j++) {
      final swap = row[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      next.add([swap, row[j] + 1, next[j - 1] + 1].reduce((x, y) => x < y ? x : y));
    }
    row = next;
  }
  return row.last / (a.length > b.length ? a.length : b.length) <= .25;
}
