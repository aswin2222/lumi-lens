import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../brain.dart';
import '../buddy.dart';
import '../coach.dart';
import '../figure.dart';
import '../ui.dart';
import '../words.dart';
import 'arena.dart';
import 'history_screen.dart';
import 'room_screen.dart';

String troubleText(ArenaTrouble t, Lang l) => switch (t) {
      ArenaTrouble.notFound => W.roomNotFound,
      ArenaTrouble.busy => W.roomBusy,
      ArenaTrouble.removed => W.removedYou,
      ArenaTrouble.noRadio => W.noRadio,
      ArenaTrouble.hostGone => W.hostGone,
    }[l];

/// The gym: make a room, join one, see who wins, look back. Nothing else.
class ArenaScreen extends StatelessWidget {
  const ArenaScreen({super.key, required this.app, required this.brain});
  final AppState app;
  final Brain brain;

  @override
  Widget build(BuildContext context) {
    final l = app.lang;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: _Name())),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .56),
              child: Pill(W.noInternetNeeded[l], icon: Icons.check_rounded, color: soft, on: ink),
            ),
          ]),
          const SizedBox(height: 14),
          Expanded(
            flex: 135,
            child: _Tile(
              color: Hue.orange,
              label: W.createRoom[l],
              open: () => CreateScreen(app: app, brain: brain),
              child: Stack(children: [
                const Positioned(right: -14, bottom: -14, child: Buddy(size: 190, mood: BuddyMood.talking)),
                Positioned(left: 22, right: 150, bottom: 20, child: _title(W.createRoom[l], 40)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            flex: 100,
            child: _Tile(
              color: Hue.sky,
              label: W.joinShort[l],
              open: () => JoinScreen(app: app, brain: brain),
              child: Stack(children: [
                Positioned(
                  right: -4,
                  top: 0,
                  bottom: 0,
                  child: Center(child: Radar(size: 160, child: Avatar(app.nickname.isEmpty ? 'L' : app.nickname, size: 56))),
                ),
                Positioned(left: 22, right: 160, bottom: 20, child: _title(W.joinShort[l], 34)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 108,
            child: Row(children: [
              Expanded(
                child: _Tile(
                  color: Hue.sun,
                  label: W.leaderboard[l],
                  open: () => LeaderboardScreen(app: app),
                  child: _small(Icons.emoji_events_rounded, W.leaderboard[l]),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Tile(
                  color: Hue.lime,
                  label: W.history[l],
                  open: () => HistoryScreen(app: app),
                  child: _small(Icons.history_rounded, W.history[l]),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  static Widget _title(String t, double size) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.bottomLeft, child: Text(t.replaceFirst(' ', '\n'), style: heavy(size, height: 1.1)));

  static Widget _small(IconData i, String t) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Icon(i, size: 32, color: ink),
          FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: heavy(18))),
        ]),
      );
}

class _Name extends StatelessWidget {
  const _Name();
  @override
  Widget build(BuildContext context) => Text('FitArena', style: heavy(26));
}

class _Tile extends StatelessWidget {
  const _Tile({required this.color, required this.label, required this.open, required this.child});
  final Color color;
  final String label;
  final Widget Function() open;
  final Widget child;

  @override
  Widget build(BuildContext context) => Press(
        label: label,
        onTap: () => Navigator.of(context, rootNavigator: true).push(growRoute<void>(context, open(), radius: 32)),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(32)),
          child: child,
        ),
      );
}

/// A coloured field with its name inside.
class BigField extends StatelessWidget {
  const BigField(this.label, this.controller, {super.key, this.max = 16, this.onChanged});
  final String label;
  final TextEditingController controller;
  final int max;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        maxLength: max,
        onChanged: onChanged,
        textCapitalization: TextCapitalization.words,
        style: heavy(21),
        cursorColor: ink,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.w700),
          floatingLabelStyle: const TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.w700),
          counterText: '',
          filled: true,
          // White while typing. This kind of border keeps the small label inside.
          fillColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.focused) ? Colors.white : const Color(0x80FFFFFF)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          border: UnderlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
          focusedBorder: UnderlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
        ),
      );
}

/// Which exercise, and for how long.
class ChallengePicker extends StatelessWidget {
  const ChallengePicker({super.key, required this.lang, required this.exercise, required this.seconds, required this.onPick});
  final Lang lang;
  final Exercise exercise;
  final int seconds;
  final void Function(Exercise e, int seconds) onPick;

  static const times = [30, 60, 120, 180];

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(W.pickOne[lang], style: heavy(19)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: .8,
          children: [
            for (final e in Exercise.values)
              Press(
                label: exerciseName(e, lang),
                selected: e == exercise,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onPick(e, seconds);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: e == exercise ? Colors.white : const Color(0x66FFFFFF),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: ink.withValues(alpha: e == exercise ? 1 : 0), width: 4),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Flexible(child: FittedBox(child: Figure(e, size: 50))),
                    const SizedBox(height: 4),
                    FittedBox(fit: BoxFit.scaleDown, child: Text(exerciseName(e, lang), style: heavy(15))),
                  ]),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text(W.howLong[lang], style: heavy(19)),
        const SizedBox(height: 10),
        Segments<int>({for (final s in times) s: lengthText(s, lang)}, seconds, (s) => onPick(exercise, s), color: const Color(0x66FFFFFF)),
      ]);
}

class CreateScreen extends StatefulWidget {
  const CreateScreen({super.key, required this.app, required this.brain});
  final AppState app;
  final Brain brain;

  @override
  State<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends State<CreateScreen> {
  late final _name = TextEditingController(text: widget.app.nickname);
  final _room = TextEditingController();
  Exercise _exercise = Exercise.squat;
  int _seconds = 60;

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    super.dispose();
  }

