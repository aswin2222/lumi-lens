import 'dart:ui';

import 'guard_rules.dart';
import 'visionguard_messages.dart';
import 'visionguard_models.dart';

/// Turns what the models found into VisionGuard's own alerts and boxes.

VgZone _zone(Side s) => switch (s) { Side.left => VgZone.left, Side.ahead => VgZone.center, Side.right => VgZone.right };

VgProximity _proximity(Seen s) {
  if (s.inTheWay && (s.near > .75 || (s.thing.urgent && s.near > .15))) return VgProximity.immediateHazard;
  if (s.near > .6) return VgProximity.nearby;
  return s.near > .35 ? VgProximity.approaching : VgProximity.distant;
}

/// What to draw over the camera. Far things are left out.
List<VgDetectedObstacle> obstaclesFrom(Look look) => [
      for (final (i, s) in look.seen.indexed)
        if (s.near >= .15 || s.thing.urgent)
          VgDetectedObstacle(
            trackingId: i,
            label: _things[s.thing]!.first,
            identityReliable: s.thing != Thing.obstacle,
            existenceConfidence: s.sure,
            identityConfidence: s.sure,
            confirmedFrames: 1,
            normRect: Rect.fromLTRB(s.left, s.top, s.right, s.bottom),
            zone: _zone(s.side),
            proximity: _proximity(s),
            areaRatio: (s.right - s.left) * s.height,
          ),
    ];

VgHazardAlert hazardFrom(Alert a, VgLang lang) {
  final t = a.trouble;
  if (t != null) {
    final key = switch (t) {
      Trouble.covered => 'cameraBlocked',
      Trouble.dark => 'visibilityLimited',
      Trouble.noGround => 'groundHidden',
      Trouble.badAngle => 'unsuitableOrientation',
      Trouble.stopped || Trouble.hot || Trouble.battery => 'unavailable',
    };
    return VgHazardAlert(
      dedupeKey: key,
      messageKey: key,
      text: VisionGuardMessages.get(key, lang),
      priority: t == Trouble.covered ? VgPriority.critical : VgPriority.high,
      riskLevel: VgRiskLevel.detectionUnavailable,
      vibration: VgVibrationPattern.unavailable,
      reason: 'Cannot be trusted now: ${t.name}',
    );
  }
  return VgHazardAlert(
    dedupeKey: a.key,
    messageKey: a.key,
    text: sentence(a, lang),
    priority: a.urgent ? VgPriority.critical : (a.coming ? VgPriority.high : VgPriority.general),
    riskLevel: a.urgent
        ? VgRiskLevel.immediatePotentialHazard
        : (a.side == Side.ahead || a.coming ? VgRiskLevel.potentialObstruction : VgRiskLevel.normalAwareness),
    vibration: switch (a.buzz) {
      Buzz.one => VgVibrationPattern.awareness,
      Buzz.two => VgVibrationPattern.approaching,
      Buzz.many => VgVibrationPattern.hazard,
      Buzz.trouble => VgVibrationPattern.unavailable,
    },
    reason: 'Two looks in a row',
    detectedObject: _things[a.thing]!.first,
    zone: _zone(a.side),
  );
}

