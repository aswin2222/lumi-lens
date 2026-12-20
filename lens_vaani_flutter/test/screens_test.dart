import 'dart:async';

import 'package:flutter/material.dart' hide Radio;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lens_vaani/app_state.dart';
import 'package:lens_vaani/arena/arena.dart';
import 'package:lens_vaani/arena/arena_screen.dart';
import 'package:lens_vaani/arena/history_screen.dart';
import 'package:lens_vaani/arena/radio.dart';
import 'package:lens_vaani/arena/records.dart';
import 'package:lens_vaani/arena/result_view.dart';
import 'package:lens_vaani/arena/room_screen.dart';
import 'package:lens_vaani/brain.dart';
import 'package:lens_vaani/coach.dart';
import 'package:lens_vaani/main.dart';
import 'package:lens_vaani/offline_screen.dart';
import 'package:lens_vaani/romanise.dart';
import 'package:lens_vaani/tab_bar.dart';
import 'package:lens_vaani/ui.dart';
import 'package:lens_vaani/visionguard/visionguard_controller.dart';
import 'package:lens_vaani/visionguard/visionguard_models.dart';
import 'package:lens_vaani/visionguard/visionguard_screen.dart';
import 'package:lens_vaani/word_screen.dart';
import 'package:lens_vaani/words.dart';

/// A radio that only records what was asked of it.
class Quiet implements Radio {
  final air = StreamController<RadioEvent>.broadcast(sync: true);
  @override
  Stream<RadioEvent> get events => air.stream;
  @override
  Future<bool> prepare() async => true;
  @override
  Future<void> host(String card) async {}
  @override
  Future<void> find() async {}
  @override
  Future<void> stopFinding() async {}
  @override
  Future<void> connect(String place) async {}
  @override
  void send(String peer, String text) {}
  @override
  Future<void> drop(String peer) async {}
  @override
  Future<void> stop() async {}
}

