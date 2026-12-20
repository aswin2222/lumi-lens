import 'visionguard_models.dart';

/// Deterministic, blind-accessible multilingual guidance templates.
/// Never assumes sight (no "look", "see", "watch", "check visually") and never
/// routes immediate safety warnings through Gemma or live machine translation.
class VisionGuardMessages {
  const VisionGuardMessages._();

  static String get(String key, VgLang lang) {
    final row = _table[key];
    if (row == null) return key;
    return row[lang] ?? row[VgLang.en]!;
  }

  static const Map<String, Map<VgLang, String>> _table = {
    'started': {
      VgLang.en: 'VisionGuard assistance started. Supplementary aid only; use your mobility aid.',
      VgLang.te: 'విజన్‌గార్డ్ సహాయం మొదలైంది. ఇది అదనపు సహాయం మాత్రమే; మీ చేతికర్రను ఉపయోగించండి.',
      VgLang.hi: 'विज़नगार्ड सहायता शुरू हुई। यह केवल अतिरिक्त मदद है; अपनी छड़ी का उपयोग करें।',
      VgLang.ta: 'விஷன்கார்ட் உதவி தொடங்கியது. இது துணை உதவி மட்டுமே; உங்கள் ஊன்றுகோலைப் பயன்படுத்தவும்.',
      VgLang.kn: 'ವಿಷನ್‌ಗಾರ್ಡ್ ಸಹಾಯ ಪ್ರಾರಂಭವಾಗಿದೆ. ಇದು ಹೆಚ್ಚುವರಿ ಸಹಾಯ ಮಾತ್ರ; ನಿಮ್ಮ ಊರುಗೋಲು ಬಳಸಿ.',
      VgLang.ml: 'വിഷൻഗാർഡ് സഹായം ആരംഭിച്ചു. ഇത് അധിക സഹായം മാത്രമാണ്; നിങ്ങളുടെ വടി ഉപയോഗിക്കുക.',
    },
    'paused': {
      VgLang.en: 'VisionGuard paused.',
      VgLang.te: 'విజన్‌గార్డ్ తాత్కాలికంగా ఆపబడింది.',
      VgLang.hi: 'विज़नगार्ड रोक दिया गया है।',
      VgLang.ta: 'விஷன்கார்ட் இடைநிறுத்தப்பட்டது.',
      VgLang.kn: 'ವಿಷನ್‌ಗಾರ್ಡ್ ವಿರಾಮಗೊಳಿಸಲಾಗಿದೆ.',
      VgLang.ml: 'വിഷൻഗാർഡ് താൽക്കാലികമായി നിർത്തി.',
    },
    'stopped': {
      VgLang.en: 'VisionGuard stopped.',
      VgLang.te: 'విజన్‌గార్డ్ ఆపివేయబడింది.',
      VgLang.hi: 'विज़नगार्ड बंद कर दिया गया है।',
      VgLang.ta: 'விஷன்கார்ட் நிறுத்தப்பட்டது.',
      VgLang.kn: 'ವಿಷನ್‌ಗಾರ್ಡ್ ನಿಲ್ಲಿಸಲಾಗಿದೆ.',
      VgLang.ml: 'വിഷൻഗാർഡ് നിർത്തി.',
    },
    'unavailable': {
      VgLang.en: 'Assistance unavailable. Stop and use your mobility aid.',
      VgLang.te: 'సహాయం అందుబాటులో లేదు. ఆగి, మీ చేతికర్రతో దారిని అంచనా వేయండి.',
      VgLang.hi: 'सहायता उपलब्ध नहीं है। रुकें और अपनी छड़ी से रास्ता जांचें।',
      VgLang.ta: 'உதவி கிடைக்கவில்லை. நின்று உங்கள் ஊன்றுகோலால் வழியை உணரவும்.',
      VgLang.kn: 'ಸಹಾಯ ಲಭ್ಯವಿಲ್ಲ. ನಿಂತು ನಿಮ್ಮ ಊರುಗೋಲಿನಿಂದ ದಾರಿಯನ್ನು ಅಳೆಯಿರಿ.',
      VgLang.ml: 'സഹായം ലഭ്യമല്ല. നിന്ന് നിങ്ങളുടെ വടി ഉപയോഗിച്ച് വഴി പരിശോധിക്കുക.',
    },
    'cameraBlocked': {
      VgLang.en: 'Assistance unavailable. Camera visibility is blocked.',
      VgLang.te: 'సహాయం అందుబాటులో లేదు. కెమెరా అడ్డుపడింది.',
      VgLang.hi: 'सहायता उपलब्ध नहीं है। कैमरा ढका हुआ है।',
      VgLang.ta: 'உதவி கிடைக்கவில்லை. கேமரா மறைக்கப்பட்டுள்ளது.',
      VgLang.kn: 'ಸಹಾಯ ಲಭ್ಯವಿಲ್ಲ. ಕ್ಯಾಮೆರಾ ಮುಚ್ಚಲಾಗಿದೆ.',
      VgLang.ml: 'സഹായം ലഭ്യമല്ല. ക്യാമറ മറഞ്ഞിരിക്കുന്നു.',
    },
    'lowLightTorchOn': {
      VgLang.en: 'Low light detected. Flashlight activated.',
      VgLang.te: 'వెలుతురు తక్కువగా ఉంది. ఫ్లాష్‌లైట్ ఆన్ చేయబడింది.',
      VgLang.hi: 'कम रोशनी है। फ़्लैशलाइट चालू की गई है।',
      VgLang.ta: 'வெளிச்சம் குறைவாக உள்ளது. ஃப்ளாஷ்லைட் இயக்கப்பட்டது.',
      VgLang.kn: 'ಬೆಳಕು ಕಡಿಮೆಯಿದೆ. ಫ್ಲ್ಯಾಶ್‌ಲೈಟ್ ಆನ್ ಮಾಡಲಾಗಿದೆ.',
      VgLang.ml: 'വെളിച്ചം കുറവാണ്. ഫ്ലാഷ്‌ലൈറ്റ് ഓൺ ആക്കി.',
    },
    'visibilityLimited': {
      VgLang.en: 'Visibility is limited. Unable to reliably assess the walking surface.',
      VgLang.te: 'వెలుతురు సరిపోలేదు. దారిని నమ్మకంగా అంచనా వేయలేకపోతున్నాము.',
      VgLang.hi: 'रोशनी कम है। चलने की सतह का सही अनुमान नहीं लग पा रहा है।',
      VgLang.ta: 'வெளிச்சம் குறைவாக உள்ளது. நடக்கும் பாதையை நம்பகமாக மதிப்பிட முடியவில்லை.',
      VgLang.kn: 'ಬೆಳಕು ಸೀಮಿತವಾಗಿದೆ. ನಡೆಯುವ ದಾರಿಯನ್ನು ನಿಖರವಾಗಿ ಅಂದಾಜಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ.',
      VgLang.ml: 'വെളിച്ചം കുറവാണ്. നടക്കുന്ന പ്രതലം കൃത്യമായി വിലയിരുത്താൻ കഴിയുന്നില്ല.',
    },
    'unsuitableOrientation': {
      VgLang.en: 'Hold the phone upright facing forward.',
      VgLang.te: 'ఫోన్‌ను నిలువుగా ముందుకు పట్టుకోండి.',
      VgLang.hi: 'फ़ोन को सीधा आगे की ओर पकड़ें।',
      VgLang.ta: 'போனை நேராக முன்னோக்கிப் பிடிக்கவும்.',
      VgLang.kn: 'ಫೋನ್ ಅನ್ನು ನೇರವಾಗಿ ಮುಂದಕ್ಕೆ ಹಿಡಿಯಿರಿ.',
      VgLang.ml: 'ഫോൺ നേരെ മുന്നോട്ട് പിടിക്കുക.',
    },
    'immediateHazard': {
      VgLang.en: 'Stop. Nearby obstacle ahead. Use your mobility aid.',
      VgLang.te: 'ఆగండి. మీకు దగ్గరలో ముందు అడ్డంకి ఉంది. మీ చేతికర్రను ఉపయోగించండి.',
      VgLang.hi: 'रुकें। ठीक आगे निकट बाधा है। अपनी छड़ी का उपयोग करें।',
      VgLang.ta: 'நில்லுங்கள். அருகில் முன்னால் தடை உள்ளது. உங்கள் ஊன்றுகோலைப் பயன்படுத்தவும்.',
      VgLang.kn: 'ನಿಲ್ಲಿಸಿ. ಮುಂದೆ ಹತ್ತಿರದಲ್ಲಿ ಅಡಚಣೆ ಇದೆ. ನಿಮ್ಮ ಊರುಗೋಲು ಬಳಸಿ.',
      VgLang.ml: 'നിൽക്കുക. തൊട്ടുമുന്നിൽ തടസ്സമുണ്ട്. നിങ്ങളുടെ വടി ഉപയോഗിക്കുക.',
    },
    'obstacleLeft': {
      VgLang.en: 'Obstacle on your left.',
      VgLang.te: 'మీ ఎడమ వైపు అడ్డంకి ఉంది.',
      VgLang.hi: 'आपकी बाईं ओर बाधा है।',
      VgLang.ta: 'உங்கள் இடது புறம் தடை உள்ளது.',
      VgLang.kn: 'ನಿಮ್ಮ ಎಡಭಾಗದಲ್ಲಿ ಅಡಚಣೆ ಇದೆ.',
      VgLang.ml: 'നിങ്ങളുടെ ഇടതുവശത്ത് തടസ്സമുണ്ട്.',
    },
    'obstacleCenter': {
      VgLang.en: 'Obstacle ahead.',
      VgLang.te: 'మీ ముందు అడ్డంకి ఉంది.',
      VgLang.hi: 'आगे बाधा है।',
      VgLang.ta: 'முன்னால் தடை உள்ளது.',
      VgLang.kn: 'ಮುಂದೆ ಅಡಚಣೆ ಇದೆ.',
      VgLang.ml: 'മുന്നിൽ തടസ്സമുണ്ട്.',
    },
    'obstacleRight': {
      VgLang.en: 'Obstacle on your right.',
      VgLang.te: 'మీ కుడి వైపు అడ్డంకి ఉంది.',
      VgLang.hi: 'आपकी दाईं ओर बाधा है।',
      VgLang.ta: 'உங்கள் வலது புறம் தடை உள்ளது.',
      VgLang.kn: 'ನಿಮ್ಮ ಬಲಭಾಗದಲ್ಲಿ ಅಡಚಣೆ ಇದೆ.',
      VgLang.ml: 'നിങ്ങളുടെ வலതുവശത്ത് തടസ്സമുണ്ട്.',
    },
    'approachingLeft': {
      VgLang.en: 'Obstacle approaching from the left.',
      VgLang.te: 'ఎడమ వైపు నుండి అడ్డంకి దగ్గరవుతోంది.',
      VgLang.hi: 'बाईं ओर से बाधा पास आ रही है।',
      VgLang.ta: 'இடது பக்கத்திலிருந்து தடை நெருங்குகிறது.',
      VgLang.kn: 'ಎಡಭಾಗದಿಂದ ಅಡಚಣೆ ಹತ್ತಿರವಾಗುತ್ತಿದೆ.',
      VgLang.ml: 'ഇടതുവശത്തുനിന്ന് തടസ്സം അടുക്കുന്നു.',
    },
    'approachingRight': {
      VgLang.en: 'Obstacle approaching from the right.',
      VgLang.te: 'కుడి వైపు నుండి అడ్డంకి దగ్గరవుతోంది.',
      VgLang.hi: 'दाईं ओर से बाधा पास आ रही है।',
      VgLang.ta: 'வலது பக்கத்திலிருந்து தடை நெருங்குகிறது.',
      VgLang.kn: 'ಬಲಭಾಗದಿಂದ ಅಡಚಣೆ ಹತ್ತಿರವಾಗುತ್ತಿದೆ.',
      VgLang.ml: 'വலതുവശത്തുനിന്ന് തടസ്സം അടുക്കുന്നു.',
    },
    'bothSidesBlocked': {
      VgLang.en: 'Stop. Obstacles detected on both sides. Use your mobility aid.',
      VgLang.te: 'ఆగండి. రెండు వైపులా అడ్డంకులు ఉన్నాయి. మీ చేతికర్రను ఉపయోగించండి.',
      VgLang.hi: 'रुकें। दोनों तरफ़ बाधाएं हैं। अपनी छड़ी का उपयोग करें।',
      VgLang.ta: 'நில்லுங்கள். இரு பக்கமும் தடைகள் உள்ளன. உங்கள் ஊன்றுகோலைப் பயன்படுத்தவும்.',
      VgLang.kn: 'ನಿಲ್ಲಿಸಿ. ಎರಡೂ ಬದಿಗಳಲ್ಲಿ ಅಡಚಣೆಗಳಿವೆ. ನಿಮ್ಮ ಊರುಗೋಲು ಬಳಸಿ.',
      VgLang.ml: 'നിൽക്കുക. ഇരുവശത്തും തടസ്സങ്ങളുണ്ട്. നിങ്ങളുടെ വടി ഉപയോഗിക്കുക.',
    },
    'leftMoreOpen': {
      VgLang.en: 'Obstacle ahead. Left side appears less obstructed, but safety is unverified.',
      VgLang.te: 'ముందు అడ్డంకి ఉంది. ఎడమ వైపు తక్కువ అడ్డంకి ఉంది, కానీ భద్రత నిర్ధారించబడలేదు.',
      VgLang.hi: 'आगे बाधा है। बाईं ओर कम बाधा दिख रही है, पर सुरक्षा प्रमाणित नहीं है।',
      VgLang.ta: 'முன்னால் தடை உள்ளது. இடது பக்கம் குறைவான தடையே உள்ளது, ஆனால் பாதுகாப்பு உறுதியல்ல.',
      VgLang.kn: 'ಮುಂದೆ ಅಡಚಣೆ ಇದೆ. ಎಡಭಾಗ ಕಡಿಮೆ ಅಡಚಣೆಯಿದೆ, ಆದರೆ ಸುರಕ್ಷತೆ ದೃಢಪಟ್ಟಿಲ್ಲ.',
      VgLang.ml: 'മുന്നിൽ തടസ്സമുണ്ട്. ഇടതുവശത്ത് തടസ്സം കുറവാണ്, പക്ഷേ സുരക്ഷ ഉറപ്പില്ല.',
    },
    'rightMoreOpen': {
      VgLang.en: 'Obstacle ahead. Right side appears less obstructed, but safety is unverified.',
      VgLang.te: 'ముందు అడ్డంకి ఉంది. కుడి వైపు తక్కువ అడ్డంకి ఉంది, కానీ భద్రత నిర్ధారించబడలేదు.',
      VgLang.hi: 'आगे बाधा है। दाईं ओर कम बाधा दिख रही है, पर सुरक्षा प्रमाणित नहीं है।',
      VgLang.ta: 'முன்னால் தடை உள்ளது. வலது பக்கம் குறைவான தடையே உள்ளது, ஆனால் பாதுகாப்பு உறுதியல்ல.',
      VgLang.kn: 'ಮುಂದೆ ಅಡಚಣೆ ಇದೆ. ಬಲಭಾಗ ಕಡಿಮೆ ಅಡಚಣೆಯಿದೆ, ಆದರೆ ಸುರಕ್ಷತೆ ದೃಢಪಟ್ಟಿಲ್ಲ.',
      VgLang.ml: 'മുന്നിൽ തടസ്സമുണ്ട്. வலതുവശത്ത് തടസ്സം കുറവാണ്, പക്ഷേ സുരക്ഷ ഉറപ്പില്ല.',
    },
    'groundHidden': {
      VgLang.en: 'Walking surface not in view. Tilt the phone down a little.',
      VgLang.te: 'నేల కనిపించడం లేదు. ఫోన్‌ను కొంచెం కిందికి వంచండి.',
      VgLang.hi: 'ज़मीन कैमरे में नहीं है। फ़ोन को थोड़ा नीचे झुकाएं।',
      VgLang.ta: 'தரை கேமராவில் இல்லை. போனைச் சற்றுக் கீழே சாய்க்கவும்.',
      VgLang.kn: 'ನೆಲ ಕ್ಯಾಮೆರಾದಲ್ಲಿ ಇಲ್ಲ. ಫೋನ್ ಅನ್ನು ಸ್ವಲ್ಪ ಕೆಳಗೆ ಬಾಗಿಸಿ.',
      VgLang.ml: 'തറ ക്യാമറയിൽ ഇല്ല. ഫോൺ അൽപ്പം താഴേക്ക് ചരിക്കുക.',
    },
    'groundLimited': {
      VgLang.en: 'Stop. Unable to assess the walking surface.',
      VgLang.te: 'ఆగండి. నడిచే నేలను అంచనా వేయలేకపోతున్నాము.',
      VgLang.hi: 'रुकें। चलने की सतह का आकलन नहीं हो पा रहा है।',
      VgLang.ta: 'நில்லுங்கள். நடக்கும் தரையை மதிப்பிட முடியவில்லை.',
      VgLang.kn: 'ನಿಲ್ಲಿಸಿ. ನಡೆಯುವ ನೆಲವನ್ನು ಅಂದಾಜಿಸಲು ಸಾಧ್ಯವಾಗುತ್ತಿಲ್ಲ.',
      VgLang.ml: 'നിൽക്കുക. നടക്കുന്ന പ്രതലം വിലയിരുത്താൻ കഴിയുന്നില്ല.',
    },
  };
}
