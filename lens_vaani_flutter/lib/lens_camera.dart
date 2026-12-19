import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

/// The live camera, filling its space. Asks for permission when first shown
/// and lets go of the camera whenever the app is in the background.
class LensCamera extends StatefulWidget {
  const LensCamera({super.key, this.front = false, this.onFrame, this.onReady, required this.onDenied});

  final bool front;

  /// Every frame, upright information included. Left out when only photos are
  /// needed, which saves battery.
  final void Function(CameraImage image, CameraController camera)? onFrame;
  final VoidCallback? onReady;

  /// The camera was refused or is missing.
  final VoidCallback onDenied;

  @override
  State<LensCamera> createState() => LensCameraState();
}

class LensCameraState extends State<LensCamera> with WidgetsBindingObserver {
  CameraController? _camera;
  bool _opening = false, _busy = false, _away = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void didUpdateWidget(LensCamera oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.front != widget.front) _close().then((_) => _open());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final c = _camera;
    _camera = null;
    c?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The permission question also makes the app inactive: ignore that.
    if (_opening) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _away = true;
      _close();
    } else if (state == AppLifecycleState.resumed && _away) {
      _away = false;
      _open();
    }
  }

  Future<void> _close() async {
    final c = _camera;
    if (c == null) return;
    _camera = null;
    if (mounted) setState(() {});
    await c.dispose();
  }

  Future<void> _open() async {
    if (_opening || _camera != null) return;
    _opening = true;
    final front = widget.front;
    CameraController? c;
    try {
      final all = await availableCameras();
      final want = front ? CameraLensDirection.front : CameraLensDirection.back;
      final pick = all.where((d) => d.lensDirection == want).firstOrNull ?? all.first;
      c = CameraController(
        pick,
        widget.onFrame == null ? ResolutionPreset.high : ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
      );
      await c.initialize();
      await c.lockCaptureOrientation(DeviceOrientation.portraitUp);
      if (!mounted || front != widget.front) {
        await c.dispose();
        return;
      }
      final ready = c;
      if (widget.onFrame != null) await c.startImageStream((i) => widget.onFrame?.call(i, ready));
      setState(() => _camera = ready);
      widget.onReady?.call();
    } catch (e) {
      debugPrint('Camera: $e');
      await c?.dispose();
      if (mounted) widget.onDenied();
    } finally {
      _opening = false;
      if (mounted && front != widget.front) unawaited(_open());
    }
  }

  /// Takes a photo and cuts out the part around [at], a point in this widget.
  Future<Uint8List?> photoAround(Offset at) async {
    final c = _camera;
    if (c == null || _busy || !c.value.isInitialized) return null;
    _busy = true;
    try {
      final size = context.size!;
      final shot = await c.takePicture();
      final bytes = await shot.readAsBytes();
      unawaited(File(shot.path).delete().then((_) {}, onError: (_) {}));
      return await compute(cutOut, (bytes: bytes, x: at.dx, y: at.dy, w: size.width, h: size.height));
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _camera;
    if (c == null) return const ColoredBox(color: Color(0xFF17433D), child: SizedBox.expand());
    final p = c.value.previewSize!;
    return ClipRect(
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(width: math.min(p.width, p.height), height: math.max(p.width, p.height), child: CameraPreview(c)),
        ),
      ),
    );
  }
}

/// Cuts a square around a tap out of a photo that fills a [w] by [h] screen,
/// and shrinks it. Returns a small JPEG without location or other details.
Uint8List? cutOut(({Uint8List bytes, double x, double y, double w, double h}) a) {
  final decoded = img.decodeJpg(a.bytes);
  if (decoded == null) return null;
  final photo = img.bakeOrientation(decoded);
  // The preview covers the screen, so part of the photo is outside it.
  final scale = math.max(a.w / photo.width, a.h / photo.height);
  final px = (a.x - (a.w - photo.width * scale) / 2) / scale, py = (a.y - (a.h - photo.height * scale) / 2) / scale;
  final side = math.min(a.w * .72 / scale, math.min(photo.width, photo.height).toDouble()).round();
  final left = (px - side / 2).round().clamp(0, photo.width - side);
  final top = (py - side / 2).round().clamp(0, photo.height - side);
  var cut = img.copyCrop(photo, x: left, y: top, width: side, height: side);
  if (side > 480) cut = img.copyResize(cut, width: 480, height: 480, interpolation: img.Interpolation.average);
  cut.exif.clear();
  return img.encodeJpg(cut, quality: 80);
}
