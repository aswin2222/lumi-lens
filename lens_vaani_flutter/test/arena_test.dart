import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lens_vaani/arena/arena.dart';
import 'package:lens_vaani/arena/radio.dart';
import 'package:lens_vaani/arena/records.dart';
import 'package:lens_vaani/coach.dart';

/// The air between pretend phones.
class Air {
  final phones = <FakeRadio>[];
  FakeRadio phone() => phones.add2(FakeRadio(this));
}

extension on List<FakeRadio> {
  FakeRadio add2(FakeRadio r) {
    add(r);
    return r;
  }
}

class FakeRadio implements Radio {
  FakeRadio(this.air);
  final Air air;
  final _events = StreamController<RadioEvent>.broadcast();
  String? card;
  bool finding = false, cut = false;
  final peers = <String, FakeRadio>{};
  String get id => '${air.phones.indexOf(this)}';

  /// Messages that still arrive before the rest is lost.
  bool deaf = false;

  @override
  Stream<RadioEvent> get events => _events.stream;
  @override
  Future<bool> prepare() async => true;
  @override
  Future<void> host(String c) async {
    card = c;
    for (final p in air.phones) {
      if (p.finding && !p.cut) p._events.add(RoomFound(id, c));
    }
  }

  @override
  Future<void> find() async {
    finding = true;
    if (cut) return;
    for (final p in air.phones) {
      if (p.card != null && !p.cut) _events.add(RoomFound(p.id, p.card!));
    }
  }

  @override
  Future<void> stopFinding() async => finding = false;
  @override
  Future<void> connect(String place) async {
    final o = air.phones[int.parse(place)];
    if (cut || o.cut || o.card == null) throw StateError('far away');
    peers[o.id] = o;
    o.peers[id] = this;
    o._events.add(Joined(id));
    _events.add(Joined(o.id));
  }

  @override
  void send(String peer, String text) {
    final o = peers[peer];
    if (o == null || deaf) return;
    scheduleMicrotask(() => o._events.add(Heard(id, text)));
  }

  @override
  Future<void> drop(String peer) async {
    final o = peers.remove(peer);
    o?.peers.remove(id);
    o?._events.add(Left(id));
  }

  void lose() {
    cut = true;
    for (final o in peers.values.toList()) {
      o.peers.remove(id);
      o._events.add(Left(id));
      peers.remove(o.id);
      _events.add(Left(o.id));
    }
  }

  void back() {
    cut = false;
    if (finding) unawaited(find());
  }

  @override
  Future<void> stop() async {
    card = null;
    finding = false;
    for (final p in peers.keys.toList()) {
      await drop(p);
    }
  }
}

class World {
  final air = Air();
  int ms = 0;
  final all = <Arena>[];
  final radios = <FakeRadio>[];

  Arena add(String name, {int ahead = 0}) {
    final r = air.phone();
    radios.add(r);
    final n = all.length;
    var ids = 0;
    final a = Arena(
      radio: r,
      records: Records(),
      newId: () => 'c$n-${++ids}',
      // No two phones have the same clock.
      clock: () => ms + ahead,
      autoTick: false,
    )
      ..pid = 'p$n'
      ..name = name;
    all.add(a);
    return a;
  }

  Future<void> run(int forMs) async {
    for (var t = 0; t < forMs; t += 50) {
      ms += 50;
      for (final a in all) {
        a.tick();
      }
      await Future<void>.delayed(Duration.zero);
    }
  }
}

const ok = Attempt(ok: true, form: 90, cue: Cue.good), bad = Attempt(ok: false, form: 40, cue: Cue.incomplete);

/// A room of three, with a started 30 second challenge.
Future<(World, Arena, Arena, Arena)> started() async {
  final w = World();
  final h = w.add('Priya'), a = w.add('Arjun', ahead: 987654), b = w.add('Meera', ahead: -4000);
  await h.create(room: 'Gym', exercise: Exercise.squat, seconds: 30);
  for (final g in [a, b]) {
    await g.find();
    await w.run(100);
    expect(g.nearby.values.single.room, 'Gym');
    g.join(h.code);
  }
  await w.run(500);
  expect(h.canStart, isFalse);
  a.setReady(true);
  b.setReady(true);
  await w.run(300);
  expect(h.canStart, isTrue);
  h.start();
  await w.run(300);
  expect([h.phase, a.phase, b.phase], everyElement(Phase.place));
  for (final x in w.all) {
    x.setSeen(true);
  }
  await w.run(1600);
  expect([h.phase, a.phase, b.phase], everyElement(Phase.count));
  return (w, h, a, b);
}