/// The words for an alert. Dangers are always "possible". It never calls a way
/// clear or safe, and never gives a distance.
String sentence(Alert a, VgLang lang) {
  final i = lang.index, thing = a.thing!, side = _sides[a.side]![i], name = _things[thing]![i];
  final person = thing == Thing.person;
  final String first;
  if (a.coming) {
    first = switch (lang) {
      VgLang.en => '$name coming closer $side.',
      VgLang.te => '$side $name దగ్గరకు ${person ? 'వస్తున్నారు' : 'వస్తోంది'}.',
      VgLang.hi => '$side $name पास आ रहा है।',
      VgLang.ta => '$side $name நெருங்கி ${person ? 'வருகிறார்' : 'வருகிறது'}.',
      VgLang.kn => '$side $name ಹತ್ತಿರ ${person ? 'ಬರುತ್ತಿದ್ದಾರೆ' : 'ಬರುತ್ತಿದೆ'}.',
      VgLang.ml => '$side $name അടുത്തേക്ക് വരുന്നു.',
    };
  } else if (thing == Thing.hole || thing == Thing.stairs || thing == Thing.water) {
    first = switch (lang) {
      VgLang.en => 'Possible ${name.toLowerCase()} $side. Stop and check.',
      VgLang.te => '$side $name ఉండవచ్చు. ఆగి, చేతికర్రతో చూసుకోండి.',
      VgLang.hi => '$side $name हो सकता है। रुकें, छड़ी से जाँच लें।',
      VgLang.ta => '$side $name இருக்கலாம். நின்று, ஊன்றுகோலால் சரிபாருங்கள்.',
      VgLang.kn => '$side $name ಇರಬಹುದು. ನಿಂತು, ಊರುಗೋಲಿನಿಂದ ಪರೀಕ್ಷಿಸಿ.',
      VgLang.ml => '$side $name ഉണ്ടാകാം. നിന്ന്, വടി ഉപയോഗിച്ച് പരിശോധിക്കുക.',
    };
  } else {
    first = switch (lang) {
      VgLang.en => '$name $side.',
      VgLang.te => '$side $name ${person ? 'ఉన్నారు' : 'ఉంది'}.',
      VgLang.hi => '$side $name है।',
      VgLang.ta => '$side $name ${person ? 'உள்ளார்' : 'உள்ளது'}.',
      VgLang.kn => '$side $name ${person ? 'ಇದ್ದಾರೆ' : 'ಇದೆ'}.',
      VgLang.ml => '$side $name ഉണ്ട്.',
    };
  }
  final open = a.openSide;
  if (open == null) return first;
  final left = open == Side.left;
  return '$first ${switch (lang) {
    VgLang.en => '${left ? 'Left' : 'Right'} side may be more open. Check before moving.',
    VgLang.te => '${left ? 'ఎడమ' : 'కుడి'} వైపు ఎక్కువ ఖాళీ ఉండవచ్చు. కదిలే ముందు చూసుకోండి.',
    VgLang.hi => '${left ? 'बाईं' : 'दाईं'} ओर ज़्यादा जगह हो सकती है। बढ़ने से पहले जाँच लें।',
    VgLang.ta => '${left ? 'இடது' : 'வலது'} பக்கம் அதிக இடம் இருக்கலாம். நகரும் முன் சரிபாருங்கள்.',
    VgLang.kn => '${left ? 'ಎಡ' : 'ಬಲ'} ಬದಿಯಲ್ಲಿ ಹೆಚ್ಚು ಜಾಗ ಇರಬಹುದು. ಚಲಿಸುವ ಮೊದಲು ಪರೀಕ್ಷಿಸಿ.',
    VgLang.ml => '${left ? 'ഇടതു' : 'വലതു'}വശത്ത് കൂടുതൽ സ്ഥലം ഉണ്ടാകാം. നീങ്ങുന്നതിന് മുമ്പ് പരിശോധിക്കുക.',
  }}';
}

// In the order of VgLang: English, Telugu, Hindi, Tamil, Kannada, Malayalam.
const _sides = {
  Side.left: ['on your left', 'ఎడమ వైపు', 'बाईं ओर', 'இடது பக்கம்', 'ಎಡಭಾಗದಲ್ಲಿ', 'ഇടതുവശത്ത്'],
  Side.ahead: ['ahead', 'ముందు', 'आगे', 'முன்னால்', 'ಮುಂದೆ', 'മുന്നിൽ'],
  Side.right: ['on your right', 'కుడి వైపు', 'दाईं ओर', 'வலது பக்கம்', 'ಬಲಭಾಗದಲ್ಲಿ', 'വലതുവശത്ത്'],
};

const _things = {
  Thing.hole: ['Hole', 'గుంత', 'गड्ढा', 'குழி', 'ಗುಂಡಿ', 'കുഴി'],
  Thing.stairs: ['Stairs or step', 'మెట్లు', 'सीढ़ी', 'படிகள்', 'ಮೆಟ್ಟಿಲು', 'പടികൾ'],
  Thing.water: ['Water', 'నీళ్లు', 'पानी', 'தண்ணீர்', 'ನೀರು', 'വെള്ളം'],
  Thing.vehicle: ['Vehicle', 'వాహనం', 'वाहन', 'வாகனம்', 'ವಾಹನ', 'വാഹനം'],
  Thing.person: ['Person', 'మనిషి', 'व्यक्ति', 'ஒருவர்', 'ಒಬ್ಬರು', 'ഒരാൾ'],
  Thing.animal: ['Animal', 'జంతువు', 'जानवर', 'விலங்கு', 'ಪ್ರಾಣಿ', 'മൃഗം'],
  Thing.wall: ['Wall', 'గోడ', 'दीवार', 'சுவர்', 'ಗೋಡೆ', 'ചുമർ'],
  Thing.door: ['Door', 'తలుపు', 'दरवाज़ा', 'கதவு', 'ಬಾಗಿಲು', 'വാതിൽ'],
  Thing.pole: ['Pole or tree', 'స్తంభం లేదా చెట్టు', 'खंभा या पेड़', 'கம்பம் அல்லது மரம்', 'ಕಂಬ ಅಥವಾ ಮರ', 'തൂണോ മരമോ'],
  Thing.fence: ['Railing or fence', 'కంచె', 'रेलिंग या बाड़', 'வேலி', 'ಬೇಲಿ', 'വേലി'],
  Thing.furniture: ['Furniture', 'సామాను', 'फ़र्नीचर', 'மரச்சாமான்', 'ಪೀಠೋಪಕರಣ', 'ഫർണിച്ചർ'],
  Thing.obstacle: ['Obstacle', 'అడ్డంకి', 'बाधा', 'தடை', 'ಅಡಚಣೆ', 'തടസ്സം'],
};
