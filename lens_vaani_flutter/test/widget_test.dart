import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lens_vaani/brain.dart';
import 'package:lens_vaani/buddy.dart';
import 'package:lens_vaani/demo_camera.dart';
import 'package:lens_vaani/app_state.dart';
import 'package:lens_vaani/link.dart';
import 'package:lens_vaani/phone_brain.dart';
import 'package:lens_vaani/scan_screen.dart';

BuddyMood mood(WidgetTester t) => t.widget<Buddy>(find.byType(Buddy)).mood;

Future<void> run(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// The scan screen on the practice shelf, without a real camera.
Widget screen([Brain? brain]) =>
    MaterialApp(home: Material(child: ScanScreen(app: AppState(), brain: brain ?? DemoBrain())));

class _Broken extends DemoBrain {
  @override
  Future<Found> identify(Shot shot, Lang lang) async => throw Exception('no internet');
}

void main() {
  for (final size in const [Size(390, 844), Size(320, 568)]) {
    testWidgets('scan, ask and close at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(screen());
      await run(t, 200);
      expect(mood(t), BuddyMood.idle);

      await t.tapAt(DemoCamera.boxOf(1, size).center);
      await run(t, 300);
      expect(mood(t), BuddyMood.scanning);
      await run(t, 1400);
      expect(mood(t), BuddyMood.found);
      expect(find.text('Potted plant'), findsOneWidget);

      final hold = await t.startGesture(t.getCenter(find.byIcon(Icons.mic_rounded)));
      await run(t, 400);
      expect(mood(t), BuddyMood.listening);
      await hold.up();
      await run(t, 700);
      expect(mood(t), BuddyMood.thinking);
      await run(t, 1500);
      expect(mood(t), BuddyMood.talking);
      await run(t, 6000);
      expect(mood(t), BuddyMood.idle);

      await t.fling(find.text('Potted plant'), const Offset(0, 250), 1500);
      await run(t, 1500);
      expect(find.text('Tap something to find out what it is'), findsOneWidget);
      await run(t, 3000);
    });
  }

  testWidgets('a failed scan says so', (t) async {
    await t.pumpWidget(screen(_Broken()));
    await t.tapAt(DemoCamera.boxOf(0, const Size(800, 600)).center);
    await run(t, 600);
    expect(find.textContaining('didn’t work'), findsOneWidget);
    expect(mood(t), BuddyMood.idle);
  });

  test('labels for the same object support each other', () {
    expect(bestGuess({'coffee mug': .15, 'cup': .14, 'ashcan': .2}).known?.en.$1, 'Coffee mug');
    expect(bestGuess({'zebra': .8, 'cup': .05}).label, 'zebra');
    final unsure = bestGuess({'zebra': .1, 'cup': .05});
    expect((unsure.known, unsure.label), (null, null));
  });

  test('saying the name counts, asking a question does not', () {
    expect(soundsLike('Coffee mug.', 'Coffee mug'), isTrue);
    expect(soundsLike('కాఫీ కప్', 'కాఫీ కప్పు'), isTrue);
    expect(soundsLike('why does it have a handle', 'Coffee mug'), isFalse);
  });

  test('streaks', () {
    final now = DateTime(2026, 12, 19, 9);
    expect(streak([], now), 0);
    expect(streak([DateTime(2026, 12, 19), DateTime(2026, 12, 18, 23), DateTime(2026, 12, 16)], now), 2);
    expect(streak([DateTime(2026, 12, 18)], now), 1);
  });

  test('server addresses', () {
    expect(tidyServer('x.api.serverpod.space'), 'https://x.api.serverpod.space/');
    expect(tidyServer('http://192.168.1.5:8080'), 'http://192.168.1.5:8080/');
    expect(tidyServer('http://example.com'), isNull);
    expect(tidyServer(''), isNull);
  });
}
