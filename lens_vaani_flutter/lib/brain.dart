import 'dart:typed_data';

import 'ai/gemma_response.dart';

enum Lang {
  en('English', 'en-IN'),
  te('తెలుగు', 'te-IN'),
  hi('हिन्दी', 'hi-IN'),
  ta('தமிழ்', 'ta-IN');

  const Lang(this.label, this.code);
  final String label, code;
}

/// One look through the camera. [jpeg] is the photo; the demo has no camera,
/// so it passes [demoId] instead.
class Shot {
  const Shot({this.jpeg, this.demoId, this.id});
  final Uint8List? jpeg;

  /// Set for real photos, so a second look at one is not a second find.
  final String? id;
  final int? demoId;
}

class Found {
  const Found(
    this.name,
    this.about, {
    this.label = '',
    this.fact = '',
    this.use = '',
    this.source = AiResponseSource.builtinFallback,
    this.modelId = '',
  });

  /// [name], [about], [use] and [fact] are in the chosen language; [label] is the
  /// English name, which stays the same in every language.
  final String name, about, label, fact, use, modelId;
  final AiResponseSource source;
}

/// The thinking part of the app. Write your own version with your camera,
/// AI model and voice, and pass it to ScanScreen. The screens
/// and the character then work without any other change.
abstract class Brain {
  /// Photo in, name and short description out, in [lang].
  Future<Found> identify(Shot shot, Lang lang);

  /// Optional on-device AI enrichment after [identify]. Returns null if not available.
  Future<Found?> enrichWithAi(Found base, Lang lang, {bool forceRefresh = false}) async => null;

  /// Cancels any active on-device AI generation.
  Future<void> cancelAi() async {}

  /// Clears per-object Q&A conversation history when scanning a new object.
  void resetConversation() {}

  /// Starts the microphone. Called when the button is pressed.
  Future<void> startListening(Lang lang);

  /// Stops the microphone and returns what was said ('' if nothing).
  Future<String> stopListening();

  /// Answers [question] about [found], which was seen in [shot], in [lang].
  Future<String> answer(Shot shot, String question, Lang lang, Found found);

  /// Reads [text] aloud. Finishes when the voice finishes.
  Future<void> speak(String text, Lang lang);

  /// Stops the voice and the microphone.
  Future<void> stop();
}

/// Sample answers, so the demo runs without a camera, internet or a key.
/// Only used by the tests. The app uses PhoneBrain.
class DemoBrain implements Brain {
  Lang _lang = Lang.en;
  int _id = 0;

  Future<void> _wait(int ms) => Future.delayed(Duration(milliseconds: ms));

  @override
  Future<Found> identify(Shot shot, Lang lang) async {
    _id = shot.demoId ?? 0;
    await _wait(1500);
    final d = _data[lang]![_id];
    return Found(d[0], d[1]);
  }

  @override
  Future<Found?> enrichWithAi(Found base, Lang lang, {bool forceRefresh = false}) async => null;

  @override
  Future<void> cancelAi() async {}

  @override
  void resetConversation() {}

  @override
  Future<void> startListening(Lang lang) async => _lang = lang;

  @override
  Future<String> stopListening() async => _data[_lang]![_id][2];

  @override
  Future<String> answer(Shot shot, String question, Lang lang, Found found) async {
    await _wait(1400);
    return _data[lang]![shot.demoId ?? 0][3];
  }

  @override
  Future<void> speak(String text, Lang lang) => _wait(text.split(' ').length * 190 + 400);

  @override
  Future<void> stop() async {}

