import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ai/gemma_service.dart';
import 'ai/translation_service.dart';
import 'app_state.dart';
import 'arena/arena_screen.dart';
import 'brain.dart';
import 'coach_screen.dart';
import 'journal_screen.dart';
import 'phone_brain.dart';
import 'scan_screen.dart';
import 'tab_bar.dart';
import 'ui.dart';
import 'visionguard/visionguard_controller.dart';
import 'visionguard/visionguard_screen.dart';
import 'words.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final app = AppState();
  await app.load();
  // Lazy-loading policy: do NOT initialize LiteRT-LM or load Gemma at startup.
  // Gemma initializes and loads only when the user explicitly asks a question in Scan Q&A.
  final translation = OfflineTranslationService();
  final gemma = GemmaService();
  unawaited(translation.warmUp(PhoneBrain.toSupportedLang(app.lang)));
  runApp(LensVaaniApp(
    app: app,
    brain: PhoneBrain(gemma: gemma, translation: translation),
    gemma: gemma,
  ));
}

class LensVaaniApp extends StatelessWidget {
  const LensVaaniApp({super.key, required this.app, required this.brain, this.gemma});
  final AppState app;
  final Brain brain;
  final GemmaService? gemma;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Lumi Lens',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: colors.lens, surface: paper),
          scaffoldBackgroundColor: paper,
          splashFactory: InkSparkle.splashFactory,
          useMaterial3: true,
        ),
        home: Shell(app: app, brain: brain, gemma: gemma),
      );
}

/// The five parts of the app. Only the open one exists, so the camera is
/// never shared or left on.
class Shell extends StatefulWidget {
  const Shell({super.key, required this.app, required this.brain, this.gemma});
  final AppState app;
  final Brain brain;
  final GemmaService? gemma;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;
  late final VisionGuardController _vg = VisionGuardController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _vg.dispose();
    widget.gemma?.dispose();
    super.dispose();
  }

  @override
  void didHaveMemoryPressure() {
    // Release Gemma weights under Android memory pressure.
    unawaited(widget.gemma?.unloadModel());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      unawaited(widget.brain.cancelAi());
      unawaited(widget.gemma?.unloadModel());
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.app,
        builder: (context, _) {
          final app = widget.app, l = app.lang, dark = _tab == 0 || _tab == 4;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: dark ? night : paper,
              resizeToAvoidBottomInset: _tab == 1,
              body: switch (_tab) {
                0 => ScanScreen(app: app, brain: widget.brain),
                1 => JournalScreen(app: app, brain: widget.brain, gemma: widget.gemma),
                2 => CoachScreen(app: app, brain: widget.brain),
                3 => ArenaScreen(app: app, brain: widget.brain),
                _ => VisionGuardScreen(controller: _vg),
              },
              // Pages run on under the floating bar.
              extendBody: true,
              // On Scan it lies on the light sheet.
              bottomNavigationBar: FloatingTabs(
                dark: _tab == 4,
                at: _tab,
                onTap: _open,
                labels: [W.scan[l], W.journal[l], W.coach[l], W.arena[l], W.guard[l]],
              ),
            ),
          );
        },
      );

  void _open(int i) {
    if (i == _tab) return;
    if (i != 0) unawaited(widget.brain.cancelAi());
    // The camera parts need the memory more than the language model does.
    if (i >= 2) unawaited(widget.gemma?.unloadModel());
    if (_tab == 4) unawaited(_vg.stop(silent: true));
    HapticFeedback.selectionClick();
    setState(() => _tab = i);
  }
}
