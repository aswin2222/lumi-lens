import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../brain.dart';
import '../buddy.dart';
import '../coach.dart';
import '../coach_screen.dart';
import '../figure.dart';
import '../pose_camera.dart';
import '../ui.dart';
import '../words.dart';
import 'arena.dart';
import 'arena_screen.dart';
import 'records.dart';
import 'result_view.dart';

/// Everything from the waiting room to the winner. Which part shows depends
/// only on the room, so all phones move on together.
class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, required this.app, required this.brain, this.camera});
  final AppState app;
  final Brain brain;

  /// Takes the place of the camera in tests.
  final Widget? camera;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  late final Arena _arena = widget.app.arena;
  late final _voice = CoachVoice(widget.brain);
  late Phase _was = _arena.phase;
  Judge? _judge;
  bool _front = true, _denied = false, _leaving = false;
  Cue? _cue;
  int _second = 0;

  Lang get _l => widget.app.lang;

  @override
  void initState() {
    super.initState();
    _arena.addListener(_changed);
  }

  @override
  void dispose() {
    _arena.removeListener(_changed);
    _voice.stop();
    // Not while the tree is being taken down.
    Future.microtask(_arena.leave);
    super.dispose();
  }

  void _changed() {
    if (!mounted || _leaving) return;
    final p = _arena.phase;
    if (p == Phase.off) {
      _leaving = true;
      final why = _arena.trouble;
      if (why != null) say(context, troubleText(why, _l));
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    if (p != _was) {
      _was = p;
      switch (p) {
        case Phase.place:
          _judge = Judge(_arena.exercise);
          _cue = null;
          _second = 0;
          unawaited(_voice.say(standText(_arena.exercise, _l), _l, now: true));
        case Phase.live:
          _judge?.restart();
          HapticFeedback.heavyImpact();
          unawaited(_voice.say(W.go[_l], _l, now: true));
        case Phase.results:
          HapticFeedback.heavyImpact();
        default:
      }
    }
    if (p == Phase.count) {
      final n = (_arena.msToStart / 1000).ceil();
      if (n != _second && n <= 3 && n > 0) {
        _second = n;
        HapticFeedback.mediumImpact();
        unawaited(_voice.say('$n', _l, now: true));
      }
    }
    setState(() {});
  }

  void _body(Skeleton? body, int ms) {
    final j = _judge;
    if (j == null || !mounted) return;
    final cue = j.add(body, ms), a = j.attempt;
    switch (_arena.phase) {
      case Phase.place:
        // Ready once the start position is seen. Not ready only when lost.
        if (j.inPlace) _arena.setSeen(true);
        if (!j.tracking) _arena.setSeen(false);
      case Phase.live:
        if (a != null) {
          _arena.add(a);
          if (!_arena.exercise.isHold) a.ok ? HapticFeedback.mediumImpact() : HapticFeedback.vibrate();
        }
        if (cue != null && cue != Cue.start) {
          setState(() => _cue = cue);
          final n = a != null && a.ok ? '${_arena.me?.valid}. ' : '';
          unawaited(_voice.say('$n${cueText(cue, _l)}', _l));
        } else if (cue == Cue.start) {
          setState(() => _cue = null);
        }
      default:
    }
  }

  Future<void> _askLeave() async {
    if (_arena.phase != Phase.results) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: paper,
          title: Text(W.leaveRoom[_l], style: heavy(24)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(W.leave[_l], style: const TextStyle(fontSize: 18, color: alarm))),
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(W.stay[_l], style: const TextStyle(fontSize: 18, color: ink, fontWeight: FontWeight.w800))),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    _leaving = true;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _newChallenge() async {
    var ex = _arena.exercise, sec = _arena.seconds;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Hue.orange,
      showDragHandle: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ChallengePicker(lang: _l, exercise: ex, seconds: sec, onPick: (e, s) => set(() => (ex, sec) = (e, s))),
              const SizedBox(height: 20),
              MainButton.dark(W.newChallenge[_l], onTap: () => Navigator.pop(c, true)),
            ]),
          ),
        ),
      ),
    );
    if (ok == true) _arena.change(ex, sec);
  }

  @override
  Widget build(BuildContext context) {
    final p = _arena.phase, filming = p == Phase.place || p == Phase.count || p == Phase.live;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _askLeave();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: filming && p != Phase.count ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: filming ? deep : Hue.orange,
          body: Stack(fit: StackFit.expand, children: [
            // One camera from getting in place to the end, so it never restarts.
            if (filming)
              widget.camera ??
                  (_denied
                      ? NoCamera(text: W.cameraOff[_l], button: W.useCamera[_l], onTap: () => setState(() => _denied = false))
                      : PoseCamera(
                          front: _front,
                          wrong: _cue != null && _cue != Cue.good && _cue != Cue.great && _cue != Cue.lost,
                          onBody: _body,
                          onDenied: () => setState(() => _denied = true))),
            AnimatedSwitcher(
              duration: Duration(milliseconds: calm(context) ? 0 : 220),
              child: KeyedSubtree(
                key: ValueKey(p),
                child: switch (p) {
                  Phase.lobby => _Lobby(_arena, _l, _askLeave),
                  Phase.place => _Place(_arena, _l, onFlip: () => setState(() => _front = !_front), onBack: _askLeave),
                  Phase.count => _Count((_arena.msToStart / 1000).ceil().clamp(1, 3)),
                  Phase.live => _Live(_arena, _l, _cue, _judge?.tracking ?? false),
                  Phase.results => _Results(_arena, _l, onDone: _askLeave, onNew: _newChallenge),
                  _ => const SizedBox(),
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Lobby extends StatelessWidget {
  const _Lobby(this.arena, this.l, this.onBack);
  final Arena arena;
  final Lang l;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final me = arena.me;
    return ColoredBox(
      color: Hue.orange,
      child: SafeArea(
        child: Column(children: [
          BackBar(arena.room, onBack: onBack),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: CodeBoxes(arena.hosting ? arena.code : arena.joinedCode)),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const SizedBox(width: 20),
            Figure(arena.exercise, size: 32),
            const SizedBox(width: 10),
            Flexible(child: Text('${exerciseName(arena.exercise, l)}, ${lengthText(arena.seconds, l)}', style: heavy(19))),
          ]),
          if (arena.trouble == ArenaTrouble.noRadio || (!arena.hosting && !arena.linked))
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text(!arena.hosting ? W.connecting[l] : W.noRadio[l],
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ink)),
            ),
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.all(20),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.05,
              children: [for (final p in arena.players) _person(context, p)],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: arena.hosting
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (arena.players.length == 1)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(W.waitFriends[l], textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink)),
                      ),
                    MainButton.dark(W.startChallenge[l], height: 72, size: 22, onTap: arena.canStart ? arena.start : null),
                  ])
                : (me?.ready ?? false)
                    ? SizedBox(
                        height: 72,
                        child: Center(child: Text(W.hostStarts[l], textAlign: TextAlign.center, style: heavy(19))),
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: MainButton.dark(W.imReady[l], icon: Icons.check_rounded, height: 72, size: 22, onTap: () {
                          HapticFeedback.mediumImpact();
                          arena.setReady(true);
                        }),
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _person(BuildContext context, Player p) => TweenAnimationBuilder(
        key: ValueKey(p.pid),
        tween: Tween(begin: calm(context) ? 1.0 : .8, end: 1.0),
        duration: glideTime,
        curve: glideCurve,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(color: p.ready ? Colors.white : const Color(0x59FFFFFF), borderRadius: BorderRadius.circular(28)),
          child: Stack(children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Avatar(p.name, id: p.pid, size: 72),
                    const SizedBox(height: 10),
                    Text(p.host ? '${p.name} (${W.host[l]})' : p.name, style: heavy(19)),
                    const SizedBox(height: 2),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      if (p.ready) const Icon(Icons.check_circle_rounded, size: 20, color: okGreen),
                      if (p.ready) const SizedBox(width: 4),
                      Text((p.ready ? W.ready : W.gettingReady)[l],
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.ready ? okGreen : ink)),
                    ]),
                  ]),
                ),
              ),
            ),
            if (arena.hosting && !p.host)
              Positioned(
                right: 2,
                top: 2,
                child: IconButton(
                    tooltip: '${W.removePlayer[l]} ${p.name}', onPressed: () => arena.remove(p), icon: const Icon(Icons.close_rounded, color: ink)),
              ),
          ]),
        ),
      );
}

