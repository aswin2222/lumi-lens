import 'dart:async';
import 'dart:typed_data';

import 'package:lens_vaani_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

ByteData jpeg([int size = 2000]) => ByteData(size)
  ..setUint8(0, 0xFF)
  ..setUint8(1, 0xD8)
  ..setUint8(2, 0xFF);

void main() {
  withServerpod('Rooms', rollbackDatabase: RollbackDatabase.afterEach, (
    sessionBuilder,
    endpoints,
  ) {
    const uuid = Uuid();
    TestSessionBuilder user(String id) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(id, {}),
    );
    final asha = user(uuid.v4()), ravi = user(uuid.v4());

    test('refuses someone who is not signed in', () {
      expect(
        endpoints.room.setNickname(sessionBuilder, 'Asha'),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
    });

    test('a second phone sees each rep live', () async {
      final seen = StreamIterator(endpoints.room.watch(ravi, 'demo1'));
      await seen.moveNext();
      expect(seen.current.scores, isEmpty);
      await endpoints.room.setNickname(asha, 'Asha');
      final round = UuidValue.fromString(uuid.v4());
      await endpoints.room.saveWorkout(asha, 'DEMO1', round, 'squat', 1, 90);
      await seen.moveNext();
      expect(seen.current.scores.single.nickname, 'Asha');
      expect(seen.current.scores.single.reps, 1);
      expect(seen.current.scores.single.me, isFalse);
      await endpoints.room.saveWorkout(asha, 'DEMO1', round, 'squat', 5, 80);
      await seen.moveNext();
      expect(seen.current.scores.single.reps, 5);
      expect(seen.current.scores.single.points, 40);
      await seen.cancel();
    });

    test('refuses impossible rounds and bad room codes', () {
      final round = UuidValue.fromString(uuid.v4());
      expect(
        endpoints.room.saveWorkout(asha, 'DEMO1', round, 'squat', 9999, 90),
        throwsA(isA<BadInput>()),
      );
      expect(
        endpoints.room.saveWorkout(asha, 'x', round, 'squat', 1, 90),
        throwsA(isA<BadInput>()),
      );
    });

    test(
      'photos are stored, shown in their room and removed by owner',
      () async {
        final id = UuidValue.fromString(uuid.v4());
        Future<void> share() => endpoints.room.shareFind(
          asha,
          'DEMO2',
          id,
          'Cup',
          'కప్పు',
          'te',
          jpeg(),
        );
        await share();
        await share();
        final view = await endpoints.room.watch(ravi, 'DEMO2').first;
        expect(view.wall.single.word, 'కప్పు');
        final item = view.wall.single.id;
        final photo = await endpoints.room.photo(ravi, 'DEMO2', item);
        expect(photo!.lengthInBytes, 2000);
        expect(await endpoints.room.photo(ravi, 'OTHER', item), isNull);
        await expectLater(
          endpoints.room.removeFind(ravi, item),
          throwsA(isA<BadInput>()),
        );
        await endpoints.room.removeFind(asha, item);
        expect((await endpoints.room.watch(ravi, 'DEMO2').first).wall, isEmpty);
      },
    );

    test('refuses files that are not small photos', () {
      Future<void> share(ByteData d) => endpoints.room.shareFind(
        asha,
        'DEMO2',
        UuidValue.fromString(uuid.v4()),
        'Cup',
        'Cup',
        'en',
        d,
      );
      expect(share(ByteData(100)), throwsA(isA<BadInput>()));
      expect(share(jpeg(300 * 1024)), throwsA(isA<BadInput>()));
    });

    test('local words count one vote for each person', () async {
      await endpoints.dialect.add(asha, 'Cup', 'te', 'గిన్నె', 'Guntur');
      final id = (await endpoints.dialect.list(ravi, 'cup', 'te')).single.id;
      await endpoints.dialect.vote(ravi, id);
      await endpoints.dialect.vote(ravi, id);
      final word = (await endpoints.dialect.list(ravi, 'cup', 'te')).single;
      expect(word.votes, 2);
      expect(word.voted, isTrue);
    });
  });
}