  static const _data = {
    Lang.en: [
      [
        'Coffee mug',
        'A cup with a handle, made for hot drinks.',
        'Why does it have a handle?',
        'Hot drinks heat the sides of the mug. The handle stays cooler, so you can hold it safely.'
      ],
      [
        'Potted plant',
        'A living plant growing in a small pot. It likes light.',
        'When should I water it?',
        'Touch the soil first. If the top feels dry, give it a little water.'
      ],
      [
        'Alarm clock',
        'A small clock that rings at the time you set.',
        'How does it know when to ring?',
        'You set a time on it. When the hands reach that time, it switches the bell on.'
      ],
    ],
    Lang.te: [
      [
        'కాఫీ కప్పు',
        'వేడి పానీయాలు తాగడానికి వాడే, పిడి ఉన్న కప్పు.',
        'దీనికి పిడి ఎందుకు ఉంది?',
        'వేడి కాఫీ వల్ల కప్పు వేడెక్కుతుంది. పిడి చల్లగా ఉంటుంది కాబట్టి చేయి కాలకుండా పట్టుకోవచ్చు.'
      ],
      [
        'కుండీ మొక్క',
        'చిన్న కుండీలో పెరిగే మొక్క. దీనికి వెలుతురు ఇష్టం.',
        'దీనికి ఎప్పుడు నీళ్లు పోయాలి?',
        'ముందు మట్టిని తాకి చూడండి. పైన పొడిగా ఉంటే కొంచెం నీళ్లు పోయండి.'
      ],
      [
        'అలారం గడియారం',
        'మీరు పెట్టిన సమయానికి మోగే చిన్న గడియారం.',
        'ఎప్పుడు మోగాలో దీనికి ఎలా తెలుసు?',
        'మీరు సమయం పెడతారు. ముళ్లు ఆ సమయానికి చేరగానే గంట మోగుతుంది.'
      ],
    ],
    Lang.hi: [
      [
        'कॉफ़ी मग',
        'हैंडल वाला कप, जिसमें गरम चीज़ें पी जाती हैं।',
        'इसमें हैंडल क्यों होता है?',
        'गरम कॉफ़ी से मग गरम हो जाता है। हैंडल ठंडा रहता है, इसलिए उसे आराम से पकड़ सकते हैं।'
      ],
      [
        'गमले का पौधा',
        'छोटे गमले में उगने वाला पौधा। इसे रोशनी पसंद है।',
        'इसे पानी कब देना चाहिए?',
        'पहले मिट्टी को छूकर देखें। ऊपर से सूखी लगे, तो थोड़ा पानी दें।'
      ],
      [
        'अलार्म घड़ी',
        'आपके तय किए समय पर बजने वाली छोटी घड़ी।',
        'इसे कैसे पता चलता है कि कब बजना है?',
        'आप इसमें समय तय करते हैं। सुइयाँ उस समय पर पहुँचते ही घंटी बज जाती है।'
      ],
    ],
    Lang.ta: [
      [
        'காபி கப்',
        'சூடான பானங்கள் குடிக்க உதவும், கைப்பிடி உள்ள கப்.',
        'இதற்கு ஏன் கைப்பிடி உள்ளது?',
        'கைப்பிடி அதிகம் சூடாகாது, அதனால் கை சுடாமல் பிடிக்கலாம்.'
      ],
      [
        'தொட்டிச் செடி',
        'சிறிய தொட்டியில் வளரும் செடி. இதற்கு வெளிச்சம் பிடிக்கும்.',
        'இதற்கு எப்போது தண்ணீர் ஊற்ற வேண்டும்?',
        'முதலில் மண்ணைத் தொட்டுப் பாருங்கள். மேலே காய்ந்திருந்தால் கொஞ்சம் தண்ணீர் ஊற்றுங்கள்.'
      ],
      [
        'கடிகாரம்',
        'நேரத்தைக் காட்டும்.',
        'எப்போது ஒலிக்க வேண்டும் என்று இதற்கு எப்படித் தெரியும்?',
        'நீங்கள் நேரத்தை அமைக்கிறீர்கள். முட்கள் அந்த நேரத்தை அடைந்ததும் மணி ஒலிக்கும்.'
      ],
    ],
  };
}