class _Place extends StatelessWidget {
  const _Place(this.arena, this.l, {required this.onFlip, required this.onBack});
  final Arena arena;
  final Lang l;
  final VoidCallback onFlip, onBack;

  @override
  Widget build(BuildContext context) {
    final here = arena.players.where((p) => p.online).toList(), all = here.every((p) => p.seen), me = arena.me?.seen ?? false;
    return Column(children: [
      SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            RoundButton(Icons.close_rounded, label: W.leave[l], color: const Color(0xCC0B1F1C), on: Colors.white, onTap: onBack),
            const Spacer(),
            RoundButton(Icons.cameraswitch_rounded, label: W.flip[l], color: const Color(0xCC0B1F1C), on: Colors.white, onTap: onFlip),
          ]),
        ),
      ),
      Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(44, 12, 44, 24), child: Corners(color: me ? Hue.teal : Hue.sun))),
      Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(20, 22, 20, 22 + MediaQuery.paddingOf(context).bottom),
        decoration: const BoxDecoration(color: paper, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(children: [
          Wrap(spacing: 14, runSpacing: 10, alignment: WrapAlignment.center, children: [
            for (final p in here)
              Semantics(
                label: '${p.name}, ${(p.seen ? W.ready : W.gettingReady)[l]}',
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: p.seen ? 1 : .5,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Avatar(p.name, id: p.pid, size: 56),
                    if (p.seen)
                      const Positioned(
                        right: -6,
                        bottom: -4,
                        child: CircleAvatar(radius: 12, backgroundColor: okGreen, child: Icon(Icons.check_rounded, size: 18, color: Colors.white)),
                      ),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Text((all ? (here.length == 1 ? W.seeYou : W.seeAll) : (me ? W.seeYou : W.stepBack))[l],
                textAlign: TextAlign.center, style: heavy(28, height: 1.15)),
          ),
          const SizedBox(height: 6),
          Text(all ? W.together[l] : standText(arena.exercise, l),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, color: muted, fontWeight: FontWeight.w600)),
          if (arena.hosting && !all && here.any((p) => p.seen))
            TextButton(
              onPressed: arena.startNow,
              child: Text(W.startNow[l], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: ink)),
            ),
        ]),
      ),
    ]);
  }
}