Future<void> run(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Challenge challenge(String id, Exercise e, {bool sure = true, List<int> valid = const [24, 22, 17, 17, 3]}) => Challenge(
      id: id, room: 'Priya’s very long room', code: '482915', exercise: e, seconds: 60, at: DateTime(2026, 12, 19, 21, 30), //
      results: [
        for (final (i, v) in valid.indexed)
          Result(pid: 'p$i', name: ['Priya', 'Ravi', 'Sana', 'Kiran', 'Venkateswara Rao'][i], valid: v, invalid: i, form: 94 - i, sure: sure || i != 1)
      ]);

(AppState, Arena, Quiet) make(Lang l) {
  final radio = Quiet(), app = AppState()..lang = l;
  var ms = 0;
  final arena = Arena(radio: radio, records: app.records, newId: () => 'c1', clock: () => ms += 1, autoTick: false)
    ..pid = 'p0'
    ..name = 'Priya';
  app
    ..arena = arena
    ..playerId = 'p0'
    ..nickname = 'Priya';
  return (app, arena, radio);
}

void main() {
  setUp(() {
    for (final c in ['lens_vaani/visionguard', 'lens_vaani/phone', 'flutter_tts', 'plugins.flutter.io/shared_preferences']) {
      TestWidgetsFlutterBinding.ensureInitialized()
          .defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(c), (_) async => null);
    }
  });

  // A small phone with bigger letters, and an ordinary one, in all languages.
  for (final (size, scale) in const [(Size(390, 844), 1.0), (Size(360, 640), 1.0), (Size(360, 740), 1.3)]) {
    for (final l in Lang.values) {
      group('$size x$scale ${l.name}', () {
        Future<void> open(WidgetTester t, Widget w) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          await t.pumpWidget(MaterialApp(home: Material(child: w)));
          await run(t, 600);
          expect(t.takeException(), isNull);
        }

        testWidgets('every tab opens, and the round grows out of its card', (t) async {
          final (app, _, _) = make(l);
          await open(t, Shell(app: app, brain: DemoBrain()));
          for (final i in [W.journal, W.coach, W.arena, W.guard]) {
            await t.tap(find.descendant(of: find.byType(FloatingTabs), matching: find.text(i[l])));
            await run(t, 500);
            expect(t.takeException(), isNull);
          }
        });

        testWidgets('the challenge, from the gym to the winner', (t) async {
          final (app, arena, radio) = make(l);
          await open(t, ArenaScreen(app: app, brain: DemoBrain()));
          await t.tap(find.bySemanticsLabel(W.createRoom[l]).first);
          await run(t, 600);
          expect(find.byType(CreateScreen), findsOneWidget);
          await t.tap(find.text(W.makeRoom[l]));
          await run(t, 600);
          expect(arena.phase, Phase.lobby);
          expect(arena.room, 'Priya');
          for (final (i, n) in ['Ravi', 'Sana', 'Venkateswara Rao'].indexed) {
            radio.air
              ..add(Joined('$i'))
              ..add(Heard('$i', '{"t":"hi","pid":"p${i + 1}","name":"$n"}'));
          }
          await run(t, 400);
          expect(t.takeException(), isNull);
          expect(arena.canStart, isFalse);
          for (var i = 0; i < 3; i++) {
            radio.air.add(Heard('$i', '{"t":"ready","v":true}'));
          }
          await run(t, 200);
        });

        testWidgets('joining shows nearby rooms', (t) async {
          final (app, arena, radio) = make(l);
          await open(t, JoinScreen(app: app, brain: DemoBrain()));
          radio.air.add(const RoomFound('1', '1|482915|squat|60|3|Priya’s room'));
          await run(t, 300);
          expect(find.text('Priya’s room'), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.tap(find.text('Priya’s room'));
          await run(t, 200);
          expect(arena.phase, Phase.joining);
        });

        testWidgets('place, count, live and results fit', (t) async {
          final (app, arena, radio) = make(l);
          await arena.create(room: 'Priya’s very long room', exercise: Exercise.pushup, seconds: 60);
          for (final (i, n) in ['Ravi', 'Sana', 'Venkateswara Rao'].indexed) {
            radio.air
              ..add(Joined('$i'))
              ..add(Heard('$i', '{"t":"hi","pid":"p${i + 1}","name":"$n"}'));
          }
          await open(t, RoomScreen(app: app, brain: DemoBrain(), camera: const ColoredBox(color: Colors.teal)));
          arena.start();
          arena.setSeen(true);
          await run(t, 400);
          expect(t.takeException(), isNull);
          arena.startNow();
          await run(t, 400);
          expect(find.text('3'), findsOneWidget);
          expect(t.takeException(), isNull);
          while (arena.phase == Phase.count) {
            arena.tick();
          }
          arena.add(const Attempt(ok: true, form: 91, cue: Cue.good));
          arena.add(const Attempt(ok: false, form: 40, cue: Cue.incomplete));
          radio.air.add(Heard('1', '{"t":"tries","cid":"c1","list":[[1,true,90],[2,true,95]]}'));
          await run(t, 600);
          expect(t.takeException(), isNull);
          expect(arena.standings.first.name, 'Sana');
          await t.pumpWidget(const SizedBox());
        });

        testWidgets('results, history and leaderboard', (t) async {
          final (app, _, _) = make(l);
          app.records.all.addAll([challenge('a', Exercise.squat, sure: false), challenge('b', Exercise.plank)]);
          await open(t, ResultView(challenge: challenge('a', Exercise.squat, sure: false), lang: l, me: 'p1'));
          await open(t, HistoryScreen(app: app));
          final chip = find.widgetWithText(Press, exerciseName(Exercise.plank, l));
          await t.dragUntilVisible(chip, find.byType(ListView).first, const Offset(-60, 0));
          await t.pump();
          await t.ensureVisible(chip);
          await t.pump();
          await t.tap(chip);
          await run(t, 200);
          expect(find.textContaining('Priya’s very long room'), findsOneWidget);
          await open(t, LeaderboardScreen(app: app));
          expect(find.text('1'), findsWidgets);
        });

        testWidgets('a word and the no-internet page', (t) async {
          final (app, _, _) = make(l);
          final e = Entry(id: 'x', label: 'Water bottle', name: 'నీళ్ల సీసా', about: '', lang: Lang.te, time: DateTime.now());
          app.journal.add(e);
          await open(t, WordScreen(app: app, brain: DemoBrain(), entry: e, color: Colors.teal));
          expect(find.text('neella seesaa · Water bottle'), findsOneWidget);
          await open(t, OfflineScreen(app: app, brain: DemoBrain()));
        });

        testWidgets('VisionGuard: ready, warning and settings', (t) async {
          final vg = VisionGuardController();
          await vg.settings.setLang(VgLang.values[(l.index * 2) % 6]);
          await open(t, VisionGuardScreen(controller: vg));
          vg
            ..state = VgState.running
            ..statusBanner = 'Possible hole ahead. Stop and check with your cane.'
            ..current = const VgHazardAlert(
                dedupeKey: 'x', messageKey: 'x', priority: VgPriority.critical, riskLevel: VgRiskLevel.immediatePotentialHazard,
                vibration: VgVibrationPattern.hazard, reason: '', zone: VgZone.center);
          vg.notifyListeners();
          await run(t, 300);
          expect(t.takeException(), isNull);
          await t.tap(find.byIcon(Icons.tune_rounded));
          await run(t, 500);
          expect(t.takeException(), isNull);
          expect(find.byType(GuardSettings), findsOneWidget);
          await t.pumpWidget(const SizedBox());
        });
      });
    }
  }

  test('words in English letters', () {
    expect(romanise('నీళ్ల సీసా'), 'neella seesaa');
    expect(romanise('తలుపు'), 'talupu');
    expect(romanise('बोतल'), 'botal');
    expect(romanise('மரம்'), 'maram');
    expect(romanise('Cup'), 'Cup');
  });
}
