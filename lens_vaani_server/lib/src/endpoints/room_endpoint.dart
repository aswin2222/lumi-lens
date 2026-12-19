import 'dart:typed_data';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'rules.dart';

/// Live rooms: scores from the squat coach and a wall of scanned objects.
/// Anyone signed in who knows a room's code can see that room.
class RoomEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  static const maxReps = 300;
  static const maxPhotoBytes = 250 * 1024;

  /// Rooms start fresh every day.
  static const window = Duration(hours: 24);

  static String _channel(String room) => 'room-$room';

  Future<void> _changed(Session session, String room) =>
      session.messages.postMessage(_channel(room), RoomChanged(room: room));

  /// Sets the name shown on the leaderboard.
  Future<void> setNickname(Session session, String nickname) async {
    final name = clean(nickname, 'name', 20), id = me(session);
    final old = await Player.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(id),
    );
    if (old == null) {
      await Player.db.insertRow(
        session,
        Player(authUserId: id, nickname: name),
      );
    } else {
      await Player.db.updateRow(session, old.copyWith(nickname: name));
    }
  }

  /// Saves a round after every rep. Sending it again updates the same round.
  Future<void> saveWorkout(
    Session session,
    String room,
    UuidValue clientId,
    String exercise,
    int reps,
    int score,
  ) async {
    final code = cleanRoom(room), id = me(session);
    if (!const {'squat', 'pushup'}.contains(exercise) ||
        reps < 0 ||
        reps > maxReps ||
        score < 0 ||
        score > 100) {
      throw BadInput(message: 'That round does not look right.');
    }
    final old = await Workout.db.findFirstRow(
      session,
      where: (t) => t.ownerId.equals(id) & t.clientId.equals(clientId),
    );
    if (old == null) {
      await Workout.db.insertRow(
        session,
        Workout(
          ownerId: id,
          clientId: clientId,
          room: code,
          exercise: exercise,
          reps: reps,
          score: score,
          startedAt: DateTime.now().toUtc(),
        ),
      );
    } else {
      // A late message never takes reps away.
      if (reps < old.reps) return;
      await Workout.db.updateRow(
        session,
        old.copyWith(reps: reps, score: score),
      );
    }
    await _changed(session, old?.room ?? code);
  }

  /// Puts a scanned object and its photo on the room's wall.
  Future<void> shareFind(
    Session session,
    String room,
    UuidValue clientId,
    String label,
    String word,
    String lang,
    ByteData photo,
  ) async {
    final code = cleanRoom(room), id = me(session);
    final bytes = photo.buffer.asUint8List(
      photo.offsetInBytes,
      photo.lengthInBytes,
    );
    final isJpeg =
        bytes.length > 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF;
    if (!isJpeg || bytes.length > maxPhotoBytes) {
      throw BadInput(message: 'That photo cannot be used.');
    }
    final find = Find(
      ownerId: id,
      clientId: clientId,
      room: code,
      label: clean(label, 'object', 60),
      word: clean(word, 'word', 80),
      lang: cleanLang(lang),
      photoPath: 'finds/$id/$clientId.jpg',
      createdAt: DateTime.now().toUtc(),
    );
    final old = await Find.db.findFirstRow(
      session,
      where: (t) => t.ownerId.equals(id) & t.clientId.equals(clientId),
    );
    if (old != null) return;
    await session.storage.storeFile(
      storageId: 'private',
      path: find.photoPath,
      byteData: photo,
    );
    await Find.db.insertRow(session, find);
    await _changed(session, code);
  }

  /// The photo of one wall item. The caller must know the room it is in.
  Future<ByteData?> photo(Session session, String room, int id) async {
    final code = cleanRoom(room);
    final find = await Find.db.findById(session, id);
    if (find == null || find.room != code) return null;
    return session.storage.retrieveFile(
      storageId: 'private',
      path: find.photoPath,
    );
  }

  /// Removes one of your own photos from the wall.
  Future<void> removeFind(Session session, int id) async {
    final find = await Find.db.findById(session, id);
    if (find == null || find.ownerId != me(session)) {
      throw BadInput(message: 'You can only remove your own photos.');
    }
    await Find.db.deleteRow(session, find);
    await session.storage.deleteFile(
      storageId: 'private',
      path: find.photoPath,
    );
    await _changed(session, find.room);
  }

  /// The room now, and again every time anything in it changes.
  Stream<RoomView> watch(Session session, String room) async* {
    final code = cleanRoom(room);
    // Listen first, so nothing that happens during the first load is missed.
    final changes = session.messages.createStream<RoomChanged>(_channel(code));
    yield await _view(session, code);
    await for (final _ in changes) {
      yield await _view(session, code);
    }
  }

  Future<RoomView> _view(Session session, String room) async {
    final since = DateTime.now().toUtc().subtract(window), id = me(session);
    final workouts = await Workout.db.find(
      session,
      where: (t) => t.room.equals(room) & (t.startedAt > since),
      orderBy: (t) => t.startedAt.desc(),
      limit: 1000,
    );
    final finds = await Find.db.find(
      session,
      where: (t) => t.room.equals(room) & (t.createdAt > since),
      orderBy: (t) => t.createdAt.desc(),
      limit: 500,
    );
    final owners = {
      for (final w in workouts) w.ownerId,
      for (final f in finds) f.ownerId,
    };
    final players = owners.isEmpty
        ? <Player>[]
        : await Player.db.find(
            session,
            where: (t) => t.authUserId.inSet(owners),
          );
    final names = {for (final p in players) p.authUserId: p.nickname};
    final rows = [
      for (final o in owners) _row(o, names[o] ?? 'Guest', workouts, finds, id),
    ]..sort((a, b) => b.points.compareTo(a.points));
    return RoomView(
      scores: rows.take(50).toList(),
      wall: [
        for (final f in finds.take(40))
          WallItem(
            id: f.id!,
            nickname: names[f.ownerId] ?? 'Guest',
            label: f.label,
            word: f.word,
            lang: f.lang,
            createdAt: f.createdAt,
            mine: f.ownerId == id,
          ),
      ],
    );
  }

  /// A rep in perfect form is worth 10 points, and so is a shared object.
  static ScoreRow _row(
    UuidValue owner,
    String name,
    List<Workout> workouts,
    List<Find> finds,
    UuidValue me,
  ) {
    final mine = workouts.where((w) => w.ownerId == owner);
    final found = finds.where((f) => f.ownerId == owner).length;
    return ScoreRow(
      nickname: name,
      reps: mine.fold(0, (n, w) => n + w.reps),
      finds: found,
      points: mine.fold(found * 10, (n, w) => n + w.reps * w.score ~/ 10),
      me: owner == me,
    );
  }
}
