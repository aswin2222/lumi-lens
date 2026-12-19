import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// What the buddy is doing right now. Change it and he moves there smoothly.
enum BuddyMood { idle, scanning, found, listening, thinking, talking }

/// The colours that make him yours. Change these first.
class BuddyColors {
  const BuddyColors({
    this.body = const Color(0xFFFF8A3D),
    this.lens = const Color(0xFF17BFAE),
    this.ink = const Color(0xFF12302C),
    this.spark = const Color(0xFFFFD45C),
  });
  final Color body, lens, ink, spark;
}

/// A little creature with a camera lens for an eye. Drawn in code, so there
/// are no image files: he stays sharp at any size.
///
/// Tap him and he presses his shutter button and hops. Drag him and he
/// stretches, then wobbles back. His eye follows the finger.
class Buddy extends StatefulWidget {
  const Buddy({
    super.key,
    this.mood = BuddyMood.idle,
    this.size = 200,
    this.colors = const BuddyColors(),
    this.level,
    this.lookAt,
    this.onTap,
  });

  final BuddyMood mood;
  final double size;
  final BuddyColors colors;

  /// Loudness from 0 to 1. Connect the microphone while listening and the
  /// voice while talking. Left empty, he moves by himself.
  final double? level;

  /// Where to look, from (-1, -1) top left to (1, 1) bottom right.
  final Offset? lookAt;
  final VoidCallback? onTap;

  @override
  State<Buddy> createState() => _BuddyState();
}

/// A damped spring. Higher [k] is quicker; lower [c] wobbles more.
class _Spring {
  _Spring(this.k, this.c, [this.x = 0]) : to = x;
  final double k, c;
  double x, to, v = 0;
  void step(double dt) {
    const n = 4;
    for (var i = 0; i < n; i++) {
      v += (k * (to - x) - c * v) * dt / n;
      x += v * dt / n;
    }
  }
}

class _Spark {
  _Spark(this.x, this.y, this.vx, this.vy, this.size, this.star);
  double x, y, vx, vy, age = 0;
  final double size;
  final bool star;
}

class _BuddyState extends State<Buddy> with SingleTickerProviderStateMixin {
  final _random = math.Random();
  late final Ticker _ticker = createTicker(_tick)..start();
  final _frame = ValueNotifier(0);

  final squash = _Spring(320, 13), pullX = _Spring(230, 13), pullY = _Spring(230, 13);
  final lookX = _Spring(120, 18), lookY = _Spring(120, 18);
  final armL = _Spring(150, 13, .3), armR = _Spring(150, 13, .3);
  final hole = _Spring(170, 15, .6), lidTop = _Spring(200, 22), lidLow = _Spring(200, 22);
  final mouth = _Spring(260, 20), smile = _Spring(140, 16, 1), tilt = _Spring(110, 12);
  final button = _Spring(420, 20);
  late final _springs = [squash, pullX, pullY, lookX, lookY, armL, armR, hole, lidTop, lidLow, mouth, smile, tilt, button];

  final sparks = <_Spark>[];
  double t = 0, since = 0, ring = 0, y = 0, blink = 0;
  double _vy = 0, _last = 0, _dt = 0, _crouch = 0, _happy = 0, _nextBlink = 2, _blinkAt = -9;
  int _hops = 0;
  bool _air = false, _moved = false;
  Offset? _finger, _grab;

  @override
  void initState() {
    super.initState();
    _ticker;
    _enter();
  }

  @override
  void didUpdateWidget(Buddy old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) _enter();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  bool get _calm => MediaQuery.disableAnimationsOf(context);

  void _enter() {
    since = 0;
    squash.v -= .6;
    if (widget.mood == BuddyMood.found) {
      _hops = 2;
      _burst(14);
    } else {
      _hops = 0;
    }
  }

  void _burst(int n) {
    for (var i = 0; i < n; i++) {
      final a = i / n * 2 * math.pi + _random.nextDouble() * .4;
      final speed = 170 + 90 * _random.nextDouble();
      sparks.add(_Spark(math.cos(a) * 80, math.sin(a) * 72, math.cos(a) * speed, math.sin(a) * speed - 90,
          4 + 5 * _random.nextDouble(), i.isEven));
    }
  }

