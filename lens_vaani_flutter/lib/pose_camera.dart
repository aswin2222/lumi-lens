import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import 'brain.dart';
import 'coach.dart';
import 'lens_camera.dart';
import 'ui.dart';

/// The live camera with the body drawn on top. Pictures stay on the phone.
class PoseCamera extends StatefulWidget {
  const PoseCamera({super.key, required this.onBody, required this.onDenied, this.front = true, this.wrong = false});

  /// The joints in every picture, or null when nobody is seen.
  final void Function(Skeleton? body, int ms) onBody;
  final VoidCallback onDenied;
  final bool front;

  /// Draws the body in orange instead of teal.
  final bool wrong;

  @override
  State<PoseCamera> createState() => _PoseCameraState();
}

class _PoseCameraState extends State<PoseCamera> {
  final _poses = PoseDetector(options: PoseDetectorOptions());
  final _clock = Stopwatch()..start();
  final _pose = ValueNotifier<Skeleton?>(null);
  bool _busy = false;
  Size _picture = const Size(480, 720);

  @override
  void dispose() {
    unawaited(_poses.close());
    _pose.dispose();
    super.dispose();
  }

  Future<void> _frame(CameraImage image, CameraController camera) async {
    if (_busy || !mounted) return;
    _busy = true;
    final at = _clock.elapsedMilliseconds;
    try {
      final input = _toInput(image, camera);
      if (input == null) return;
      final found = await _poses.processImage(input);
      if (!mounted) return;
      _picture = Size(math.min(image.width, image.height).toDouble(), math.max(image.width, image.height).toDouble());
      final body = found.isEmpty ? null : skeletonOf(found.first);
      _pose.value = body;
      widget.onBody(body, at);
    } catch (e) {
      debugPrint('Pose: $e');
    } finally {
      _busy = false;
    }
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
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        LensCamera(front: widget.front, onFrame: _frame, onDenied: widget.onDenied),
        ValueListenableBuilder(
          valueListenable: _pose,
          builder: (_, body, _) =>
              body == null ? const SizedBox() : CustomPaint(painter: _BodyPainter(body, _picture, widget.front, widget.wrong)),
        ),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.center, colors: [Color(0xA6000000), Color(0x00000000)]),
            ),
          ),
        ),
      ]);
}

const _points = {
  J.nose: PoseLandmarkType.nose,
  J.lShoulder: PoseLandmarkType.leftShoulder,
  J.rShoulder: PoseLandmarkType.rightShoulder,
  J.lElbow: PoseLandmarkType.leftElbow,
  J.rElbow: PoseLandmarkType.rightElbow,
  J.lWrist: PoseLandmarkType.leftWrist,
  J.rWrist: PoseLandmarkType.rightWrist,
  J.lHip: PoseLandmarkType.leftHip,
  J.rHip: PoseLandmarkType.rightHip,
  J.lKnee: PoseLandmarkType.leftKnee,
  J.rKnee: PoseLandmarkType.rightKnee,
  J.lAnkle: PoseLandmarkType.leftAnkle,
  J.rAnkle: PoseLandmarkType.rightAnkle,
};

Skeleton skeletonOf(Pose pose) => {
      for (final e in _points.entries)
        if (pose.landmarks[e.value] case final p?) e.key: Joint(p.x, p.y, p.likelihood),
    };

class _BodyPainter extends CustomPainter {
  _BodyPainter(this.body, this.picture, this.mirror, this.wrong);
  final Skeleton body;
  final Size picture;
  final bool mirror, wrong;

  static const _bones = [
    (J.lShoulder, J.rShoulder), (J.lHip, J.rHip), (J.lShoulder, J.lHip), (J.rShoulder, J.rHip), //
    (J.lHip, J.lKnee), (J.lKnee, J.lAnkle), (J.rHip, J.rKnee), (J.rKnee, J.rAnkle), //
    (J.lShoulder, J.lElbow), (J.lElbow, J.lWrist), (J.rShoulder, J.rElbow), (J.rElbow, J.rWrist),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.max(size.width / picture.width, size.height / picture.height);
    final dx = (size.width - picture.width * scale) / 2, dy = (size.height - picture.height * scale) / 2;
    Offset? at(J j) {
      final p = body[j];
      if (p == null || p.sure < .5) return null;
      final x = p.x * scale + dx;
      return Offset(mirror ? size.width - x : x, p.y * scale + dy);
    }

    final line = Paint()
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = wrong ? Hue.orange : Hue.teal;
    final dot = Paint()..color = Colors.white;
    for (final (a, b) in _bones) {
      final p = at(a), q = at(b);
      if (p == null || q == null) continue;
      canvas
        ..drawLine(p, q, line)
        ..drawCircle(p, 7, dot)
        ..drawCircle(q, 7, dot);
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) => old.body != body || old.wrong != wrong;
}

/// The coach's voice. Late advice is bad advice, so it never queues.
class CoachVoice {
  CoachVoice(this.brain);
  final Brain brain;
  bool _speaking = false;

  Future<void> say(String text, Lang lang, {bool now = false}) async {
    if (_speaking && !now) return;
    _speaking = true;
    try {
      if (now) await brain.stop();
      await brain.speak(text, lang).timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('Voice: $e');
    } finally {
      _speaking = false;
    }
  }

  void stop() => unawaited(brain.stop().catchError((Object _) {}));
}

/// Shown when the camera was refused, instead of an endless black picture.
class NoCamera extends StatelessWidget {
  const NoCamera({super.key, required this.text, required this.button, required this.onTap});
  final String text, button;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: deep,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 19, height: 1.4, fontWeight: FontWeight.w600)),
              const SizedBox(height: 20),
              MainButton(button, icon: Icons.photo_camera_rounded, onTap: onTap),
            ]),
          ),
        ),
      );
}
