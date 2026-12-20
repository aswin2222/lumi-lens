import 'dart:math' as math;

/// The rules of the walking guide: what one look at the street means, what is
/// worth saying, and when. Pure Dart, so every rule can be tested.
///
/// This is an extra pair of eyes, never a replacement for a white cane or a
/// guide dog. So it never says that a way is clear or safe, never gives a
/// distance in numbers, and always says when it cannot see well.

enum Side { left, ahead, right }

enum Thing {
  hole(urgent: true),
  stairs(urgent: true),
  water(urgent: true),
  vehicle(urgent: true),
  person,
  animal,
  wall,
  door,
  pole,
  fence,
  furniture,
  obstacle;

  const Thing({this.urgent = false});

  /// Things that can make someone fall or hit them.
  final bool urgent;
}

/// One thing in the picture. Places go from 0 (left, top) to 1 (right, bottom).
class Seen {
  const Seen(this.thing, this.left, this.top, this.right, this.bottom, this.sure);
  final Thing thing;
  final double left, top, right, bottom, sure;

  double get middle => (left + right) / 2;
  double get height => bottom - top;
  Side get side => middle < .36 ? Side.left : (middle > .64 ? Side.right : Side.ahead);

  /// Touches the middle part of the picture, where the person is walking.
  bool get inTheWay => right > .36 && left < .64;

  /// How close it seems, from 0 to 1. Things that stand lower in the picture,
  /// or fill more of it, are nearer. This is a feeling, not a distance.
  double get near => math.max(((bottom - .45) / .5).clamp(0, 1).toDouble(), ((height - .35) / .6).clamp(0, 1).toDouble());
}

/// Everything found in one camera picture.
class Look {
  const Look({
    this.seen = const [],
    this.open = const [1, 1, 1],
    this.ground = 1,
    this.light = 120,
    this.detail = 30,
  });

  final List<Seen> seen;

  /// How far the ground goes on to the left, ahead and right: 0 to 1.
  final List<double> open;

  /// How much of the lower part of the picture is ground.
  final double ground;

  /// Average brightness, 0 to 255.
  final double light;

  /// How much the brightness varies. A covered lens has almost none.
  final double detail;
}

/// Reasons why the guide cannot be trusted right now.
enum Trouble { covered, dark, noGround, badAngle, stopped, hot, battery }

enum Buzz { one, two, many, trouble }

class Alert {
  const Alert({this.thing, this.side = Side.ahead, this.openSide, this.trouble, required this.buzz, this.coming = false});
  final Thing? thing;
  final Side side;

  /// The side that looks more open. Only ever information, never an order.
  final Side? openSide;
  final Trouble? trouble;
  final Buzz buzz;

  /// Getting closer quickly.
  final bool coming;

  bool get urgent => buzz == Buzz.many;
  String get key => trouble?.name ?? '${thing!.name}.${side.name}';
}

/// How often the same thing is repeated.
enum Often {
  less(9),
  normal(6),
  more(4);

  const Often(this.seconds);
  final int seconds;
}

class _Track {
  _Track(this.seen, this.since);
  Seen seen;
  final Duration since;
  int hits = 1, misses = 0;

  /// The height, smoothed, and how fast it grows each second.
  late double height = seen.height;
  double growth = 0;
  late Duration last = since;
}

/// Turns looks into a few useful alerts.
class Watcher {
  Watcher({this.often = Often.normal});
  Often often;

  final _tracks = <_Track>[];
  final _said = <String, Duration>{};
  final _troubleSince = <Trouble, Duration>{};
  Duration? _lastAny;
  bool _talking = false;

  /// Nothing can be trusted while one of these is true.
  Trouble? trouble;

  /// [now] only has to go forward. [badAngle] is true when the phone does not
  /// point ahead. While [talking], only dangers in the way come through; the
  /// rest waits instead of being lost.
  Alert? add(Look look, Duration now, {bool badAngle = false, bool talking = false}) {
    _talking = talking;
    final t = _trouble(look, now, badAngle);
    trouble = t;
    if (t != null) {
      // Even then, something clearly close is worth saying.
      final risk = t == Trouble.noGround ? _pick(look, now) : null;
      if (risk != null) return risk;
      return talking ? null : _once(Alert(trouble: t, buzz: Buzz.trouble), now, 12);
    }
    return _pick(look, now);
  }

