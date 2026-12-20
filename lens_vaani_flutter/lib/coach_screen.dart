import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'brain.dart';
import 'buddy.dart';
import 'coach.dart';
import 'figure.dart';
import 'link.dart';
import 'pose_camera.dart';
import 'ui.dart';
import 'words.dart';

/// Pick an exercise and practise alone.
class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key, required this.app, required this.brain});
  final AppState app;
  final Brain brain;

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  Exercise _exercise = Exercise.squat;
  final _card = GlobalKey();

  void _practise() => Navigator.of(context, rootNavigator: true)
      .push(growRoute<void>(_card.currentContext!, RoundScreen(app: widget.app, brain: widget.brain, exercise: _exercise), radius: 36));

  @override
  Widget build(BuildContext context) {
    final l = widget.app.lang;
    return SafeArea(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 12, 16, 12), child: TopBar(W.coach[l], l, widget.app.setLang)),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Press(
              label: '${exerciseName(_exercise, l)}. ${W.practice[l]}',
              onTap: _practise,
              child: AnimatedContainer(
                key: _card,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOut,
                decoration: BoxDecoration(color: hueOf(_exercise), borderRadius: BorderRadius.circular(36)),
                child: Stack(children: [
                  Positioned(right: 20, top: 20, child: Figure(_exercise, size: 80)),
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Buddy(size: 210),
                          const SizedBox(height: 8),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: Text(exerciseName(_exercise, l), key: ValueKey(_exercise), style: heavy(46, height: 1.15)),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            itemCount: Exercise.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final e = Exercise.values[i], on = e == _exercise;
              return Press(
                label: exerciseName(e, l),
                selected: on,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _exercise = e);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 68,
                  height: 68,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: hueOf(e),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: ink.withValues(alpha: on ? 1 : 0), width: 4),
                  ),
                  child: Figure(e, size: 40),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: MainButton.dark(W.practice[l], icon: Icons.play_arrow_rounded, onTap: _practise),
        ),
      ]),
    );
  }
}

/// One round alone: the count, the form, and what to fix.
class RoundScreen extends StatefulWidget {
  const RoundScreen({super.key, required this.app, required this.brain, required this.exercise});
  final AppState app;
  final Brain brain;
  final Exercise exercise;

  @override
  State<RoundScreen> createState() => _RoundScreenState();
}

class _RoundScreenState extends State<RoundScreen> {
  late final _judge = Judge(widget.exercise);
  late final _voice = CoachVoice(widget.brain);
  final _id = Link.newId();
  bool _front = true, _denied = false;
  Cue? _cue;
  BuddyMood _mood = BuddyMood.scanning;

  Lang get _lang => widget.app.lang;

  @override
  void initState() {
    super.initState();
    unawaited(_voice.say(standText(widget.exercise, _lang), _lang));
  }

  @override
  void dispose() {
    _voice.stop();
    super.dispose();
  }

  void _body(Skeleton? body, int ms) {
    final before = (_judge.valid, _judge.tracking), cue = _judge.add(body, ms), a = _judge.attempt;
    if (cue == null && before == (_judge.valid, _judge.tracking)) return;
    setState(() {
      if (cue != null) {
        _cue = cue;
        _mood = switch (cue) {
          Cue.good || Cue.great => BuddyMood.found,
          Cue.lost || Cue.start => BuddyMood.scanning,
          _ => BuddyMood.talking,
        };
      }
    });
    if (a != null && !widget.exercise.isHold) a.ok ? HapticFeedback.mediumImpact() : HapticFeedback.vibrate();
    if (cue != null) {
      final count = a != null && a.ok ? '${_judge.valid}. ' : '';
      unawaited(_voice.say('$count${cueText(cue, _lang)}', _lang));
    }
    // The server knows these two, for the online room.
    if (a != null && (widget.exercise == Exercise.squat || widget.exercise == Exercise.pushup)) {
      widget.app.link.sendWorkout(_id, widget.exercise.name, _judge.valid, _judge.form);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _lang, safe = MediaQuery.paddingOf(context);
    final wrong = _cue != null && const {Cue.incomplete, Cue.chestUp, Cue.bodyStraight, Cue.elbowStill, Cue.armsAndLegs, Cue.moved}.contains(_cue);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: deep,
        body: Stack(fit: StackFit.expand, children: [
          _denied
              ? NoCamera(text: W.cameraOff[l], button: W.useCamera[l], onTap: () => setState(() => _denied = false))
              : PoseCamera(front: _front, wrong: wrong, onBody: _body, onDenied: () => setState(() => _denied = true)),
          Positioned(
            top: safe.top + 8,
            left: 22,
            right: 18,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  BigCount(_judge.valid, label: widget.exercise.isHold ? W.sec[l] : W.reps[l]),
                  if (_judge.invalid > 0) Pill('${_judge.invalid} ${W.notCounted[l]}', icon: Icons.close_rounded),
                ]),
              ),
              Column(children: [
                Ring(_judge.form, W.form[l], part: _judge.form / 100),
                const SizedBox(height: 12),
                RoundButton(Icons.cameraswitch_rounded,
                    label: W.flip[l], color: const Color(0xCC0B1F1C), on: Colors.white, onTap: () => setState(() => _front = !_front)),
              ]),
            ]),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 18 + safe.bottom),
              decoration: const BoxDecoration(color: paper, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Buddy(mood: _mood, size: 96),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        layoutBuilder: (now, old) => Stack(alignment: Alignment.centerLeft, children: [...old, ?now]),
                        child: Text(
                          _cue == null || _cue == Cue.lost && _judge.valid == 0 ? standText(widget.exercise, l) : cueText(_cue!, l),
                          key: ValueKey(_cue),
                          style: heavy(24, height: 1.2),
                        ),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: MainButton(W.stopRound[l], icon: Icons.stop_rounded, color: soft, onTap: () => Navigator.of(context).pop()),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A count that can be read from across the room. It jumps when it goes up.
class BigCount extends StatelessWidget {
  const BigCount(this.value, {super.key, required this.label, this.size = 150});
  final int value;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        label: '$value $label',
        excludeSemantics: true,
        child: TweenAnimationBuilder(
          key: ValueKey(value),
          tween: Tween(begin: value == 0 || calm(context) ? 1.0 : 1.18, end: 1.0),
          duration: glideTime,
          curve: glideCurve,
          builder: (_, v, child) => Transform.scale(scale: v, alignment: Alignment.centerLeft, child: child),
          child: Text('$value',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: Colors.white,
                fontSize: size,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -size * .05,
                fontFeatures: const [FontFeature.tabularFigures()],
                shadows: const [Shadow(blurRadius: 16, offset: Offset(0, 2), color: Color(0x66000000))],
              )),
        ),
      );
}