void main() {
  test('three phones: find, join, start together, rank, and everyone saves the result', () async {
    final (w, h, a, b) = await started();
    expect((a.msToStart - h.msToStart).abs(), lessThan(120));
    expect((b.msToStart - h.msToStart).abs(), lessThan(120));
    h.add(ok); // during the countdown: must not count
    await w.run(3700);
    expect([h.phase, a.phase, b.phase], everyElement(Phase.live));
    for (var i = 0; i < 3; i++) {
      h.add(ok);
      a.add(ok);
    }
    a.add(ok);
    h.add(bad);
    b.add(ok);
    await w.run(1000);
    for (final x in w.all) {
      expect(x.standings.map((r) => r.name), ['Arjun', 'Priya', 'Meera']);
    }
    await w.run(31000);
    for (final x in w.all) {
      expect(x.phase, Phase.results);
      expect(x.result!.winners.single.name, 'Arjun');
      expect(x.result!.results.map((r) => (r.name, r.valid, r.invalid, r.rank)),
          [('Arjun', 4, 0, 1), ('Priya', 3, 1, 2), ('Meera', 1, 0, 3)]);
      expect(x.result!.sure, isTrue);
      expect(x.records.all, hasLength(1));
      expect(x.records.all.single.id, h.challengeId);
    }
    // Late points are refused.
    a.add(ok);
    expect(a.me!.valid, 4);
    h.again();
    await w.run(300);
    expect([h.phase, a.phase, b.phase], everyElement(Phase.lobby));
    expect(a.me!.valid, 0);
    expect(a.me!.ready, isFalse);
  });

  test('a lost phone counts on, comes back, and nothing is counted twice', () async {
    final (w, h, a, _) = await started();
    await w.run(3700);
    a.add(ok);
    await w.run(200);
    // The message arrives but the answer does not: it will be sent again.
    w.radios[0].deaf = true;
    a.add(ok);
    await w.run(1500);
    w.radios[0].deaf = false;
    w.radios[1].lose();
    await w.run(500);
    expect(h.players.firstWhere((p) => p.name == 'Arjun').online, isFalse);
    expect(a.linked, isFalse);
    a.add(ok);
    a.add(bad);
    await w.run(3000);
    w.radios[1].back();
    await w.run(3000);
    expect(a.linked, isTrue);
    final seen = h.players.firstWhere((p) => p.name == 'Arjun');
    expect((seen.valid, seen.invalid, seen.online), (3, 1, true));
    await w.run(30000);
    expect(h.result!.results.first.valid, 3);
    expect(h.result!.sure, isTrue);
  });

  test('a phone that never returns is marked as not confirmed, then corrected when it does', () async {
    final (w, h, a, b) = await started();
    await w.run(3700);
    a.add(ok);
    await w.run(300);
    w.radios[1].lose();
    a.add(ok);
    await w.run(40000);
    final r = h.result!.results.first;
    expect((r.name, r.valid, r.sure), ('Arjun', 1, false));
    expect(h.result!.sure, isFalse);
    // That phone kept its own result.
    expect(a.records.all.single.results.firstWhere((x) => x.name == 'Arjun').valid, 2);
    expect(a.result!.sure, isFalse);
    w.radios[1].back();
    await w.run(3000);
    for (final x in [h, a, b]) {
      expect(x.result!.sure, isTrue);
      expect(x.result!.results.first.valid, 2);
      expect(x.records.all, hasLength(1));
    }
  });

  test('the host goes away: everyone still keeps a result', () async {
    final (w, _, a, b) = await started();
    await w.run(3700);
    a.add(ok);
    b.add(ok);
    b.add(ok);
    await w.run(400);
    w.radios[0].lose();
    await w.run(40000);
    expect(a.records.all.single.sure, isFalse);
    expect(b.records.all.single.winners.single.name, 'Meera');
  });

  test('a wrong code, a running room and a removed person get a clear answer', () async {
    final (w, h, a, _) = await started();
    final late = w.add('Late');
    await late.find();
    await w.run(100);
    late.join(h.code);
    await w.run(500);
    expect((late.phase, late.trouble), (Phase.off, ArenaTrouble.busy));
    await late.find();
    late.join('000000');
    await w.run(26000);
    expect((late.phase, late.trouble), (Phase.finding, ArenaTrouble.notFound));
    h.again();
    await w.run(300);
    h.remove(h.players.firstWhere((p) => p.name == 'Arjun'));
    await w.run(300);
    expect((a.phase, a.trouble), (Phase.off, ArenaTrouble.removed));
    expect(h.players.map((p) => p.name), ['Priya', 'Meera']);
  });

  test('strange messages are ignored', () async {
    final (w, h, _, _) = await started();
    for (final t in ['', 'x', '[]', '{"t":"hi"}', '{"t":"tries","cid":"${h.challengeId}","list":[[1]]}', '{"t":7}']) {
      w.radios[1].send('0', t);
    }
    w.radios[1].send('0', '{"t":"tries","cid":"${h.challengeId}","list":[[99999,true,90]]}');
    await w.run(200);
    expect(h.players, hasLength(3));
    expect(h.players.every((p) => p.valid == 0), isTrue);
  });

  test('ranking: points, then form, then fewer mistakes, then a shared place', () {
    Result r(String n, int v, int i, int f) => Result(pid: n, name: n, valid: v, invalid: i, form: f);
    final l = ranked([r('a', 5, 2, 80), r('b', 6, 9, 10), r('c', 5, 0, 90), r('d', 5, 1, 80), r('e', 5, 1, 80), r('f', 0, 0, 0)]);
    expect(l.map((x) => '${x.name}${x.rank}'), ['b1', 'c2', 'd3', 'e3', 'a5', 'f6']);
  });

  test('history survives a restart, and one damaged file does not lose the rest', () async {
    final dir = await Directory.systemTemp.createTemp('lumi');
    addTearDown(() => dir.delete(recursive: true));
    Challenge c(String id, int day, Exercise e) => Challenge(
        id: id, room: 'Gym', code: '123456', exercise: e, seconds: 60, at: DateTime(2026, 12, day),
        results: [Result(pid: 'p', name: 'Priya', valid: day, invalid: 1, form: 88, sure: day != 3)]);
    final r = Records();
    await r.load(dir);
    await r.save(c('one', 1, Exercise.squat));
    await r.save(c('two', 3, Exercise.plank));
    await r.save(c('two', 3, Exercise.plank));
    await r.save(c('../bad', 2, Exercise.plank));
    await File('${dir.path}/broken.json').writeAsString('{');
    final again = Records();
    await again.load(dir);
    expect(again.all.map((x) => x.id), ['two', 'one']);
    expect((again.all.first.exercise, again.all.first.sure, again.all.last.results.single.valid), (Exercise.plank, false, 1));
    expect(again.board.single, (pid: 'p', name: 'Priya', wins: 2, played: 2));
  });

  test('a real challenge over a real Wi-Fi socket', () async {
    const port = 45999;
    Arena phone(String n) => Arena(
          radio: WifiRadio(port: port, targets: [InternetAddress.loopbackIPv4]),
          records: Records(),
          newId: () => 'real',
        )
          ..pid = n
          ..name = n;
    final h = phone('Priya'), g = phone('Arjun');
    Future<void> until(bool Function() f) async {
      for (var i = 0; i < 100 && !f(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(f(), isTrue);
    }

    await h.create(room: 'పెద్ద గది', exercise: Exercise.curl, seconds: 2);
    await g.find();
    await until(() => g.nearby.containsKey(h.code));
    expect(g.nearby[h.code]!.room, 'పెద్ద గది');
    g.join(h.code);
    await until(() => g.phase == Phase.lobby && h.players.length == 2);
    g.setReady(true);
    await until(() => h.canStart);
    h.start();
    await until(() => g.phase == Phase.place);
    h.setSeen(true);
    g.setSeen(true);
    await until(() => g.phase == Phase.live && h.phase == Phase.live);
    g.add(ok);
    await until(() => h.result != null && g.result != null);
    expect(g.result!.winners.single.name, 'Arjun');
    expect(h.result!.sure, isTrue);
    h.dispose();
    g.dispose();
  });
}