  Offset _unit(Offset p) => Offset(p.dx / widget.size * 2 - 1, p.dy / widget.size * 2 - 1);

  void _down(PointerDownEvent e) {
    _grab = e.localPosition;
    _finger = _unit(e.localPosition);
    _moved = false;
    button.to = 1;
    squash.to = .07;
  }

  void _move(PointerMoveEvent e) {
    _finger = _unit(e.localPosition);
    final d = (e.localPosition - _grab!) * (240 / widget.size);
    if (d.distance > 12) _moved = true;
    if (!_moved || _calm) return;
    squash.to = 0;
    // Pulling gets harder the further the finger goes.
    double rubber(double v) => v.sign * 75 * v.abs() / (v.abs() + 95);
    pullX
      ..x = pullX.to = rubber(d.dx)
      ..v = 0;
    pullY
      ..x = pullY.to = rubber(d.dy)
      ..v = 0;
  }

  void _up({required bool tapped}) {
    _finger = _grab = null;
    squash.to = pullX.to = pullY.to = button.to = 0;
    _happy = t + 1.1;
    if (!tapped || _moved) return;
    HapticFeedback.lightImpact();
    _hops = math.max(_hops, 1);
    _burst(8);
    widget.onTap?.call();
  }

  void _tick(Duration elapsed) {
    final now = elapsed.inMicroseconds / 1e6;
    final dt = (now - _last).clamp(0.0, .04);
    _last = now;
    _dt = dt;
    t += dt;
    since += dt;
    _pose();

    if (!_calm) {
      // A hop: crouch, jump, land softly.
      if (_hops > 0 && !_air && _crouch == 0) {
        _crouch = t + .09;
        squash.to = .16;
        _hops--;
      }
      if (_crouch > 0 && t >= _crouch) {
        _crouch = 0;
        _air = true;
        _vy = 400;
        squash
          ..to = 0
          ..v = -2.4;
      }
      if (_air) {
        y += _vy * dt;
        _vy -= 1550 * dt;
        if (y <= 0) {
          y = 0;
          _air = false;
          squash.v += 2.8;
        }
      }
    } else {
      _hops = 0;
      sparks.clear();
    }
    for (final s in _springs) {
      s.step(dt);
    }

    if (t > _nextBlink) {
      _blinkAt = t;
      _nextBlink = t + 2.4 + 2.6 * _random.nextDouble();
    }
    final b = t - _blinkAt;
    blink = b < .08 ? b / .08 : b < .12 ? 1 : b < .3 ? 1 - (b - .12) / .18 : 0;

    for (final s in sparks) {
      s.age += dt;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.vy += 380 * dt;
    }
    sparks.removeWhere((s) => s.age > .8);
    _frame.value++;
  }

