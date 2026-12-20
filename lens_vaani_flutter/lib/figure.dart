import 'package:flutter/material.dart';

import 'coach.dart';
import 'ui.dart';

/// Its own colour for every exercise.
Color hueOf(Exercise e) => switch (e) {
      Exercise.squat => Hue.orange,
      Exercise.pushup => Hue.sky,
      Exercise.curl => Hue.coral,
      Exercise.jack => Hue.sun,
      Exercise.lunge => Hue.lime,
      Exercise.situp => Hue.pink,
      Exercise.plank => Hue.teal,
    };

/// A little person doing the exercise.
class Figure extends StatelessWidget {
  const Figure(this.exercise, {super.key, this.size = 56, this.color = ink});
  final Exercise exercise;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _FigurePainter(exercise, color));
}

/// The head, then lines. On a 64 by 66 board.
const _shapes = <Exercise, ((double, double), List<List<(double, double)>>)>{
  Exercise.squat: ((30, 18), [[(30, 26), (16, 42), (38, 42), (32, 60)], [(30, 28), (48, 32)]]),
  Exercise.pushup: ((54, 32), [[(46, 34), (14, 48), (6, 52)], [(44, 35), (46, 52), (52, 52)]]),
  Exercise.curl: ((30, 12), [[(30, 20), (30, 40), (24, 60)], [(30, 40), (36, 60)], [(30, 22), (24, 34), (38, 26)]]),
  Exercise.jack: ((32, 14), [[(32, 22), (32, 40), (18, 60)], [(32, 40), (46, 60)], [(32, 26), (14, 8)], [(32, 26), (50, 8)]]),
  Exercise.lunge: ((30, 12), [[(30, 20), (30, 38), (46, 38), (46, 58)], [(30, 38), (20, 54), (8, 58)], [(30, 24), (40, 34)]]),
  Exercise.situp: ((20, 24), [[(22, 32), (36, 52), (48, 34), (56, 54)], [(24, 34), (42, 38)]]),
  Exercise.plank: ((54, 30), [[(48, 34), (12, 48), (4, 52)], [(46, 36), (46, 52), (58, 52)]]),
};

class _FigurePainter extends CustomPainter {
  const _FigurePainter(this.e, this.color);
  final Exercise e;
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 66, p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas.scale(k);
    final ((hx, hy), lines) = _shapes[e]!;
    canvas.drawCircle(Offset(hx, hy), 6, p);
    for (final l in lines) {
      canvas.drawPath(Path()..addPolygon([for (final (x, y) in l) Offset(x, y)], false), p);
    }
  }

  @override
  bool shouldRepaint(_FigurePainter old) => old.e != e || old.color != color;
}
