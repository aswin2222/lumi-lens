import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../ui.dart';
import 'visionguard_controller.dart';
import 'visionguard_models.dart';

/// Accessible VisionGuard screen for blind & visually impaired mobility assistance.
class VisionGuardScreen extends StatefulWidget {
  const VisionGuardScreen({super.key, required this.controller});
  final VisionGuardController controller;

  @override
  State<VisionGuardScreen> createState() => _VisionGuardScreenState();
}

class _VisionGuardScreenState extends State<VisionGuardScreen>
    with WidgetsBindingObserver {
  String? _benchResult;

  VisionGuardController get vg => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(vg.init());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(vg.stop(silent: true));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(vg.pause());
    }
  }

  void _announce(String text) {
    SemanticsService.sendAnnouncement(
      View.of(context),
      text,
      TextDirection.ltr,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vg,
      builder: (context, _) {
        final running = vg.state == VgState.running;
        final paused = vg.state == VgState.paused;
        final s = vg.settings;

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'VisionGuard',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: colors.ink,
                            ),
                          ),
                        ),
                        const Text(
                          'Offline Intelligent Mobility Assistant',
                          style: TextStyle(fontSize: 13.5, color: muted),
                        ),
                      ],
                    ),
                  ),
                  _pill('OFFLINE'),
                ],
              ),
              const SizedBox(height: 12),
              if (vg.camera != null && vg.camera!.value.isInitialized) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CameraPreview(vg.camera!),
                        if (s.showOverlays)
                          CustomPaint(
                            painter: _VisionGuardOverlayPainter(
                              obstacles: vg.obstacles,
                              flashOn: vg.diagnostics.flashlightStatus.startsWith('On'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Semantics(
                liveRegion: true,
                label: 'Current status: ${vg.statusBanner}',
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: soft,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: colors.ink.withValues(alpha: 0.15)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        running
                            ? Icons.visibility_rounded
                            : (paused
                                ? Icons.pause_circle_rounded
                                : Icons.shield_rounded),
                        size: 28,
                        color: colors.ink,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          vg.statusBanner,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Large, TalkBack-friendly primary Start / Pause / Stop buttons
              Semantics(
                button: true,
                label: running
                    ? 'Pause Assistance'
                    : (paused ? 'Resume Assistance' : 'Start Assistance'),
                child: SizedBox(
                  height: 72,
                  child: FilledButton.icon(
                    onPressed: () {
                      if (running) {
                        unawaited(vg.pause());
                        _announce('VisionGuard paused');
                      } else {
                        unawaited(vg.start());
                        _announce('Starting VisionGuard assistance');
                      }
                    },
                    icon: Icon(
                      running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 30,
                    ),
                    label: Text(
                      running
                          ? 'Pause Assistance'
                          : (paused ? 'Resume Assistance' : 'Start Assistance'),
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.ink,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                  ),
                ),
              ),
              if (running || paused) ...[
                const SizedBox(height: 10),
                Semantics(
                  button: true,
                  label: 'Stop Assistance',
                  child: SizedBox(
                    height: 60,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        unawaited(vg.stop());
                        _announce('VisionGuard stopped');
                      },
                      icon: const Icon(Icons.stop_rounded, size: 26),
                      label: const Text(
                        'Stop Assistance',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF991B1B),
                        side: const BorderSide(color: Color(0xFF991B1B), width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              _section('Voice Guidance Settings', [
                DropdownButtonFormField<VgLang>(
                  initialValue: s.lang,
                  decoration: const InputDecoration(
                    labelText: 'Guidance Language',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final l in VgLang.values)
                      DropdownMenuItem(value: l, child: Text(l.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) unawaited(s.setLang(v));
                  },
                ),
                const SizedBox(height: 8),
                Text('Speech Speed: ${s.speechRate.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 13, color: muted)),
                Slider(
                  value: s.speechRate,
                  min: 0.3,
                  max: 0.8,
                  onChanged: (v) => unawaited(s.setSpeechRate(v)),
                ),
                Text('Speech Volume: ${(s.speechVolume * 100).round()}%',
                    style: const TextStyle(fontSize: 13, color: muted)),
                Slider(
                  value: s.speechVolume,
                  min: 0.2,
                  max: 1.0,
                  onChanged: (v) => unawaited(s.setSpeechVolume(v)),
                ),
                Text(
                  'Offline voice: ${vg.diagnostics.offlineVoiceAvailable ? "Installed" : "Not verified offline"}',
                  style: const TextStyle(fontSize: 13, color: muted),
                ),
              ]),
              const SizedBox(height: 12),
              _section('Vibration & Flashlight', [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Vibration Alerts', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(vg.hardwareCaps.hasVibrator
                      ? 'Distinct patterns for obstacle, approaching, and hazard'
                      : 'Vibrator unavailable on this device'),
                  value: s.vibrationEnabled,
                  onChanged: (v) => unawaited(s.setVibrationEnabled(v)),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton(
                      onPressed: () => vg.haptics.trigger(
                        VgVibrationPattern.awareness,
                        enabled: true,
                      ),
                      child: const Text('Test Awareness'),
                    ),
                    OutlinedButton(
                      onPressed: () => vg.haptics.trigger(
                        VgVibrationPattern.approaching,
                        enabled: true,
                      ),
                      child: const Text('Test Approaching'),
                    ),
                    OutlinedButton(
                      onPressed: () => vg.haptics.trigger(
                        VgVibrationPattern.hazard,
                        enabled: true,
                      ),
                      child: const Text('Test Hazard'),
                    ),
                  ],
                ),
                const Divider(),
                DropdownButtonFormField<VgFlashMode>(
                  initialValue: s.flashMode,
                  decoration: const InputDecoration(
                    labelText: 'Automatic Flashlight Mode',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final m in VgFlashMode.values)
                      DropdownMenuItem(value: m, child: Text(m.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) unawaited(vg.setFlashMode(v));
                  },
                ),
              ]),
              const SizedBox(height: 12),
              _section('Performance Settings', [
                for (final mode in VgPerformanceMode.values)
                  RadioListTile<VgPerformanceMode>(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: mode,
                    groupValue: s.performanceMode,
                    title: Text(mode.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(mode.subtitle, style: const TextStyle(fontSize: 12, color: muted)),
                    onChanged: (v) {
                      if (v != null) unawaited(s.setPerformanceMode(v));
                    },
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Visual Detection Overlays'),
                  value: s.showOverlays,
                  onChanged: (v) => unawaited(s.setShowOverlays(v)),
                ),
              ]),
              const SizedBox(height: 12),
              _section('Device Compatibility & Developer Diagnostics', [
                Text(
                  'Camera: ${vg.diagnostics.cameraStatus}\n'
                  'Model: ${vg.diagnostics.activeCvModel}\n'
                  'Backend: ${vg.diagnostics.activeBackend}\n'
                  'Latency: ${vg.diagnostics.inferenceLatencyMs} ms  •  '
                  'FPS: ${vg.diagnostics.processedFps.toStringAsFixed(1)}\n'
                  'Confirmed Objects: ${vg.diagnostics.detectedObjectCount}  •  '
                  'Surface: ${vg.diagnostics.surfaceStatus}\n'
                  'Depth: ${vg.diagnostics.depthStatus} (Conf: ${vg.diagnostics.depthConfidence})\n'
                  'Selected: ${vg.diagnostics.selectedObject} '
                  '(conf ${(vg.diagnostics.selectedConfidence * 100).round()}%, '
                  'id=${vg.diagnostics.selectedTrackingId ?? "-"}, '
                  'frames=${vg.diagnostics.selectedConfirmedFrames})\n'
                  'Direction: ${vg.diagnostics.selectedDirection}  •  '
                  'Prox: ${vg.diagnostics.selectedProximity}  •  '
                  'Risk: ${vg.diagnostics.selectedRiskLevel}\n'
                  'Voice: ${vg.diagnostics.selectedVoiceMessage}\n'
                  'Reason: ${vg.diagnostics.selectedReason}\n'
                  'Suppressed: ${vg.diagnostics.suppressedDetections.isEmpty ? "None" : vg.diagnostics.suppressedDetections.map((s) => "${s.label}:${s.reason}").join(", ")}\n'
                  'Orientation: ${vg.diagnostics.orientationLabel}  •  '
                  'Light: ${vg.diagnostics.ambientBrightnessLabel}\n'
                  'Flash: ${vg.diagnostics.flashlightStatus}  •  '
                  'RAM (PSS): ${vg.diagnostics.memoryMb?.toStringAsFixed(1) ?? "-"} MB  •  '
                  'Thermal: ${vg.diagnostics.thermalLabel}',
                  style: const TextStyle(fontSize: 12.5, height: 1.45, color: muted),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final r = await vg.runOfflineBenchmark();
                    if (mounted) setState(() => _benchResult = r);
                  },
                  icon: const Icon(Icons.speed_rounded),
                  label: const Text('Run Offline Benchmark'),
                ),
                if (_benchResult != null) ...[
                  const SizedBox(height: 6),
                  Text(_benchResult!, style: const TextStyle(fontSize: 12, color: deep)),
                ],
              ]),
              const SizedBox(height: 12),
              _section('Help & Safety Information', [
                const Text(
                  'VisionGuard is a supplementary environmental awareness aid only. '
                  'It does NOT replace a white cane, guide dog, or professional mobility training.\n'
                  '• Surface hazard models (potholes, open drains, steps) are disabled unless a trained model is installed.\n'
                  '• Never rely on VisionGuard to cross roads or judge exact distances.\n'
                  '• Always stop and use your mobility aid when warned or when visibility is limited.',
                  style: TextStyle(fontSize: 13, height: 1.45, color: muted),
                ),
              ]),
            ],
          ),
        );
      },
    );
  }

  Widget _section(String title, List<Widget> children) => Material(
        color: soft,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: colors.ink),
                ),
              ),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        ),
      );

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: colors.ink)),
      );
}

