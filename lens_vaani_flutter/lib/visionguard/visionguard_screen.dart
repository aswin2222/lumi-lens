import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../buddy.dart';
import '../ui.dart';
import 'guard_words.dart';
import 'visionguard_controller.dart';
import 'visionguard_models.dart';

/// Walking help for blind people. Huge targets, one message at a time, and
/// everything on screen is also spoken.
class VisionGuardScreen extends StatefulWidget {
  const VisionGuardScreen({super.key, required this.controller});
  final VisionGuardController controller;

  @override
  State<VisionGuardScreen> createState() => _VisionGuardScreenState();
}

class _VisionGuardScreenState extends State<VisionGuardScreen> with WidgetsBindingObserver {
  VisionGuardController get vg => widget.controller;
  String _t(String key) => guardWord(key, vg.settings.lang);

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
    if (state != AppLifecycleState.paused && state != AppLifecycleState.hidden) return;
    // The phone takes the camera away in the background, so end it cleanly.
    if (vg.state == VgState.running || vg.state == VgState.paused || vg.starting) unawaited(vg.stop(silent: true));
  }

  void _settings() => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: paper,
        showDragHandle: true,
        builder: (_) => FractionallySizedBox(heightFactor: .92, child: GuardSettings(vg)),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([vg, vg.settings]),
        builder: (context, _) {
          final on = vg.state == VgState.running || vg.state == VgState.paused || vg.starting;
          return ColoredBox(
            color: night,
            child: SafeArea(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
                  child: Row(children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: FittedBox(
                            fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('VisionGuard', style: heavy(26, color: Colors.white))),
                      ),
                    ),
                    if (on && vg.hardwareCaps.hasFlash && vg.diagnostics.flashlightStatus.startsWith('On')) ...[
                      Semantics(
                        label: '${_t('torch')}: ${_t('on')}',
                        excludeSemantics: true,
                        child: Pill(_t('on'), icon: Icons.flashlight_on_rounded, color: Hue.sun, on: ink),
                      ),
                      const SizedBox(width: 8),
                    ],
                    RoundButton(Icons.tune_rounded, label: _t('settings'), color: ink, on: Colors.white, onTap: _settings),
                  ]),
                ),
                Expanded(child: on ? _walking() : _ready()),
              ]),
            ),
          );
        },
      );

  Widget _ready() {
    final broken = vg.state == VgState.unavailable;
    return LayoutBuilder(
      builder: (context, size) => Column(children: [
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: size.maxWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Buddy(size: 200),
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: broken,
                      child: Text(broken ? vg.statusBanner : _t('walk'),
                          textAlign: TextAlign.center, style: heavy(broken ? 24 : 34, color: Colors.white, height: 1.2)),
                    ),
                    const SizedBox(height: 10),
                    Text(_t('hold'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, height: 1.35, fontWeight: FontWeight.w600, color: mist)),
                  ]),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
          child: SizedBox(
            width: double.infinity,
            child: MainButton(_t('start'),
                icon: Icons.play_arrow_rounded, height: math.min(190, size.maxHeight * .4), size: 42, onTap: () => unawaited(vg.start())),
          ),
        ),
      ]),
    );
  }

  Widget _walking() {
    final paused = vg.state == VgState.paused, alert = vg.current, risk = alert?.riskLevel;
    final danger = risk == VgRiskLevel.immediatePotentialHazard || risk == VgRiskLevel.detectionUnavailable;
    // Never colour alone: the icon and the words change too.
    final (Color box, Color on, IconData icon) = switch (alert) {
      null => (deep, Colors.white, paused ? Icons.pause_circle_rounded : Icons.visibility_rounded),
      _ when danger => (alarm, Colors.white, Icons.front_hand_rounded),
      _ => (Hue.sun, ink, Icons.warning_rounded),
    };
    final cam = vg.camera;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(children: [
        Expanded(
          child: ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(fit: StackFit.expand, children: [
                if (cam != null && cam.value.isInitialized && cam.value.previewSize != null)
                  FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: math.min(cam.value.previewSize!.width, cam.value.previewSize!.height),
                      height: math.max(cam.value.previewSize!.width, cam.value.previewSize!.height),
                      child: Stack(fit: StackFit.expand, children: [
                        CameraPreview(cam),
                        if (vg.settings.showOverlays && !paused)
                          CustomPaint(
                            painter: _VisionGuardOverlayPainter(
                                obstacles: vg.obstacles, flashOn: vg.diagnostics.flashlightStatus.startsWith('On')),
                          ),
                      ]),
                    ),
                  )
                else
                  const ColoredBox(color: deep, child: Center(child: CircularProgressIndicator(color: Colors.white))),
                if (paused) const ColoredBox(color: Color(0x990B1F1C), child: Icon(Icons.pause_rounded, color: Colors.white, size: 96)),
                if (!paused)
                  Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final z in VgZone.values) _lane(z, alert?.zone == z ? box : null),
                  ]),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          button: true,
          label: '${vg.statusBanner} ${_t('repeat')}',
          excludeSemantics: true,
          onTap: () => unawaited(vg.repeat()),
          child: Press(
            onTap: () => unawaited(vg.repeat()),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              constraints: const BoxConstraints(minHeight: 116),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(color: box, borderRadius: BorderRadius.circular(28)),
              child: Row(children: [
                Icon(icon, size: 48, color: on),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(vg.statusBanner, style: heavy(alert == null && vg.statusBanner.length > 40 ? 18 : 23, color: on, height: 1.2)),
                    if (alert == null && !paused && vg.statusBanner == _t('monitoring'))
                      Text(_t('cane'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: on)),
                  ]),
                ),
                const SizedBox(width: 8),
                Icon(Icons.volume_up_rounded, size: 28, color: on),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: MainButton(_t(paused ? 'resume' : 'pause'),
                height: 72,
                icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                onTap: vg.starting ? null : () => unawaited(paused ? vg.start() : vg.pause())),
          ),
          const SizedBox(width: 12),
          Expanded(child: MainButton(_t('stop'), height: 72, icon: Icons.stop_rounded, color: soft, onTap: () => unawaited(vg.stop()))),
        ]),
      ]),
    );
  }

  Widget _lane(VgZone z, Color? c) => Expanded(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          alignment: Alignment.bottomCenter,
          padding: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            border: z == VgZone.left ? null : const Border(left: BorderSide(color: Color(0x55FFFFFF), width: 2)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [(c ?? ink).withValues(alpha: 0), (c ?? ink).withValues(alpha: c == null ? .35 : .65)],
            ),
          ),
          child: Text(_t(z.name),
              style: heavy(c == null ? 16 : 20, color: c == Hue.sun ? ink : Colors.white)),
        ),
      );
}

