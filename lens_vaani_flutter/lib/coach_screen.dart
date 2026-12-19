import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import 'app_state.dart';
import 'brain.dart';
import 'buddy.dart';
import 'coach.dart';
import 'lens_camera.dart';
import 'link.dart';
import 'ui.dart';
import 'words.dart';

/// Counts squats or push-ups, scores each one and says what to fix.
class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key, required this.app, required this.brain});
  final AppState app;
  final Brain brain;

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _poses = PoseDetector(options: PoseDetectorOptions());
  Exercise _exercise = Exercise.squat;
  RepCounter? _round;
  String _roundId = '';
  bool _front = true, _busy = false, _speaking = false;
  Cue? _cue;
  BuddyMood _mood = BuddyMood.idle;
  Pose? _pose;
  Size _picture = const Size(480, 720);

  Lang get _lang => widget.app.lang;

  @override
  void dispose() {
    unawaited(_poses.close());
    unawaited(widget.brain.stop());
    super.dispose();
  }

  void _start() => setState(() {
        _round = RepCounter(_exercise);
        _roundId = Link.newId();
        _cue = null;
        _mood = BuddyMood.scanning;
        _say(W.sideways[_lang]);
      });

  void _stop() {
    final reps = _round?.reps ?? 0;
    unawaited(widget.brain.stop());
    setState(() {
      _pose = null;
      _round = null;
      _mood = reps > 0 ? BuddyMood.found : BuddyMood.idle;
      _last = reps;
    });
  }

  int _last = 0;

  /// Speaks unless something is being said already: late advice is bad advice.
  Future<void> _say(String text) async {
    if (_speaking) return;
    _speaking = true;
    try {
      await widget.brain.speak(text, _lang).timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('Voice: $e');
    } finally {
      _speaking = false;
    }
  }

  Future<void> _frame(CameraImage image, CameraController camera) async {
    if (_busy || !mounted || _round == null) return;
    _busy = true;
    try {
      final input = _toInput(image, camera);
      if (input == null) return;
      final found = await _poses.processImage(input);
      final round = _round;
      if (!mounted || round == null) return;
      final pose = found.firstOrNull;
      final cue = round.add(pose == null ? null : bodyOf(pose));
      setState(() {
        _pose = pose;
        _picture = Size(math.min(image.width, image.height).toDouble(), math.max(image.width, image.height).toDouble());
        if (cue != null) _cue = cue;
      });
      if (cue != null) _react(cue, round);
    } catch (e) {
      debugPrint('Pose: $e');
    } finally {
      _busy = false;
    }
  }

  void _react(Cue cue, RepCounter round) {
    final isRep = cue != Cue.getInView && cue != Cue.start;
    if (isRep) {
      HapticFeedback.mediumImpact();
      widget.app.link.sendWorkout(_roundId, _exercise.name, round.reps, round.score);
    }
    setState(() => _mood = switch (cue) {
          Cue.great || Cue.good => BuddyMood.found,
          Cue.getInView => BuddyMood.scanning,
          _ => BuddyMood.talking,
        });
    // The number first, then advice only when there is something to fix.
    final advice = cue == Cue.good ? '' : cueText(cue, _lang);
    unawaited(_say(isRep ? '${round.reps}. $advice' : advice));
  }

  InputImage? _toInput(CameraImage image, CameraController camera) {
    final rotation = InputImageRotationValue.fromRawValue(camera.description.sensorOrientation);
    final format = Platform.isAndroid ? InputImageFormat.nv21 : InputImageFormat.bgra8888;
    if (rotation == null || image.planes.length != 1) return null;
    return InputImage.fromBytes(
      bytes: image.planes.first.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context), l = _lang, round = _round;
    if (!widget.app.cameraOn) {
      return ColoredBox(
        color: deep,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 16, 24),
            child: Column(children: [
              TopBar(W.coach[l], l, widget.app.setLang, light: true),
              const Spacer(),
              const Buddy(size: 200),
              const SizedBox(height: 24),
              BigButton(W.useCamera[l], icon: Icons.photo_camera_rounded, onTap: () => widget.app.setCamera(true)),
              const Spacer(),
            ]),
          ),
        ),
      );
    }
    return Stack(children: [
      Positioned.fill(
        child: LensCamera(
          front: _front,
          onFrame: _frame,
          onDenied: () {
            widget.app.setCamera(false);
            say(context, W.cameraOff[l]);
          },
        ),
      ),
      if (_pose != null) Positioned.fill(child: CustomPaint(painter: _Skeleton(_pose!, _picture, _front, _cue))),
      const Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: 200,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xB3000000), Color(0x00000000)]),
            ),
          ),
        ),
      ),
      Positioned(top: safe.top + 12, left: 20, right: 16, child: TopBar(W.coach[l], l, widget.app.setLang, light: true)),
      if (round != null) ...[
        Positioned(
          top: safe.top + 68,
          left: 20,
          child: Semantics(
            liveRegion: true,
            label: '${round.reps} ${W.reps[l]}',
            excludeSemantics: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${round.reps}',
                  style: const TextStyle(color: Colors.white, fontSize: 104, height: 1, fontWeight: FontWeight.w800, shadows: [Shadow(blurRadius: 16)])),
              Text('${W.form[l]} ${round.lastScore}',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, shadows: [Shadow(blurRadius: 8)])),
            ]),
          ),
        ),
        // How deep this rep is right now.
        Positioned(
          top: safe.top + 84,
          right: 20,
          width: 16,
          height: 180,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: RotatedBox(
              quarterTurns: 1,
              child: LinearProgressIndicator(value: round.depth, color: colors.spark, backgroundColor: const Color(0x66000000)),
            ),
          ),
        ),
      ],
      Positioned(
        left: 16,
        right: 16,
        bottom: 16,
        child: DecoratedBox(
          decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(32)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Buddy(mood: _mood, size: 92),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    round == null
                        ? (_last > 0 ? '$_last ${W.reps[l]}' : W.sideways[l])
                        : (_cue == null ? W.sideways[l] : cueText(_cue!, l)),
                    style: TextStyle(fontSize: 20, height: 1.3, fontWeight: FontWeight.w700, color: colors.ink),
                  ),
                ),
                if (round == null)
                  IconButton(
                    tooltip: 'Front or back camera',
                    iconSize: 28,
                    onPressed: () => setState(() => _front = !_front),
                    icon: const Icon(Icons.cameraswitch_rounded),
                  ),
              ]),
              const SizedBox(height: 12),
              if (round == null) ...[
                SegmentedButton<Exercise>(
                  segments: [
                    ButtonSegment(value: Exercise.squat, label: Text(W.squats[l])),
                    ButtonSegment(value: Exercise.pushup, label: Text(W.pushups[l])),
                  ],
                  selected: {_exercise},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _exercise = s.first),
                ),
                const SizedBox(height: 12),
              ],
              SizedBox(
                width: double.infinity,
                child: round == null
                    ? BigButton(W.startRound[l], icon: Icons.play_arrow_rounded, onTap: _start)
                    : BigButton(W.stopRound[l], icon: Icons.stop_rounded, quiet: true, onTap: _stop),
              ),
            ]),
          ),
        ),
      ),
    ]);
  }
}