  /// Where every part wants to be for each mood. Tune his personality here.
  void _pose() {
    final sin = math.sin;
    final level = widget.level;
    var look = widget.lookAt ?? Offset.zero;
    var (al, ar, h, top, low, m, sm, ti) = (.3, .3, .6, .0, .0, .0, 1.0, .0);
    switch (widget.mood) {
      case BuddyMood.idle:
        ti = 2 * sin(t * 1.1);
        // Looks around now and then.
        if (widget.lookAt == null) look = Offset(.7 * sin(t * .5) * (sin(t * .23) > .2 ? 1 : 0), 0);
      case BuddyMood.scanning:
        h = .55 + .4 * sin(t * 7); // focusing in and out
        (m, sm, ti) = (.28, .1, 3 * sin(t * 2.6));
        if (widget.lookAt == null) look = Offset(sin(t * 3.2), .1);
        ring += 3 * _dt;
      case BuddyMood.found:
        final cheer = since < 1.8;
        al = cheer ? 2.5 + .25 * sin(t * 14) : .5;
        ar = cheer ? 2.5 - .25 * sin(t * 14) : .5;
        (h, low, m) = (1, cheer ? .42 : .12, cheer ? .9 : .25);
      case BuddyMood.listening:
        (ar, h, ti, sm) = (2.35, .75 + .25 * (level ?? .5 + .5 * sin(t * 5)), 7, .7);
      case BuddyMood.thinking:
        look = Offset(.7 * sin(t * 1.3), -.9);
        (ar, top, sm, h, ti) = (1.9, .2, -.1, .45, -5 + 2 * sin(t * 1.3));
        ring += .7 * _dt;
      case BuddyMood.talking:
        m = level ?? .2 + .6 * (sin(t * 11) * sin(t * 4.3)).abs();
        (al, ar, ti) = (.7 + .35 * sin(t * 2.9), .7 + .35 * sin(t * 3.7 + 1), 2.5 * sin(t * 2.2));
    }
    if (t < _happy) (low, m, sm) = (.5, .8, 1);
    if (_finger != null) look = _finger!;
    armL.to = al;
    armR.to = ar;
    hole.to = h;
    lidTop.to = top;
    lidLow.to = low;
    mouth.to = m;
    smile.to = sm;
    tilt.to = _calm ? 0 : ti;
    lookX.to = look.dx.clamp(-1, 1);
    lookY.to = look.dy.clamp(-1, 1);
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: widget.onTap != null,
        onTap: widget.onTap,
        label: 'Vaani, ${widget.mood.name}',
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _down,
          onPointerMove: _move,
          onPointerUp: (_) => _up(tapped: true),
          onPointerCancel: (_) => _up(tapped: false),
          child: RepaintBoundary(
            child: CustomPaint(size: Size.square(widget.size), painter: _BuddyPainter(this)),
          ),
        ),
      );
}

class _BuddyPainter extends CustomPainter {
  _BuddyPainter(this.s) : super(repaint: s._frame);
  final _BuddyState s;

  static final _bodyShape = Path()
    ..moveTo(0, -74)
    ..cubicTo(56, -74, 84, -32, 84, 22)
    ..cubicTo(84, 72, 52, 94, 0, 94)
    ..cubicTo(-52, 94, -84, 72, -84, 22)
    ..cubicTo(-84, -32, -56, -74, 0, -74)
    ..close();

  static Color _shade(Color c, double by) => Color.lerp(c, by < 0 ? Colors.black : Colors.white, by.abs())!;

  @override
  void paint(Canvas canvas, Size size) {
    final c = s.widget.colors, t = s.t, mood = s.widget.mood;
    final fill = Paint();
    final dark = _shade(c.body, -.16);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 240);

    final breath = s._calm ? 0.0 : math.sin(t * 1.9) * .014;
    final sq = (s.squash.x - breath - s.pullY.x / 320 * -1).clamp(-.5, .5);
    final sx = 1 + sq * .75, sy = 1 - sq;

