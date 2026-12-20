import 'package:flutter/material.dart';

import 'brain.dart';
import 'buddy.dart';

const colors = BuddyColors();
const paper = Color(0xFFFFF9F0), soft = Color(0xFFF4EADB), muted = Color(0xFF56706C), deep = Color(0xFF17433D);

/// The big button used across the app.
class BigButton extends StatelessWidget {
  const BigButton(this.label, {super.key, required this.onTap, this.icon, this.quiet = false});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool quiet;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        onPressed: onTap,
        icon: icon == null ? null : Icon(icon, size: 22),
        label: Text(label, textAlign: TextAlign.center),
        style: FilledButton.styleFrom(
          backgroundColor: quiet ? soft : colors.body,
          foregroundColor: colors.ink,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        ),
      );
}

void say(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(
    content: Text(text, style: const TextStyle(fontSize: 16)),
    behavior: SnackBarBehavior.floating,
    backgroundColor: colors.ink,
  ));

/// A screen title with the language choice beside it.
class TopBar extends StatelessWidget {
  const TopBar(this.title, this.lang, this.onLang, {super.key, this.light = false});
  final String title;
  final Lang lang;
  final ValueChanged<Lang> onLang;
  final bool light;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: light ? Colors.white : colors.ink, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.5)),
        ),
        LangPicker(lang, onLang, light: !light),
      ]);
}

class LangPicker extends StatelessWidget {
  const LangPicker(this.value, this.onChanged, {super.key, this.light = false});
  final bool light;
  final Lang value;
  final ValueChanged<Lang> onChanged;

  @override
  Widget build(BuildContext context) => PopupMenuButton<Lang>(
        initialValue: value,
        onSelected: onChanged,
        tooltip: 'Language',
        color: paper,
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        itemBuilder: (_) => [
          for (final l in Lang.values)
            PopupMenuItem(
                value: l, child: Text(l.label, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: colors.ink))),
        ],
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: light ? soft : const Color(0xCC12302C), borderRadius: BorderRadius.circular(24)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(value.label, style: TextStyle(color: light ? ink : Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(width: 4),
            Icon(Icons.expand_more_rounded, color: light ? ink : Colors.white, size: 22),
          ]),
        ),
      );
}

/// Card colours. Ink text is readable on all of them.
class Hue {
  static const orange = Color(0xFFFF8A3D), sun = Color(0xFFFFD45C), teal = Color(0xFF35D0BF), coral = Color(0xFFFF7B72);
  static const sky = Color(0xFF6FB9FF), lime = Color(0xFFB7DF5A), pink = Color(0xFFFF9EC4);
  static const all = [teal, coral, sun, sky, lime, pink, orange];

  /// Always the same colour for the same text.
  static Color of(String s) => all[s.runes.fold(0, (a, c) => (a * 31 + c) & 0xFFFFFF) % all.length];
}

const ink = Color(0xFF12302C), night = Color(0xFF0B1F1C), mist = Color(0xFFA9C4BF), alarm = Color(0xFFC62F2B);
const okGreen = Color(0xFF0F6F65);

/// One curve and one speed for everything that moves.
const glideTime = Duration(milliseconds: 440);
const glideCurve = Cubic(.22, 1, .36, 1);

bool calm(BuildContext c) => MediaQuery.maybeDisableAnimationsOf(c) ?? false;

TextStyle heavy(double size, {Color color = ink, double? height}) => TextStyle(
    fontSize: size, fontWeight: FontWeight.w800, color: color, height: height, letterSpacing: size >= 30 ? -size * .02 : 0);

/// Shrinks a little while a finger is on it.
class Press extends StatefulWidget {
  const Press({super.key, required this.child, required this.onTap, this.label, this.selected});
  final Widget child;
  final VoidCallback? onTap;

  /// For screen readers. Without it the text inside is read.
  final String? label;
  final bool? selected;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: widget.onTap != null,
        label: widget.label,
        selected: widget.selected,
        excludeSemantics: widget.label != null,
        onTap: widget.label == null ? null : widget.onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: widget.onTap == null ? null : (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          child: AnimatedScale(
            scale: _down && !calm(context) ? .97 : 1,
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOut,
            child: widget.child,
          ),
        ),
      );
}

/// The one main button of a screen.
class MainButton extends StatelessWidget {
  const MainButton(this.text,
      {super.key, required this.onTap, this.icon, this.color = Hue.orange, this.on = ink, this.height = 60, this.size = 19});
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color, on;
  final double height, size;

  /// Dark, for coloured screens.
  const MainButton.dark(this.text, {super.key, required this.onTap, this.icon, this.height = 64, this.size = 20})
      : color = ink,
        on = Colors.white;

  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: onTap == null ? .45 : 1,
          child: Container(
            constraints: BoxConstraints(minHeight: height),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height > 100 ? 40 : 32)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, color: on, size: size * 1.35), const SizedBox(width: 10)],
              Flexible(child: Text(text, textAlign: TextAlign.center, style: heavy(size, color: on, height: 1.2))),
            ]),
          ),
        ),
      );
}

/// A round button with one icon.
class RoundButton extends StatelessWidget {
  const RoundButton(this.icon, {super.key, required this.label, required this.onTap, this.color = soft, this.on = ink, this.size = 48});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color color, on;
  final double size;

  @override
  Widget build(BuildContext context) => Press(
        label: label,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, color: on, size: size * .48),
        ),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.icon, this.color = const Color(0xCC0B1F1C), this.on = Colors.white});
  final String text;
  final IconData? icon;
  final Color color, on;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 18, color: on), const SizedBox(width: 6)],
          Flexible(
            child: Text(text,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: on, fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ]),
      );
}