/// The side of the body the camera sees best.
Body? bodyOf(Pose pose) {
  Joint? at(PoseLandmarkType t) {
    final p = pose.landmarks[t];
    return p == null ? null : Joint(p.x, p.y, p.likelihood);
  }

  Body? side(List<PoseLandmarkType> t) {
    final j = t.map(at).toList();
    if (j.take(4).any((x) => x == null)) return null;
    return Body(shoulder: j[0]!, hip: j[1]!, knee: j[2]!, ankle: j[3]!, elbow: j[4], wrist: j[5]);
  }

  double sure(Body? b) => b == null ? -1 : b.shoulder.sure + b.hip.sure + b.knee.sure + b.ankle.sure;
  final left = side(const [
    PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee,
    PoseLandmarkType.leftAnkle, PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist, //
  ]);
  final right = side(const [
    PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee,
    PoseLandmarkType.rightAnkle, PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist, //
  ]);
  return sure(left) >= sure(right) ? left : right;
}

class _Skeleton extends CustomPainter {
  _Skeleton(this.pose, this.picture, this.mirror, this.cue);
  final Pose pose;
  final Size picture;
  final bool mirror;
  final Cue? cue;

  static const _bones = [
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder),
    (PoseLandmarkType.leftHip, PoseLandmarkType.rightHip),
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip),
    (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip),
    (PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee),
    (PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle),
    (PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee),
    (PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle),
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow),
    (PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist),
    (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow),
    (PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.max(size.width / picture.width, size.height / picture.height);
    final dx = (size.width - picture.width * scale) / 2, dy = (size.height - picture.height * scale) / 2;
    Offset? at(PoseLandmarkType t) {
      final p = pose.landmarks[t];
      if (p == null || p.likelihood < .5) return null;
      final x = p.x * scale + dx;
      return Offset(mirror ? size.width - x : x, p.y * scale + dy);
    }

    final fix = cue == Cue.lower || cue == Cue.chestUp || cue == Cue.hipsUp;
    final line = Paint()
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = fix ? colors.body : colors.lens;
    final dot = Paint()..color = Colors.white;
    for (final (a, b) in _bones) {
      final p = at(a), q = at(b);
      if (p == null || q == null) continue;
      canvas
        ..drawLine(p, q, line)
        ..drawCircle(p, 6, dot)
        ..drawCircle(q, 6, dot);
    }
  }

  @override
  bool shouldRepaint(_Skeleton old) => old.pose != pose || old.cue != cue;
}