class _VisionGuardOverlayPainter extends CustomPainter {
  const _VisionGuardOverlayPainter({
    required this.obstacles,
    required this.flashOn,
  });

  final List<VgDetectedObstacle> obstacles;
  final bool flashOn;

  @override
  void paint(Canvas canvas, Size size) {
    final zonePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(size.width * 0.34, 0),
      Offset(size.width * 0.34, size.height),
      zonePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.66, 0),
      Offset(size.width * 0.66, size.height),
      zonePaint,
    );

    for (final o in obstacles) {
      final rect = Rect.fromLTRB(
        o.normRect.left * size.width,
        o.normRect.top * size.height,
        o.normRect.right * size.width,
        o.normRect.bottom * size.height,
      );
      final color = o.proximity == VgProximity.immediateHazard
          ? Colors.redAccent
          : (o.proximity == VgProximity.nearby
              ? Colors.amberAccent
              : Colors.lightGreenAccent);
      final boxPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = color;
      canvas.drawRect(rect, boxPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: '${o.label} (${(o.existenceConfidence * 100).round()}%) • ${o.zone.name}',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            backgroundColor: Colors.black.withValues(alpha: 0.65),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);
      tp.paint(canvas, Offset(rect.left, (rect.top - 16).clamp(0.0, size.height - 16)));
    }
  }

  @override
  bool shouldRepaint(_VisionGuardOverlayPainter old) =>
      old.obstacles != obstacles || old.flashOn != flashOn;
}