class _Count extends StatelessWidget {
  const _Count(this.n);
  final int n;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Hue.sun,
        child: Stack(children: [
          Center(
            child: Semantics(
              liveRegion: true,
              child: TweenAnimationBuilder(
                key: ValueKey(n),
                tween: Tween(begin: calm(context) ? 1.0 : 1.9, end: 1.0),
                duration: glideTime,
                curve: glideCurve,
                builder: (_, v, child) => Transform.scale(scale: v, child: Opacity(opacity: (1.9 - v).clamp(0, .9) / .9, child: child)),
                child: Text('$n', textScaler: TextScaler.noScaling, style: heavy(340, height: .9)),
              ),
            ),
          ),
          const Positioned(left: 0, right: 0, bottom: -24, child: Center(child: Buddy(size: 230, mood: BuddyMood.found))),
        ]),
      );
}

class _Live extends StatelessWidget {
  const _Live(this.arena, this.l, this.cue, this.tracking);
  final Arena arena;
  final Lang l;
  final Cue? cue;
  final bool tracking;

  @override
  Widget build(BuildContext context) {
    final me = arena.me, safe = MediaQuery.paddingOf(context);
    if (me == null) return const SizedBox();
    final left = arena.msLeft, rows = arena.standings;
    // The first three, and this person when further down.
    final mine = rows.indexWhere((r) => r.pid == arena.pid);
    final show = [...rows.take(mine < 3 ? 3 : 2), if (mine >= 3) rows[mine]];
    final best = rows.fold(1, (a, r) => r.valid > a ? r.valid : a);
    final good = cue == Cue.good || cue == Cue.great;
    final lost = !tracking || cue == Cue.lost;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, safe.top + 8, 12, safe.bottom + 12),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
            child: Pill((lost ? W.trackingLost : W.tracking)[l],
                icon: lost ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                color: lost ? alarm : const Color(0xCC0B1F1C)),
          ),
          const SizedBox(width: 8),
          Flexible(child: Pill('${arena.room}, ${exerciseName(arena.exercise, l)}')),
        ]),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              BigCount(me.valid, label: arena.exercise.isHold ? W.sec[l] : W.reps[l]),
              Pill('${me.invalid} ${W.notCounted[l]}', icon: Icons.close_rounded),
            ]),
          ),
          Column(children: [
            Ring((left / 1000).ceil(), W.sec[l], part: left / (arena.seconds * 1000), size: 98, color: left < 10000 ? Hue.coral : Hue.sun),
            const SizedBox(height: 8),
            Ring(me.form, W.form[l], part: me.form / 100, size: 76, color: Hue.teal),
          ]),
        ]),
        const Spacer(),
        if (!arena.hosting && !arena.linked)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: _banner(Icons.sync_rounded, W.reconnecting[l], soft, 17)),
        if (cue != null || !tracking)
          _banner(
            lost ? Icons.visibility_off_rounded : (good ? Icons.check_rounded : Icons.close_rounded),
            cueText(lost ? Cue.lost : cue!, l),
            lost ? alarm : (good ? Hue.lime : Hue.sun),
            22,
          ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(32)),
          child: Column(children: [for (final r in show) _lane(r, r.pid == arena.pid, best)]),
        ),
      ]),
    );
  }

  Widget _banner(IconData i, String t, Color c, double size) => Semantics(
        liveRegion: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(24)),
          child: Row(children: [
            Icon(i, size: 30, color: c == alarm ? Colors.white : ink),
            const SizedBox(width: 10),
            Expanded(child: Text(t, style: heavy(size, color: c == alarm ? Colors.white : ink, height: 1.2))),
          ]),
        ),
      );

  Widget _lane(Result r, bool me, int best) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(width: 22, child: Text('${r.rank}', style: heavy(me ? 22 : 18))),
          const SizedBox(width: 6),
          Avatar(r.name, id: r.pid, size: me ? 42 : 34),
          const SizedBox(width: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (_, c) => Container(
                height: me ? 38 : 32,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(14)),
                child: Stack(alignment: Alignment.centerLeft, children: [
                  AnimatedContainer(
                    duration: glideTime,
                    curve: glideCurve,
                    width: c.maxWidth * (.12 + .88 * r.valid / best),
                    decoration: BoxDecoration(color: Avatar.colorOf(r.name, r.pid), borderRadius: BorderRadius.circular(14)),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(children: [
                      Flexible(child: Text(me ? W.you[l] : r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: heavy(me ? 18 : 16))),
                      if (!r.sure) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.wifi_off_rounded, size: 18, color: ink)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 12),
          ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 28),
              child: Text('${r.valid}', textAlign: TextAlign.right, style: heavy(me ? 26 : 20))),
        ]),
      );
}

class _Results extends StatelessWidget {
  const _Results(this.arena, this.l, {required this.onDone, required this.onNew});
  final Arena arena;
  final Lang l;
  final VoidCallback onDone, onNew;

  @override
  Widget build(BuildContext context) {
    final c = arena.result;
    return ResultView(
      challenge: c,
      lang: l,
      me: arena.pid,
      buttons: [
        if (arena.hosting) ...[
          MainButton.dark(W.playAgain[l], onTap: c == null ? null : arena.again),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(flex: 3, child: MainButton(W.newChallenge[l], size: 17, color: const Color(0x99FFFFFF), onTap: c == null ? null : onNew)),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: MainButton(W.done[l], size: 17, color: const Color(0x99FFFFFF), onTap: onDone)),
          ]),
        ] else ...[
          Text(W.hostStarts[l], textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink)),
          const SizedBox(height: 10),
          MainButton.dark(W.done[l], onTap: onDone),
        ],
      ],
    );
  }
}
