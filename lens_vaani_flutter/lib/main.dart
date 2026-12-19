import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ai/gemma_service.dart';
import 'ai/runtime_lifecycle.dart';
import 'ai/translation_service.dart';
import 'app_state.dart';
import 'board_screen.dart';
import 'brain.dart';
import 'coach_screen.dart';
import 'journal_screen.dart';
import 'phone_brain.dart';
import 'scan_screen.dart';
import 'ui.dart';
import 'visionguard/visionguard_controller.dart';
import 'visionguard/visionguard_screen.dart';
import 'words.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final app = AppState();
  await app.load();
  // Initialize FlutterEdgeAi + LiteRtLmEngine centrally before any model check/registration.
  await EdgeAiRuntimeManager.instance.ensureInitialized();
  final translation = OfflineTranslationService();
  final gemma = GemmaService();
  unawaited(gemma.init());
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
        title: 'Lens Vaani',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: colors.lens, surface: paper),
          scaffoldBackgroundColor: paper,
          useMaterial3: true,
        ),
        home: Shell(app: app, brain: brain, gemma: gemma),
      );
}

/// The four parts of the app. Only the open one exists, so the camera is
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
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.app,
        builder: (context, _) {
          final app = widget.app, l = app.lang;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: _tab < 2 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
            child: Scaffold(
              resizeToAvoidBottomInset: _tab == 3,
              body: switch (_tab) {
                0 => ScanScreen(app: app, brain: widget.brain),
                1 => CoachScreen(app: app, brain: widget.brain),
                2 => JournalScreen(app: app, brain: widget.brain, gemma: widget.gemma),
                3 => BoardScreen(app: app),
                _ => VisionGuardScreen(controller: _vg),
              },
              bottomNavigationBar: NavigationBar(
                height: 68,
                backgroundColor: soft,
                indicatorColor: colors.body,
                selectedIndex: _tab,
                onDestinationSelected: (i) {
                  if (i != 0) unawaited(widget.brain.cancelAi());
                  if (i == 1 || i == 4) unawaited(widget.gemma?.unloadModel());
                  if (_tab == 4 && i != 4) unawaited(_vg.stop(silent: true));
                  setState(() => _tab = i);
                },
                destinations: [
                  NavigationDestination(icon: const Icon(Icons.center_focus_strong_rounded), label: W.scan[l]),
                  NavigationDestination(icon: const Icon(Icons.fitness_center_rounded), label: W.coach[l]),
                  NavigationDestination(icon: const Icon(Icons.menu_book_rounded), label: W.journal[l]),
                  NavigationDestination(icon: const Icon(Icons.emoji_events_rounded), label: W.room[l]),
                  const NavigationDestination(icon: Icon(Icons.shield_rounded), label: 'Guard'),
                ],
              ),
            ),
          );
        },
      );
}
