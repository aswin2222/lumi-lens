import 'dart:math' as math;

/// A body point in picture coordinates. [sure] is 0 to 1.
class Joint {
  const Joint(this.x, this.y, [this.sure = 1]);
  final double x, y, sure;
}

/// The joints on the side of the body the camera sees best.
class Body {
  const Body({required this.shoulder, required this.hip, required this.knee, required this.ankle, this.elbow, this.wrist});
  final Joint shoulder, hip, knee, ankle;
  final Joint? elbow, wrist;
}

enum Exercise { squat, pushup }

/// What the coach can say. The words are in words.dart.
enum Cue { getInView, start, lower, chestUp, hipsUp, good, great }

/// The angle at [b], in degrees: 180 is straight.
double angle(Joint a, Joint b, Joint c) {
  final one = math.atan2(a.y - b.y, a.x - b.x), two = math.atan2(c.y - b.y, c.x - b.x);
  final d = ((one - two) * 180 / math.pi).abs() % 360;
  return d > 180 ? 360 - d : d;
}

/// Counts reps and scores each one from the angles of the body.
/// Plain Dart with no camera, so it can be tested with numbers.
class RepCounter {
  RepCounter(this.exercise);
  final Exercise exercise;

  int reps = 0;

  /// 0 to 100 for the last rep, and the average of the round.
  int lastScore = 0;
  double _total = 0;
  int get score => reps == 0 ? 0 : (_total / reps).round();

  /// How bent the working joint is, 0 (straight) to 1 (deep enough).
  double depth = 0;

  bool _down = false;
  double _smooth = 180, _lowest = 180, _worstBack = 0;
  int _lost = 0;

  bool get _squat => exercise == Exercise.squat;
  double get _bent => _squat ? 125 : 115;
  double get _straight => _squat ? 155 : 150;
  double get _deep => _squat ? 95 : 90;

  /// Feeds one camera frame. Returns something to say, or null.
  Cue? add(Body? b) {
    final ok = b != null && _visible(b);
    if (!ok) {
      _lost++;
      // A short gap is normal. After a longer one, the rep is dropped.
      if (_lost == 25) {
        _down = false;
        _lowest = 180;
        _worstBack = 0;
        depth = 0;
        return Cue.getInView;
      }
      return null;
    }
    final back = _lost >= 25;
    _lost = 0;
    final raw = _squat ? angle(b.hip, b.knee, b.ankle) : angle(b.shoulder, b.elbow!, b.wrist!);
    _smooth += (raw - _smooth) * .55;
    depth = ((170 - _smooth) / (170 - _deep)).clamp(0, 1);
    if (_smooth < _bent) {
      _down = true;
      _lowest = math.min(_lowest, _smooth);
      _worstBack = math.max(_worstBack, _backError(b));
    } else if (_down && _smooth > _straight) {
      return _finish();
    }
    return back ? Cue.start : null;
  }

  bool _visible(Body b) {
    final needed = _squat ? [b.shoulder, b.hip, b.knee, b.ankle] : [b.shoulder, b.hip, b.knee, b.elbow, b.wrist];
    if (needed.any((j) => j == null || j.sure < .5)) return false;
    // Push-ups are done lying down: without this, waving an arm would count.
    return _squat || (b.shoulder.y - b.hip.y).abs() < (b.shoulder.x - b.hip.x).abs() * 1.2;
  }

  /// Degrees outside good form: leaning in a squat, sagging in a push-up.
  double _backError(Body b) {
    if (_squat) {
      final lean = math.atan2((b.shoulder.x - b.hip.x).abs(), (b.hip.y - b.shoulder.y).abs()) * 180 / math.pi;
      return math.max(0, lean - 45);
    }
    return math.max(0, 160 - angle(b.shoulder, b.hip, b.knee));
  }

  Cue _finish() {
    final short = math.max(0.0, _lowest - _deep);
    lastScore = (100 - short * 1.6 - _worstBack * 1.5).clamp(20, 100).round();
    final cue = _worstBack > 12
        ? (_squat ? Cue.chestUp : Cue.hipsUp)
        : short > 12
            ? Cue.lower
            : lastScore >= 90
                ? Cue.great
                : Cue.good;
    reps++;
    _total += lastScore;
    _down = false;
    _lowest = 180;
    _worstBack = 0;
    return cue;
  }
}