/// All choices, out of the way of walking.
class GuardSettings extends StatefulWidget {
  const GuardSettings(this.vg, {super.key});
  final VisionGuardController vg;

  @override
  State<GuardSettings> createState() => _GuardSettingsState();
}

class _GuardSettingsState extends State<GuardSettings> {
  String? _bench;
  VisionGuardController get vg => widget.vg;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([vg, vg.settings]),
        builder: (context, _) {
          final s = vg.settings, d = vg.diagnostics;
          String t(String k) => guardWord(k, s.lang);
          final often = s.cooldownMs >= 4000 ? 'less' : (s.cooldownMs <= 1500 ? 'more' : 'normal');
          return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
            Row(children: [
              Expanded(child: Text(t('settings'), style: heavy(28))),
              RoundButton(Icons.close_rounded,
                  label: MaterialLocalizations.of(context).closeButtonTooltip, onTap: () => Navigator.of(context).pop()),
            ]),
            _head(t('language')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final l in VgLang.values)
                Press(
                  selected: l == s.lang,
                  onTap: () => unawaited(s.setLang(l)),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    decoration: BoxDecoration(color: l == s.lang ? ink : soft, borderRadius: BorderRadius.circular(26)),
                    child: Text(l.label, style: heavy(17, color: l == s.lang ? Colors.white : ink)),
                  ),
                ),
            ]),
            _head(t('speed')),
            _slider(s.speechRate, .3, .8, t('speed'), s.setSpeechRate),
            _head(t('volume')),
            _slider(s.speechVolume, .2, 1, t('volume'), s.setSpeechVolume),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t('vibration'), style: heavy(18)),
              activeTrackColor: okGreen,
              value: s.vibrationEnabled,
              onChanged: (v) {
                unawaited(s.setVibrationEnabled(v));
                if (v) unawaited(vg.haptics.trigger(VgVibrationPattern.approaching, enabled: true));
              },
            ),
            _head(t('torch')),
            Segments<VgFlashMode>({VgFlashMode.automatic: t('auto'), VgFlashMode.alwaysOn: t('on'), VgFlashMode.off: t('off')}, s.flashMode,
                (m) => unawaited(vg.setFlashMode(m))),
            _head(t('often')),
            Segments<String>({for (final k in const ['less', 'normal', 'more']) k: t(k)}, often,
                (k) => unawaited(s.setCooldownMs(switch (k) { 'less' => 4500, 'more' => 1500, _ => 2500 }))),
            const SizedBox(height: 16),
            _more(t('help'), [Text(t('safety'), style: const TextStyle(fontSize: 18, height: 1.5, color: ink))]),
            _more(t('developers'), [
              for (final m in VgPerformanceMode.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(m == s.performanceMode ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: ink),
                  title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(m.subtitle),
                  selected: m == s.performanceMode,
                  onTap: () => unawaited(s.setPerformanceMode(m)),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Boxes around what it sees'),
                activeTrackColor: okGreen,
                value: s.showOverlays,
                onChanged: (v) => unawaited(s.setShowOverlays(v)),
              ),
              Wrap(spacing: 8, children: [
                for (final p in const [VgVibrationPattern.awareness, VgVibrationPattern.approaching, VgVibrationPattern.hazard])
                  OutlinedButton(onPressed: () => unawaited(vg.haptics.trigger(p, enabled: true)), child: Text('Buzz: ${p.name}')),
              ]),
              const SizedBox(height: 8),
              Text(
                'Camera: ${d.cameraStatus}\nModels: ${d.activeCvModel} (${d.modelSizeLabel})\nRuns on: ${d.activeBackend}\n'
                'One look: ${d.inferenceLatencyMs} ms, ${d.processedFps.toStringAsFixed(1)} per second\nSeen now: ${d.detectedObjectCount}\n'
                'Ground: ${d.surfaceStatus}\nLast: ${d.selectedObject}, ${d.selectedDirection}, ${d.selectedRiskLevel}\n'
                'Said: ${d.selectedVoiceMessage}\nOffline voice: ${d.offlineVoiceAvailable ? 'installed' : 'not found'}\n'
                'Phone: ${d.orientationLabel}, ${d.ambientBrightnessLabel}\nTorch: ${d.flashlightStatus}\n'
                'Memory: ${d.memoryMb?.toStringAsFixed(0) ?? '-'} MB, heat: ${d.thermalLabel}'
                '${d.recentErrors.isEmpty ? '' : '\nProblems: ${d.recentErrors.join('; ')}'}',
                style: const TextStyle(fontSize: 14, height: 1.5, color: muted),
              ),
              TextButton(
                onPressed: () async {
                  final r = await vg.runOfflineBenchmark();
                  if (mounted) setState(() => _bench = r);
                },
                child: Text(_bench ?? 'Run the speed test'),
              ),
            ]),
          ]);
        },
      );

  Widget _head(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 10), child: Text(t, style: heavy(18)));

  Widget _slider(double v, double min, double max, String label, Future<void> Function(double) set) => SliderTheme(
        data: const SliderThemeData(
            trackHeight: 10, activeTrackColor: Hue.teal, inactiveTrackColor: soft, thumbColor: ink, thumbShape: RoundSliderThumbShape(enabledThumbRadius: 14)),
        child: Slider(value: v.clamp(min, max), min: min, max: max, divisions: 8, semanticFormatterCallback: (x) => '$label ${(x * 100).round()}', onChanged: (x) => unawaited(set(x))),
      );

  Widget _more(String t, List<Widget> children) => Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          minTileHeight: 60,
          childrenPadding: const EdgeInsets.only(bottom: 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          iconColor: ink,
          collapsedIconColor: ink,
          title: Text(t, style: heavy(18)),
          children: children,
        ),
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