  void _make() {
    final l = widget.app.lang, name = _name.text.trim();
    if (name.isEmpty) return say(context, W.yourName[l]);
    final room = _room.text.trim().isEmpty ? name : _room.text.trim();
    widget.app.setName(name);
    widget.app.arena.create(room: room, exercise: _exercise, seconds: _seconds);
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => RoomScreen(app: widget.app, brain: widget.brain)));
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.app.lang;
    return Scaffold(
      backgroundColor: Hue.orange,
      body: SafeArea(
        child: Column(children: [
          BackBar(W.createRoom[l]),
          Expanded(
            child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(20, 4, 20, 16), children: [
              Row(children: [
                ValueListenableBuilder(valueListenable: _name, builder: (_, v, _) => Avatar(v.text, size: 56)),
                const SizedBox(width: 12),
                Expanded(child: BigField(W.yourName[l], _name)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                const CircleAvatar(radius: 28, backgroundColor: Color(0x80FFFFFF), child: Icon(Icons.emoji_events_rounded, color: ink, size: 28)),
                const SizedBox(width: 12),
                Expanded(child: BigField(W.roomName[l], _room, max: 20)),
              ]),
              const SizedBox(height: 20),
              ChallengePicker(
                lang: l,
                exercise: _exercise,
                seconds: _seconds,
                onPick: (e, s) => setState(() {
                  _exercise = e;
                  _seconds = s;
                }),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: SizedBox(width: double.infinity, child: MainButton.dark(W.makeRoom[l], onTap: _make)),
          ),
        ]),
      ),
    );
  }
}

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, required this.app, required this.brain});
  final AppState app;
  final Brain brain;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  late final _name = TextEditingController(text: widget.app.nickname);
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  late final Arena _arena = widget.app.arena;
  bool _in = false;

  @override
  void initState() {
    super.initState();
    _arena.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => _arena.find());
  }

  @override
  void dispose() {
    _arena.removeListener(_changed);
    if (!_in) WidgetsBinding.instance.addPostFrameCallback((_) => _arena.leave());
    _name.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted || _in) return;
    if (_arena.phase == Phase.lobby || _arena.phase == Phase.place) {
      _in = true;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => RoomScreen(app: widget.app, brain: widget.brain)));
      return;
    }
    // Turned away: say why, and keep looking.
    if (_arena.phase == Phase.off && _arena.trouble != null) {
      say(context, troubleText(_arena.trouble!, widget.app.lang));
      _arena.find();
    }
    setState(() {});
  }

  void _join(String code) {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _code.clear();
      return say(context, W.yourName[widget.app.lang]);
    }
    FocusScope.of(context).unfocus();
    widget.app.setName(name);
    _arena.join(code);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.app.lang, joining = _arena.phase == Phase.joining, trouble = _arena.trouble;
    return Scaffold(
      backgroundColor: Hue.sky,
      body: SafeArea(
        child: Column(children: [
          BackBar(W.joinShort[l]),
          Expanded(
            child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), children: [
              Row(children: [
                ValueListenableBuilder(valueListenable: _name, builder: (_, v, _) => Avatar(v.text, size: 56)),
                const SizedBox(width: 12),
                Expanded(child: BigField(W.yourName[l], _name)),
              ]),
              const SizedBox(height: 8),
              Center(child: Radar(size: 250, child: Buddy(size: 130, mood: joining ? BuddyMood.thinking : BuddyMood.listening))),
              const SizedBox(height: 8),
              if (trouble != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(troubleText(trouble, l), textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink)),
                ),
              Text(joining ? W.connecting[l] : (_arena.nearby.isEmpty ? W.searching[l] : W.foundNear[l]), style: heavy(19)),
              const SizedBox(height: 10),
              for (final c in _arena.nearby.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Press(
                    onTap: joining ? null : () => _join(c.code),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
                      child: Row(children: [
                        Avatar(c.room, size: 52),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(c.room, style: heavy(20)),
                            Text('${exerciseName(c.exercise, l)}, ${lengthText(c.seconds, l)}, ${c.people} ${(c.people == 1 ? W.person : W.people)[l]}',
                                style: const TextStyle(fontSize: 16, color: ink, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: ink, size: 30),
                      ]),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Text(W.typeCode[l], style: heavy(19)),
              const SizedBox(height: 10),
              _codeEntry(l, joining),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _codeEntry(Lang l, bool joining) => Semantics(
        label: W.roomCode[l],
        textField: true,
        child: Stack(children: [
          ValueListenableBuilder(valueListenable: _code, builder: (_, v, _) => ExcludeSemantics(child: CodeBoxes(v.text, active: _codeFocus.hasFocus))),
          // The real field lies on top, unseen, so the keyboard and pasting work.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _code,
                focusNode: _codeFocus,
                enabled: !joining,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                expands: true,
                maxLines: null,
                onChanged: (t) {
                  if (t.length == 6) _join(t);
                },
              ),
            ),
          ),
        ]),
      );
}

/// A six digit code, one box each.
class CodeBoxes extends StatelessWidget {
  const CodeBoxes(this.code, {super.key, this.active = false});
  final String code;
  final bool active;

  @override
  Widget build(BuildContext context) => Semantics(
        label: code.split('').join(' '),
        excludeSemantics: true,
        child: Row(children: [
          for (var i = 0; i < 6; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: ink.withValues(alpha: active && i == code.length ? 1 : 0), width: 3),
                ),
                child: Text(i < code.length ? code[i] : '', textScaler: TextScaler.noScaling, style: heavy(38)),
              ),
            ),
          ],
        ]),
      );
}
