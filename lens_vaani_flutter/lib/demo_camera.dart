import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Stands in for the camera: a shelf with three things on it. Replace this
/// with CameraPreview from the camera package.
class DemoCamera extends StatelessWidget {
  const DemoCamera({super.key});

  static Rect boxOf(int id, Size s) {
    final u = math.min(s.width / 3.6, s.height / 6.5);
    final floor = s.height * .41;
    final h = [u * .85, u * 1.5, u * 1.05][id], w = [u * .95, u * 1.0, u * .9][id];
    return Rect.fromLTWH(s.width * [.19, .51, .82][id] - w / 2, floor - h, w, h);
  }

  static int? hit(Offset p, Size s) {
    for (var i = 0; i < 3; i++) {
      if (boxOf(i, s).inflate(14).contains(p)) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _Scene()));
}

class _Scene extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint();
    c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E6B62), Color(0xFF17433D)],
          ).createShader(Offset.zero & s));
    // Window light falling across the wall.
    c.drawPath(
        Path()
          ..addPolygon([
            Offset(s.width * .1, 0),
            Offset(s.width * .5, 0),
            Offset(s.width * 1.05, s.height * .41),
            Offset(s.width * .6, s.height * .41)
          ], true),
        p..color = const Color(0x14FFF1C9));
    final floor = s.height * .41;
    c.drawRect(Rect.fromLTWH(0, floor, s.width, 16), p..color = const Color(0xFFC98B52));
    c.drawRect(Rect.fromLTWH(0, floor + 16, s.width, 7), p..color = const Color(0xFF96602F));
    c.drawRect(Rect.fromLTWH(0, floor + 23, s.width, 16), p..color = const Color(0x22000000));

    // Mug.
    var b = DemoCamera.boxOf(0, s);
    final cup = Rect.fromLTRB(b.left, b.top + b.height * .12, b.left + b.width * .74, b.bottom);
    c.drawOval(
        Rect.fromLTWH(cup.right - b.width * .14, cup.top + cup.height * .2, b.width * .36, cup.height * .5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = b.width * .1
          ..color = const Color(0xFFE8E0D0));
    c.drawRRect(
        RRect.fromRectAndCorners(cup,
            topLeft: const Radius.circular(6),
            topRight: const Radius.circular(6),
            bottomLeft: const Radius.circular(20),
            bottomRight: const Radius.circular(20)),
        p..color = const Color(0xFFFFF8EA));
    c.drawRect(Rect.fromLTWH(cup.left, cup.center.dy - 2, cup.width, cup.height * .16),
        p..color = const Color(0xFFE8604C));
    c.drawOval(Rect.fromLTWH(cup.left, cup.top - 7, cup.width, 14), p..color = const Color(0xFFE8E0D0));
    c.drawOval(Rect.fromLTWH(cup.left + 5, cup.top - 4, cup.width - 10, 9), p..color = const Color(0xFF5B3A26));

    // Plant.
    b = DemoCamera.boxOf(1, s);
    final base = Offset(b.center.dx, b.bottom - b.height * .34);
    for (final (a, l) in [(-.95, .62), (.95, .62), (-.5, .82), (.5, .82), (0.0, .97)]) {
      c.save();
      c.translate(base.dx, base.dy);
      c.rotate(a);
      final h = b.height * .66 * l, w = b.width * .17;
      c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(-w * 1.5, -h * .55, 0, -h)
            ..quadraticBezierTo(w * 1.5, -h * .55, 0, 0),
          p..color = a == 0 ? const Color(0xFF8FD16A) : (a.abs() < .6 ? const Color(0xFF6DB955) : const Color(0xFF4E9C49)));
      c.restore();
    }
    final pw = b.width * .34;
    c.drawPath(
        Path()
          ..addPolygon([
            Offset(b.center.dx - pw, base.dy),
            Offset(b.center.dx + pw, base.dy),
            Offset(b.center.dx + pw * .74, b.bottom),
            Offset(b.center.dx - pw * .74, b.bottom)
          ], true),
        p..color = const Color(0xFFE39A5B));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.center.dx - pw * 1.12, base.dy - 4, pw * 2.24, 14), const Radius.circular(5)),
        p..color = const Color(0xFFF2B27A));

    // Clock.
    b = DemoCamera.boxOf(2, s);
    final r = b.width * .46, o = Offset(b.center.dx, b.bottom - r - 6);
    final leg = Paint()
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF24323F);
    for (final d in [-1.0, 1.0]) {
      c.drawLine(o + Offset(d * r * .5, r * .7), Offset(o.dx + d * r * .78, b.bottom - 4), leg);
      c.drawCircle(o + Offset(d * r * .62, -r * .92), r * .34, p..color = const Color(0xFFFFD45C));
    }
    c.drawCircle(o, r, p..color = const Color(0xFF3E8FD0));
    c.drawCircle(o, r * .78, p..color = const Color(0xFFFFFDF6));
    final hand = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF24323F);
    c.drawLine(o, o + Offset(-r * .28, -r * .3), hand);
    c.drawLine(o, o + Offset(r * .42, -r * .3), hand..strokeWidth = 3);
    c.drawCircle(o, 4, p..color = const Color(0xFFE8604C));
  }

  @override
  bool shouldRepaint(_Scene old) => false;
}