/// A choice between a few words.
class Segments<T> extends StatelessWidget {
  const Segments(this.items, this.value, this.onChanged, {super.key, this.color = soft});
  final Map<T, String> items;
  final T value;
  final ValueChanged<T> onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          for (final e in items.entries)
            Expanded(
              child: Press(
                selected: e.key == value,
                onTap: () => onChanged(e.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(color: e.key == value ? ink : ink.withValues(alpha: 0), borderRadius: BorderRadius.circular(20)),
                  child: Text(e.value,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, height: 1.2, fontWeight: FontWeight.w700, color: e.key == value ? Colors.white : ink)),
                ),
              ),
            ),
        ]),
      );
}

/// A back button and a title.
class BackBar extends StatelessWidget {
  const BackBar(this.title, {super.key, this.onBack, this.trailing});
  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(children: [
          RoundButton(Icons.arrow_back_rounded,
              label: MaterialLocalizations.of(context).backButtonTooltip,
              color: const Color(0x80FFFFFF),
              onTap: onBack ?? () => Navigator.of(context).maybePop()),
          const SizedBox(width: 12),
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: heavy(24))),
          ?trailing,
        ]),
      );
}

/// The new screen grows out of the card that was tapped. Going back shrinks it
/// into the same card, and either can be turned around halfway.
Route<T> growRoute<T>(BuildContext from, Widget page, {double radius = 34}) {
  final box = from.findRenderObject() as RenderBox?;
  final start = box == null || !box.attached ? null : box.localToGlobal(Offset.zero) & box.size;
  return PageRouteBuilder<T>(
    transitionDuration: glideTime,
    reverseTransitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (context, a, _, child) {
      if (calm(context) || start == null) return FadeTransition(opacity: a, child: child);
      final t = CurvedAnimation(parent: a, curve: glideCurve, reverseCurve: glideCurve.flipped);
      return AnimatedBuilder(
        animation: t,
        child: child,
        builder: (context, child) {
          if (t.value >= 1) return child!;
          final all = Offset.zero & MediaQuery.sizeOf(context);
          return ClipRRect(clipper: _Grow(Rect.lerp(start, all, t.value)!, radius), child: child);
        },
      );
    },
  );
}

class _Grow extends CustomClipper<RRect> {
  const _Grow(this.rect, this.radius);
  final Rect rect;
  final double radius;
  @override
  RRect getClip(Size size) => RRect.fromRectAndRadius(rect, Radius.circular(radius));
  @override
  bool shouldReclip(_Grow old) => old.rect != rect;
}

/// The yellow viewfinder corners.
class Corners extends StatelessWidget {
  const Corners({super.key, this.color = Hue.sun});
  final Color color;
  @override
  Widget build(BuildContext context) => IgnorePointer(child: CustomPaint(painter: _CornersPainter(color), child: const SizedBox.expand()));
}

class _CornersPainter extends CustomPainter {
  const _CornersPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color;
    const l = 34.0, r = 16.0;
    for (final (x, y, dx, dy) in [(0.0, 0.0, 1, 1), (s.width, 0.0, -1, 1), (0.0, s.height, 1, -1), (s.width, s.height, -1, -1)]) {
      canvas.drawPath(
          Path()
            ..moveTo(x, y + dy * l)
            ..lineTo(x, y + dy * r)
            ..quadraticBezierTo(x, y, x + dx * r, y)
            ..lineTo(x + dx * l, y),
          p);
    }
  }

  @override
  bool shouldRepaint(_CornersPainter old) => old.color != color;
}

/// A number inside a ring that fills up.
class Ring extends StatelessWidget {
  const Ring(this.value, this.text, {super.key, required this.part, this.size = 92, this.color = Hue.sun});
  final int value;
  final String text;

  /// 0 to 1.
  final double part;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$text $value',
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _RingPainter(part.clamp(0, 1), color),
            child: Padding(
              padding: EdgeInsets.all(size * .17),
              child: FittedBox(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('$value', style: heavy(30, color: Colors.white, height: 1)),
                  Text(text, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.part, this.color);
  final double part;
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero), w = s.width * .1, r = s.width / 2 - w / 2;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawCircle(c, r, Paint()..color = const Color(0xB00B1F1C))
      ..drawCircle(c, r, p..color = const Color(0x40FFFFFF))
      ..drawArc(Rect.fromCircle(center: c, radius: r), -1.5708, 6.2832 * part, false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.part != part || old.color != color;
}

/// The first letter of a name in a coloured circle.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 52, this.id});
  final String name;
  final String? id;
  final double size;

  static Color colorOf(String name, [String? id]) => Hue.of(id ?? name);

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: colorOf(name, id), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3, strokeAlign: BorderSide.strokeAlignOutside)),
          child: Text(name.characters.firstOrNull?.toUpperCase() ?? '?', textScaler: TextScaler.noScaling, style: heavy(size * .42, height: 1.1)),
        ),
      );
}

/// Circles that go out from the middle, like a search.
class Radar extends StatefulWidget {
  const Radar({super.key, required this.child, required this.size});
  final Widget child;
  final double size;
  @override
  State<Radar> createState() => _RadarState();
}

class _RadarState extends State<Radar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    calm(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(painter: _RadarPainter(_c), child: Center(child: widget.child)),
      );
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.t) : super(repaint: t);
  final Animation<double> t;
  @override
  void paint(Canvas canvas, Size s) {
    for (final shift in const [0.0, .5]) {
      final v = (t.value + shift) % 1;
      canvas.drawCircle(
          s.center(Offset.zero),
          s.width / 2 * (.5 + v * .5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = ink.withValues(alpha: .38 * (1 - v)));
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => false;
}