    // Shadow: smaller and lighter while he is in the air.
    final near = math.max(.45, 1 - s.y / 150);
    fill.color = Colors.black.withValues(alpha: .2 * near);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(s.pullX.x * .3, 104), width: 132 * near * sx, height: 15 * near), fill);

    canvas.save();
    // Everything moves around the point where he stands.
    canvas.translate(s.pullX.x * .3, 102 - s.y);
    canvas.rotate(s.tilt.x * math.pi / 180);
    canvas.skew(-s.pullX.x * .004, 0);
    canvas.scale(sx, sy);
    canvas.translate(0, -102);

    // Feet.
    fill.color = dark;
    for (final x in [-34.0, 34.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 94), width: 42, height: 20), fill);
    }
    _arm(canvas, -1, s.armL.x, dark);
    _arm(canvas, 1, s.armR.x, dark);

    // The shutter button on his head.
    canvas.save();
    canvas.translate(0, -74);
    fill.color = c.ink;
    canvas.drawRRect(RRect.fromLTRBR(-21, -8, 21, 14, const Radius.circular(6)), fill);
    fill.color = c.spark;
    final press = s.button.x.clamp(0.0, 1.2) * 8;
    canvas.drawRRect(RRect.fromLTRBR(-15, -19 + press, 15, -4 + press, const Radius.circular(6)), fill);
    fill.color = c.ink;
    canvas.drawRect(const Rect.fromLTRB(-21, -5, 21, 8), fill);
    canvas.restore();

    canvas.drawPath(
        _bodyShape,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.4, -.6),
            radius: 1.15,
            colors: [_shade(c.body, .28), c.body, _shade(c.body, -.1)],
            stops: const [0, .55, 1],
          ).createShader(const Rect.fromLTRB(-84, -74, 84, 94)));

    final lx = s.lookX.x, ly = s.lookY.x;
    // Cheeks and mouth slide a little with the look, so the face has depth.
    canvas.save();
    canvas.translate(lx * 4, ly * 3);
    fill.color = const Color(0xFFFF5A5F).withValues(alpha: .38);
    for (final x in [-58.0, 58.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 50), width: 22, height: 13), fill);
    }
    final o = s.mouth.x.clamp(0.0, 1.1), w = 12.0 + o * 3, bend = s.smile.x * 9;
    final lip = Path()
      ..moveTo(-w, 60)
      ..quadraticBezierTo(0, 60 + bend * (1 - o * .7), w, 60)
      ..quadraticBezierTo(0, 60 + bend + o * 34, -w, 60)
      ..close();
    canvas.drawPath(lip, fill..color = c.ink);
    canvas.drawPath(
        lip,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..strokeJoin = StrokeJoin.round
          ..color = c.ink);
    if (o > .45) {
      canvas.save();
      canvas.clipPath(lip);
      canvas.drawOval(Rect.fromCenter(center: Offset(0, 66 + o * 14), width: 18, height: 12),
          fill..color = const Color(0xFFFF6B6B));
      canvas.restore();
    }
    canvas.restore();

    canvas.save();
    canvas.translate(lx * 4, -8 + ly * 3);
    _eye(canvas, c, lx, ly);
    canvas.restore();
    canvas.restore();

    if (mood == BuddyMood.listening) _sound(canvas, c);
    if (mood == BuddyMood.thinking) _dots(canvas, c);
    for (final p in s.sparks) {
      final fade = (1 - p.age / .8).clamp(0.0, 1.0);
      fill.color = (p.star ? c.spark : c.lens).withValues(alpha: fade);
      p.star
          ? canvas.drawPath(_star(p.x, p.y, p.size * 1.7, p.age * 3), fill)
          : canvas.drawCircle(Offset(p.x, p.y), p.size * .6, fill);
    }
    canvas.restore();
  }

  void _arm(Canvas canvas, int side, double angle, Color color) {
    canvas.save();
    canvas.translate(side * 76.0, 26);
    canvas.rotate(-side * angle);
    canvas.drawRRect(RRect.fromLTRBR(-11, -11, 11, 42, const Radius.circular(11)), Paint()..color = color);
    canvas.restore();
  }

  void _eye(Canvas canvas, BuddyColors c, double lx, double ly) {
    final fill = Paint();
    canvas.drawCircle(const Offset(0, 3), 53, fill..color = Colors.black.withValues(alpha: .12));
    canvas.drawCircle(Offset.zero, 52, fill..color = c.ink);
    // The focus ring, with marks that turn while he scans.
    final mark = Paint()
      ..color = Colors.white.withValues(alpha: .55)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 24; i++) {
      final a = i / 24 * 2 * math.pi + s.ring, d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(d * (i % 6 == 0 ? 45.5 : 47), d * 49, mark);
    }
    const r = 43.0;
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)));
    canvas.drawCircle(Offset.zero, r, fill..color = const Color(0xFFFDFBF6));

    canvas.save();
    canvas.translate(lx * 10, ly * 10);
    const iris = 32.0;
    canvas.drawCircle(
        Offset.zero,
        iris,
        Paint()
          ..shader = RadialGradient(colors: [_shade(c.lens, .25), c.lens, _shade(c.lens, -.3)], stops: const [.3, .7, 1])
              .createShader(Rect.fromCircle(center: Offset.zero, radius: iris)));
    // Aperture: a six-sided hole that opens and closes, with the blade edges.
    final open = (8 + 15 * s.hole.x.clamp(0.0, 1.2)) * (1 - s.blink * .6);
    final turn = s.hole.x * .9;
    Offset at(int i, double radius, [double extra = 0]) {
      final a = i / 6 * 2 * math.pi + turn + extra;
      return Offset(math.cos(a), math.sin(a)) * radius;
    }

    final blade = Paint()
      ..color = _shade(c.lens, -.45).withValues(alpha: .65)
      ..strokeWidth = 1.8;
    for (var i = 0; i < 6; i++) {
      canvas.drawLine(at(i, open), at(i, iris, .75), blade);
    }
    final pupil = Path()..addPolygon([for (var i = 0; i < 6; i++) at(i, open)], true);
    canvas.drawPath(pupil, fill..color = c.ink);
    canvas.drawPath(
        pupil,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round
          ..color = c.ink);
    canvas.restore();
    // Light on the glass stays still while the eye moves beneath it.
    canvas.drawCircle(Offset(-12 + lx * 5, -14 + ly * 5), 8, fill..color = Colors.white);
    canvas.drawCircle(Offset(11 + lx * 5, 11 + ly * 5), 3.5, fill..color = Colors.white.withValues(alpha: .85));

    // Eyelids.
    final lid = Paint()..color = _shade(c.body, -.07);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..color = c.ink;
    final top = math.max(s.lidTop.x, s.blink * .62);
    if (top > .01) {
      final yy = -r + top * 2 * r;
      canvas.drawPath(
          Path()
            ..moveTo(-r, -r - 9)
            ..lineTo(r, -r - 9)
            ..lineTo(r, yy)
            ..quadraticBezierTo(0, yy + 10, -r, yy)
            ..close(),
          lid);
      canvas.drawPath(
          Path()
            ..moveTo(r, yy)
            ..quadraticBezierTo(0, yy + 10, -r, yy),
          edge);
    }
    final low = math.max(s.lidLow.x, s.blink * .3);
    if (low > .01) {
      final yy = r - low * 2 * r + 12;
      canvas.drawPath(
          Path()
            ..moveTo(-r, r + 9)
            ..lineTo(r, r + 9)
            ..lineTo(r, yy + 6)
            ..quadraticBezierTo(0, yy - 26, -r, yy + 6)
            ..close(),
          lid);
      canvas.drawPath(
          Path()
            ..moveTo(r, yy + 6)
            ..quadraticBezierTo(0, yy - 26, -r, yy + 6),
          edge);
    }
    canvas.restore();
  }

  /// Sound waves travelling in towards him.
  void _sound(Canvas canvas, BuddyColors c) {
    for (var i = 0; i < 3; i++) {
      final p = 1 - (s.t * .9 + i / 3) % 1;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = c.lens.withValues(alpha: math.sin(p * math.pi) * .9);
      canvas.drawArc(Rect.fromCircle(center: const Offset(62, -22), radius: 26 + p * 30), -.95, .9, false, paint);
    }
  }

  void _dots(Canvas canvas, BuddyColors c) {
    for (var i = 0; i < 3; i++) {
      final up = math.max(0.0, math.sin(s.t * 5 - i * .8));
      canvas.drawCircle(Offset(62 + i * 15.0, -84 - i * 7.0 - up * 8), 4.0 + i, Paint()..color = c.spark);
    }
  }

  static Path _star(double x, double y, double r, double turn) => Path()
    ..addPolygon([
      for (var i = 0; i < 8; i++)
        Offset(x + math.cos(i * math.pi / 4 + turn) * (i.isEven ? r : r * .38),
            y + math.sin(i * math.pi / 4 + turn) * (i.isEven ? r : r * .38))
    ], true);

  @override
  bool shouldRepaint(_BuddyPainter old) => true;
}
