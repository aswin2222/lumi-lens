import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../coach.dart';

/// One person's result in one challenge.
class Result {
  const Result({
    required this.pid,
    required this.name,
    required this.valid,
    required this.invalid,
    required this.form,
    this.rank = 0,
    this.sure = true,
  });
  final String pid, name;
  final int valid, invalid, form, rank;

  /// False when that phone was lost before all of its points arrived.
  final bool sure;

  Map<String, Object> toJson() =>
      {'pid': pid, 'name': name, 'v': valid, 'i': invalid, 'f': form, 'r': rank, 'sure': sure};

  static Result fromJson(Map<String, dynamic> j) => Result(
        pid: j['pid'] as String,
        name: j['name'] as String,
        valid: j['v'] as int,
        invalid: j['i'] as int,
        form: j['f'] as int,
        rank: j['r'] as int? ?? 0,
        sure: j['sure'] as bool? ?? true,
      );

  Result _withRank(int r) =>
      Result(pid: pid, name: name, valid: valid, invalid: invalid, form: form, rank: r, sure: sure);
}

/// Most valid first, then better form, then fewer mistakes. A full tie shares
/// the place.
List<Result> ranked(Iterable<Result> all) {
  int order(Result a, Result b) {
    if (a.valid != b.valid) return b.valid.compareTo(a.valid);
    if (a.form != b.form) return b.form.compareTo(a.form);
    return a.invalid.compareTo(b.invalid);
  }

  final list = all.toList()..sort(order);
  final out = <Result>[];
  for (final (i, r) in list.indexed) {
    out.add(r._withRank(i > 0 && order(list[i - 1], r) == 0 ? out.last.rank : i + 1));
  }
  return out;
}

/// A finished challenge.
class Challenge {
  Challenge({
    required this.id,
    required this.room,
    required this.code,
    required this.exercise,
    required this.seconds,
    required this.at,
    required Iterable<Result> results,
  }) : results = ranked(results);

  final String id, room, code;
  final Exercise exercise;
  final int seconds;
  final DateTime at;
  final List<Result> results;

  /// Nobody wins with zero.
  List<Result> get winners => [for (final r in results) if (r.rank == 1 && r.valid > 0) r];
  bool get sure => results.every((r) => r.sure);

  Map<String, Object> toJson() => {
        'id': id,
        'room': room,
        'code': code,
        'ex': exercise.name,
        'sec': seconds,
        'at': at.toUtc().toIso8601String(),
        'results': [for (final r in results) r.toJson()],
      };

  static Challenge fromJson(Map<String, dynamic> j) => Challenge(
        id: j['id'] as String,
        room: j['room'] as String,
        code: j['code'] as String,
        exercise: Exercise.values.byName(j['ex'] as String),
        seconds: j['sec'] as int,
        at: DateTime.parse(j['at'] as String).toLocal(),
        results: [for (final r in j['results'] as List) Result.fromJson(r as Map<String, dynamic>)],
      );
}

/// Every challenge this phone took part in, one small file each, so a damaged
/// file never loses the others. Works without internet.
class Records extends ChangeNotifier {
  Records([this._dir]);
  Directory? _dir;

  /// Newest first.
  final List<Challenge> all = [];

  static final _safe = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  Future<void> load([Directory? dir]) async {
    _dir = await (dir ?? _dir!).create(recursive: true);
    all.clear();
    await for (final f in _dir!.list()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      try {
        all.add(Challenge.fromJson(jsonDecode(await f.readAsString()) as Map<String, dynamic>));
      } catch (e) {
        debugPrint('A challenge could not be read: $e');
      }
    }
    _sort();
  }

  void _sort() {
    all.sort((a, b) => b.at.compareTo(a.at));
    notifyListeners();
  }

  /// Saves a result. The same challenge again replaces the earlier one.
  Future<void> save(Challenge c) async {
    // The id can come from another phone, and it becomes a file name.
    if (!_safe.hasMatch(c.id)) return;
    all.removeWhere((x) => x.id == c.id);
    all.add(c);
    _sort();
    final dir = _dir;
    if (dir == null) return;
    final temp = File('${dir.path}/${c.id}.tmp');
    await temp.writeAsString(jsonEncode(c.toJson()), flush: true);
    await temp.rename('${dir.path}/${c.id}.json');
  }

  /// Wins per person, best first.
  List<({String pid, String name, int wins, int played})> get board {
    final rows = <String, ({String pid, String name, int wins, int played})>{};
    for (final c in all) {
      for (final r in c.results) {
        final old = rows[r.pid];
        rows[r.pid] = (
          pid: r.pid,
          // all is newest first, so the first name seen is the latest one.
          name: old?.name ?? r.name,
          wins: (old?.wins ?? 0) + (r.rank == 1 && r.valid > 0 ? 1 : 0),
          played: (old?.played ?? 0) + 1,
        );
      }
    }
    return rows.values.toList()
      ..sort((a, b) => a.wins != b.wins ? b.wins.compareTo(a.wins) : b.played.compareTo(a.played));
  }
}
