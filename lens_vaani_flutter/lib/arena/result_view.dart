import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../brain.dart';
import '../buddy.dart';
import '../ui.dart';
import '../words.dart';
import 'history_screen.dart';
import 'records.dart';

/// Who won, and everyone's numbers.
class ResultView extends StatelessWidget {
  const ResultView({super.key, required this.challenge, required this.lang, this.me = '', this.buttons = const [], this.onBack});

  /// Null while the last points are still coming in.
  final Challenge? challenge;
  final Lang lang;
  final String me;
  final List<Widget> buttons;
  final VoidCallback? onBack;

  String _headline(Challenge c) {
    final w = c.winners;
    if (w.isEmpty) return W.noPoints[lang];
    if (w.length > 1) return W.draw[lang];
    return '${w.single.name} ${W.wins[lang]}';
  }

  @override
  Widget build(BuildContext context) {
    final c = challenge;
    return ColoredBox(
      color: Hue.sun,
      child: Stack(children: [
        const Positioned.fill(child: ExcludeSemantics(child: CustomPaint(painter: _Rays()))),
        SafeArea(
          child: Column(children: [
            if (onBack != null) BackBar(c?.room ?? '', onBack: onBack),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), children: [
                Center(
                  child: TweenAnimationBuilder(
                    key: ValueKey(c == null),
                    tween: Tween(begin: calm(context) ? 1.0 : .6, end: 1.0),
                    duration: glideTime,
                    curve: Curves.easeOutBack,
                    builder: (_, v, child) => Transform.scale(scale: v, child: child),
                    child: Buddy(size: 170, mood: c == null ? BuddyMood.thinking : BuddyMood.found),
                  ),
                ),
                Semantics(
                  liveRegion: true,
                  header: true,
                  child: Text(c == null ? W.collecting[lang] : _headline(c),
                      textAlign: TextAlign.center, style: heavy(c == null ? 28 : 46, height: 1.1)),
                ),
                if (c != null) ...[
                  const SizedBox(height: 8),
                  Text('${exerciseName(c.exercise, lang)}, ${lengthText(c.seconds, lang)}',
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ink)),
                  // Looking back: when it was, and which room.
                  if (onBack != null)
                    Text('${dayText(c.at, DateTime.now(), lang)}\n${W.roomCode[lang]}: ${c.code}',
                        textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w600, color: ink)),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32)),
                    child: Column(children: [
                      for (final (i, r) in c.results.indexed) ...[
                        if (i > 0) const Divider(height: 1, color: Color(0x1A12302C)),
                        _row(r),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Text(W.estimate[lang], textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ink)),
                ],
              ]),
            ),
            if (buttons.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: buttons),
              ),
          ]),
        ),
      ]),
    );
  }

  Widget _row(Result r) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          SizedBox(width: 26, child: Text('${r.rank}', style: heavy(24))),
          Avatar(r.name, id: r.pid, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.pid == me ? '${r.name} (${W.you[lang]})' : r.name, style: heavy(19)),
              Text('${W.form[lang]} ${r.form}', style: const TextStyle(fontSize: 15, color: muted, fontWeight: FontWeight.w600)),
              Text('${r.invalid} ${W.notCounted[lang]}', style: const TextStyle(fontSize: 15, color: muted, fontWeight: FontWeight.w600)),
              if (!r.sure)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Pill(W.notConfirmed[lang], icon: Icons.wifi_off_rounded, color: Hue.sun, on: ink),
                ),
            ]),
          ),
          Text('${r.valid}', style: heavy(38)),
        ]),
      );
}

class _Rays extends CustomPainter {
  const _Rays();
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height * .2), r = s.width * .95;
    final p = Paint()
      ..shader = const RadialGradient(colors: [Color(0x99FFFFFF), Color(0x00FFFFFF)]).createShader(Rect.fromCircle(center: c, radius: r));
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy)
            ..lineTo(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r)
            ..lineTo(c.dx + math.cos(a + .17) * r, c.dy + math.sin(a + .17) * r)
            ..close(),
          p);
    }
  }

  @override
  bool shouldRepaint(_Rays old) => false;
}