  Trouble? _trouble(Look look, Duration now, bool badAngle) {
    final is_ = {
      Trouble.covered: look.detail < 6 && look.light < 60,
      Trouble.dark: look.light < 28,
      Trouble.badAngle: badAngle,
      Trouble.noGround: look.ground < .12,
    };
    for (final MapEntry(key: t, value: on) in is_.entries) {
      if (!on) {
        _troubleSince.remove(t);
      } else if (now - (_troubleSince[t] ??= now) >= const Duration(milliseconds: 1800)) {
        return t;
      }
    }
    return null;
  }

  Alert? _pick(Look look, Duration now) {
    _follow(look, now);
    _Track? best;
    var most = 0.0;
    for (final t in _tracks) {
      final s = t.seen;
      // Two looks in a row, so one wrong guess is not spoken.
      if (t.hits < 2 || t.misses > 0) continue;
      if (_talking && !(s.thing.urgent && s.inTheWay)) continue;
      final coming = _coming(t);
      var weight = s.near + (s.thing.urgent ? .5 : 0) + (s.inTheWay ? .4 : 0) + (coming ? .5 : 0);
      if (s.near < (s.thing.urgent ? .15 : .35) && !coming) continue;
      if (!s.inTheWay && s.near < .6 && !coming && !s.thing.urgent) continue;
      if (s.thing == Thing.obstacle) weight -= .2;
      if (!_free(_key(s), now)) continue;
      if (weight > most) (best, most) = (t, weight);
    }
    if (best == null) return null;
    final s = best.seen, coming = _coming(best), ahead = s.inTheWay;
    final side = ahead && s.side != Side.ahead && s.right - s.left > .4 ? Side.ahead : s.side;
    return _once(
      Alert(
        thing: s.thing,
        side: side,
        openSide: side == Side.ahead && !s.thing.urgent ? _openSide(look) : null,
        coming: coming && (s.thing == Thing.person || s.thing == Thing.vehicle || s.thing == Thing.animal),
        buzz: s.thing.urgent && ahead ? Buzz.many : (coming || s.near > .6 ? Buzz.two : Buzz.one),
      ),
      now,
      often.seconds,
      key: _key(s),
    );
  }

  String _key(Seen s) => '${s.thing.name}.${s.side.name}';

  static bool _coming(_Track t) => t.hits >= 3 && t.growth > .12 && t.seen.height > .2;

  bool _free(String key, Duration now) {
    final last = _said[key];
    return last == null || now - last >= Duration(seconds: often.seconds);
  }

  Alert? _once(Alert a, Duration now, int seconds, {String? key}) {
    final k = key ?? a.key, last = _said[k];
    if (last != null && now - last < Duration(seconds: seconds)) return null;
    // Leave quiet between alerts, so the street can still be heard.
    if (!a.urgent && _lastAny != null && now - _lastAny! < const Duration(milliseconds: 1800)) return null;
    _said[k] = now;
    _lastAny = now;
    return a;
  }

  void _follow(Look look, Duration now) {
    final left = [...look.seen];
    for (final t in _tracks) {
      Seen? match;
      var close = .25;
      for (final s in left) {
        final d = (s.middle - t.seen.middle).abs() + (s.bottom - t.seen.bottom).abs() / 2;
        if (s.thing == t.seen.thing && d < close) (match, close) = (s, d);
      }
      if (match == null) {
        t.misses++;
        continue;
      }
      left.remove(match);
      final dt = (now - t.last).inMilliseconds / 1000;
      if (dt > 0) {
        final h = t.height * .5 + match.height * .5;
        t.growth = t.growth * .5 + (h - t.height) / dt * .5;
        t.height = h;
      }
      t
        ..seen = match
        ..last = now
        ..hits += 1
        ..misses = 0;
    }
    _tracks.removeWhere((t) => t.misses > 2);
    _tracks.addAll(left.map((s) => _Track(s, now)));
  }

  static Side? _openSide(Look look) {
    final [l, a, r] = look.open;
    if (math.max(l, r) < .45 || math.max(l, r) < a + .2 || (l - r).abs() < .12) return null;
    return l > r ? Side.left : Side.right;
  }
}
