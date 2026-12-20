import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'ui.dart';

enum TabIcon { scan, words, coach, arena, guard }

/// The bar that floats over every main screen. One highlight glides to the
/// chosen part, and its icon fills with colour.
class FloatingTabs extends StatelessWidget {
  const FloatingTabs({super.key, required this.labels, required this.at, required this.onTap, required this.dark});
  final List<String> labels;
  final int at;
  final ValueChanged<int> onTap;
  final bool dark;

  static const double height = 68;

  @override
  Widget build(BuildContext context) {
    final still = calm(context), safe = MediaQuery.viewPaddingOf(context).bottom, on = dark ? Colors.white : ink, n = labels.length;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 10, 16, safe > 0 ? safe + 2 : 14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        height: height,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: dark ? const Color(0xF51A3F39) : const Color(0xFAFFFFFF),
          borderRadius: BorderRadius.circular(height / 2),
          // A thin bright edge, as light catches it.
          border: Border.all(color: dark ? const Color(0x26FFFFFF) : const Color(0x0F12302C)),
          boxShadow: [
            BoxShadow(color: Color(dark ? 0x66000000 : 0x2412302C), blurRadius: 28, offset: const Offset(0, 10)),
            BoxShadow(color: Color(dark ? 0x33000000 : 0x1012302C), blurRadius: 4, offset: const Offset(0, 1)),
          ],
        ),
        child: Stack(children: [
          AnimatedAlign(
            duration: still ? Duration.zero : glideTime,
            curve: glideCurve,
            alignment: AlignmentDirectional(-1 + 2 * at / (n - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                    color: dark ? const Color(0x24FFFFFF) : const Color(0xFFF6EDDF), borderRadius: BorderRadius.circular(height / 2)),
              ),
            ),
          ),
          Row(children: [
            for (final (i, label) in labels.indexed)
              Expanded(
                child: Press(
                  label: label,
                  selected: i == at,
                  onTap: () => onTap(i),
                  child: SizedBox.expand(
                    child: TweenAnimationBuilder(
                      tween: Tween(end: i == at ? 1.0 : 0.0),
                      duration: Duration(milliseconds: still ? 0 : 260),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) {
                        final c = Color.lerp(dark ? const Color(0xFFB9CFCB) : const Color(0xFF5E7672), on, v)!;
                        return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          CustomPaint(size: const Size.square(27), painter: _Glyph(TabIcon.values[i], c, v)),
                          const SizedBox(height: 3),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(label,
                                  maxLines: 1,
                                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
                                  style: TextStyle(
                                      fontSize: 12, height: 1.2, color: c, fontWeight: FontWeight.lerp(FontWeight.w600, FontWeight.w800, v))),
                            ),
                          ),
                        ]);
                      },
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}

/// One family of icons on a 24 grid: the same line everywhere, and a single
/// orange part that appears when chosen.
class _Glyph extends CustomPainter {
  const _Glyph(this.icon, this.color, this.on);
  final TabIcon icon;
  final Color color;
  final double on;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = Hue.orange.withValues(alpha: on);
    switch (icon) {
      case TabIcon.scan:
        for (var i = 0; i < 4; i++) {
          canvas.save();
          canvas.translate(12, 12);
          canvas.rotate(i * math.pi / 2);
          canvas.drawPath(
              Path()
                ..moveTo(-9, -4.6)
                ..lineTo(-9, -5.6)
                ..arcToPoint(const Offset(-5.6, -9), radius: const Radius.circular(3.4))
                ..lineTo(-4.6, -9),
              line);
          canvas.restore();
        }
        canvas.drawCircle(const Offset(12, 12), 4.1, fill);
        canvas.drawCircle(const Offset(12, 12), 4.1, line);
      case TabIcon.words:
        // Cards in a wallet, as on the screen it opens.
        canvas.drawPath(
            Path()
              ..moveTo(7.4, 3.6)
              ..lineTo(16.6, 3.6),
            line);
        canvas.drawPath(
            Path()
              ..moveTo(5.4, 7)
              ..lineTo(18.6, 7),
            line);
        final card = RRect.fromRectAndRadius(const Rect.fromLTRB(3.2, 10.4, 20.8, 20.8), const Radius.circular(3.4));
        canvas.drawRRect(card, fill);
        canvas.drawRRect(card, line);
      case TabIcon.coach:
        canvas.drawLine(const Offset(8.6, 12), const Offset(15.4, 12), line);
        for (final x in const [6.4, 17.6]) {
          final plate = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 12), width: 4.4, height: 13.2), const Radius.circular(2));
          canvas.drawRRect(plate, fill);
          canvas.drawRRect(plate, line);
        }
        canvas.drawLine(const Offset(1.8, 10.2), const Offset(1.8, 13.8), line);
        canvas.drawLine(const Offset(22.2, 10.2), const Offset(22.2, 13.8), line);
      case TabIcon.arena:
        final cup = Path()
          ..moveTo(7, 3.4)
          ..lineTo(17, 3.4)
          ..lineTo(17, 9)
          ..arcToPoint(const Offset(7, 9), radius: const Radius.circular(5))
          ..close();
        canvas.drawPath(cup, fill);
        canvas.drawPath(cup, line);
        canvas.drawPath(
            Path()
              ..moveTo(7, 5.4)
              ..lineTo(3.4, 5.4)
              ..quadraticBezierTo(3.4, 10.2, 7.4, 10.6)
              ..moveTo(17, 5.4)
              ..lineTo(20.6, 5.4)
              ..quadraticBezierTo(20.6, 10.2, 16.6, 10.6)
              ..moveTo(12, 14.2)
              ..lineTo(12, 20.4)
              ..moveTo(8, 20.4)
              ..lineTo(16, 20.4),
            line);
      case TabIcon.guard:
        final shield = Path()
          ..moveTo(12, 2.8)
          ..quadraticBezierTo(15.6, 5.4, 19.8, 5.5)
          ..lineTo(19.8, 11.4)
          ..cubicTo(19.8, 16.4, 16.4, 19.6, 12, 21.4)
          ..cubicTo(7.6, 19.6, 4.2, 16.4, 4.2, 11.4)
          ..lineTo(4.2, 5.5)
          ..quadraticBezierTo(8.4, 5.4, 12, 2.8)
          ..close();
        canvas.drawPath(shield, fill);
        canvas.drawPath(shield, line);
        canvas.drawPath(
            Path()
              ..moveTo(8.8, 11.9)
              ..lineTo(11.2, 14.2)
              ..lineTo(15.3, 9.8),
            line);
    }
  }

  @override
  bool shouldRepaint(_Glyph o) => o.icon != icon || o.color != color || o.on != on;
}
