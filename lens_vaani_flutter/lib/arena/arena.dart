import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../coach.dart';
import 'radio.dart';
import 'records.dart';

enum Phase { off, finding, joining, lobby, place, count, live, results }

/// Why a room could not be joined or was left.
enum ArenaTrouble { notFound, busy, removed, noRadio, hostGone }

/// What a host sends out: `1|code|exercise|seconds|people|room name`.
class RoomCard {
  const RoomCard(this.code, this.exercise, this.seconds, this.people, this.room);
  final String code, room;
  final Exercise exercise;
  final int seconds, people;

  String get text => '1|$code|${exercise.name}|$seconds|$people|$room';

  static RoomCard? read(String s) {
    final p = s.split('|');
    if (p.length < 6 || p[0] != '1' || !RegExp(r'^\d{6}$').hasMatch(p[1])) return null;
    final ex = Exercise.values.asNameMap()[p[2]], sec = int.tryParse(p[3]), n = int.tryParse(p[4]);
    if (ex == null || sec == null || n == null) return null;
    return RoomCard(p[1], ex, sec, n, p.skip(5).join('|'));
  }
}

class Player {
  Player(this.pid, this.name);
  final String pid;
  String name;
  bool ready = false, seen = false, online = true, host = false, sure = true;

  /// Every try by its number, so one that arrives twice counts once.
  final Map<int, (bool ok, int form)> tries = {};

  /// How many tries that phone says there are, once its time is up.
  int? total;
  int valid = 0, invalid = 0, form = 0;

  void clear() {
    tries.clear();
    total = null;
    ready = seen = false;
    sure = true;
    valid = invalid = form = 0;
  }

  void count() {
    valid = tries.values.where((t) => t.$1).length;
    invalid = tries.length - valid;
    form = tries.isEmpty ? 0 : (tries.values.fold(0, (a, t) => a + t.$2) / tries.length).round();
  }

  /// The tries that arrived without a gap.
  int get unbroken {
    var n = 0;
    while (tries.containsKey(n + 1)) {
      n++;
    }
    return n;
  }

  Map<String, Object> toJson() => {
        'pid': pid, 'name': name, 'ready': ready, 'seen': seen, 'on': online, 'host': host,
        'v': valid, 'i': invalid, 'f': form, //
      };
}

/// A challenge between phones. The host's phone keeps the truth: who is in, when
/// it starts and all points. There is no server.
///
/// Every try has its own number and is sent until the host has it, so a lost
/// connection neither loses points nor counts them twice.
class Arena extends ChangeNotifier {
  Arena({required this.radio, required this.records, required this.newId, int Function()? clock, this.autoTick = true})
      : _clock = clock ?? _realClock() {
    _sub = radio.events.listen(_on);
  }

  static int Function() _realClock() {
    final w = Stopwatch()..start();
    return () => w.elapsedMilliseconds;
  }

  final Radio radio;
  final Records records;
  final String Function() newId;
  final int Function() _clock;
  final bool autoTick;
  late final StreamSubscription<RadioEvent> _sub;
  Timer? _timer;

  /// This phone's lasting id and the person's name.
  String pid = '', name = '';

  Phase phase = Phase.off;
  ArenaTrouble? trouble;
  bool hosting = false;
  String room = '', code = '', challengeId = '';
  Exercise exercise = Exercise.squat;
  int seconds = 60;
  final List<Player> players = [];

  /// The finished challenge, updated when late points arrive.
  Challenge? result;

  Player? get me => players.where((p) => p.pid == pid).firstOrNull;
  Player? get hostPlayer => players.where((p) => p.host).firstOrNull;

  /// Guest only: whether the host can be reached right now.
  bool linked = false;

  // Clock values in ms.
  int _startAt = 0, _placeSince = 0, _seenSince = -1, _endedAt = 0, _lostSince = -1;
  int get now => _clock();
  int get msToStart => _startAt - now;
  int get msLeft => math.max(0, _startAt + seconds * 1000 - now);

  static const countMs = 3000, placeLimitMs = 25000, maxPlayers = 8;

  void _go(Phase p) {
    phase = p;
    notifyListeners();
  }

  void _tickOn() {
    if (autoTick) _timer ??= Timer.periodic(const Duration(milliseconds: 100), (_) => tick());
  }

  // ---- Host ----

  final _pidOf = <String, String>{}; // peer -> pid
  final _dropAt = <String, int>{};

  /// People the host took out stay out of this room.
  final _removed = <String>{};
  bool _dirty = false;
  int _sentAt = -1000;

  Future<void> create({required String room, required Exercise exercise, required int seconds}) async {
    await leave();
    hosting = true;
    this.room = _tidy(room, 20);
    this.exercise = exercise;
    this.seconds = seconds;
    code = '${100000 + math.Random.secure().nextInt(900000)}';
    players.add(Player(pid, _tidy(name, 16))
      ..host = true
      ..ready = true);
    _go(Phase.lobby);
    _tickOn();
    if (!await radio.prepare()) trouble = ArenaTrouble.noRadio;
    if (hosting && phase != Phase.off) await radio.host(_card);
    notifyListeners();
  }

  String get _card => RoomCard(code, exercise, seconds, players.length, room).text;

  /// Another exercise or time, in the same room with the same people.
  void change(Exercise e, int sec) {
    if (!hosting) return;
    exercise = e;
    seconds = sec;
    again();
  }

  void again() {
    if (!hosting) return;
    for (final p in players) {
      p.clear();
      p.ready = p.host;
    }
    players.removeWhere((p) => !p.online);
    result = null;
    _go(Phase.lobby);
    _share();
    unawaited(radio.host(_card));
  }

  bool get canStart => hosting && phase == Phase.lobby && players.every((p) => p.ready || !p.online);

  void start() {
    if (!hosting || phase != Phase.lobby) return;
    challengeId = newId();
    players.removeWhere((p) => !p.online);
    for (final p in players) {
      p.clear();
    }
    result = null;
    _placeSince = now;
    _seenSince = -1;
    _go(Phase.place);
    _share();
  }

  /// Starts the countdown on every phone, also when somebody is not in place.
  void startNow() {
    if (!hosting || phase != Phase.place) return;
    // Enough time for the message to reach everyone before "3".
    _startAt = now + countMs + 600;
    _sendAll({'t': 'go', 'cid': challengeId, 'in': _startAt - now});
    _go(Phase.count);
  }

  void remove(Player p) {
    if (!hosting || p.host) return;
    players.remove(p);
    _removed.add(p.pid);
    for (final peer in [for (final e in _pidOf.entries) if (e.value == p.pid) e.key]) {
      _send(peer, {'t': 'out', 'why': 'removed'});
      _pidOf.remove(peer);
      // A moment later, so the message still gets there.
      _dropAt[peer] = now + 500;
    }
    _share();
    notifyListeners();
  }

  void _share() => _dirty = true;

  void _sendAll(Map<String, Object?> m) {
    for (final peer in _pidOf.keys) {
      _send(peer, m);
    }
  }

  Map<String, Object?> _roomMessage() => {
        't': 'room', 'name': room, 'code': code, 'ex': exercise.name, 'sec': seconds,
        'phase': phase.name, 'cid': challengeId, 'players': [for (final p in players) p.toJson()], //
      };

  void _hostHears(String peer, Map<String, dynamic> m) {
    if (m['t'] == 'hi') {
      final id = _tidy('${m['pid']}', 64), who = _tidy('${m['name']}', 16);
      if (id.isEmpty || id == pid) return;
      if (_removed.contains(id)) return _send(peer, {'t': 'out', 'why': 'removed'});
      var p = players.where((x) => x.pid == id).firstOrNull;
      if (p == null) {
        if (phase != Phase.lobby || players.length >= maxPlayers) {
          _send(peer, {'t': 'out', 'why': 'busy'});
          return;
        }
        players.add(p = Player(id, who.isEmpty ? '?' : who));
        unawaited(radio.host(_card));
      }
      p.online = true;
      _pidOf.removeWhere((_, v) => v == id);
      _pidOf[peer] = id;
      _send(peer, _roomMessage());
      if (phase == Phase.count || phase == Phase.live) {
        _send(peer, {'t': 'go', 'cid': challengeId, 'in': _startAt - now});
      }
      if (result != null && result!.id == challengeId) _send(peer, {'t': 'result', 'c': result!.toJson()});
      _share();
      notifyListeners();
      return;
    }
    final p = players.where((x) => x.pid == _pidOf[peer]).firstOrNull;
    if (p == null) return;
    switch (m['t']) {
      case 'ping':
        _send(peer, {'t': 'pong', 'c': m['c']});
      case 'ready':
        p.ready = m['v'] == true;
        _share();
      case 'seen':
        p.seen = m['v'] == true;
        _share();
      case 'tries' when m['cid'] == challengeId:
        // Nobody does more than three in a second.
        final most = seconds * 3 + 10;
        for (final t in m['list'] as List) {
          final [n as int, ok as bool, form as int] = t as List;
          if (n >= 1 && n <= most) p.tries[n] ??= (ok, form.clamp(0, 100));
        }
        if (m['total'] is int) p.total = (m['total'] as int).clamp(0, most);
        p.count();
        _send(peer, {'t': 'ack', 'cid': challengeId, 'got': p.unbroken, 'total': p.total != null});
        if (phase == Phase.results) unawaited(_settle());
        _share();
    }
    notifyListeners();
  }

  /// Closes the challenge with what is known, and again if more arrives.
  Future<void> _settle() async {
    final waiting = players.any((p) => !_complete(p));
    if (waiting && result == null && now - _endedAt < 5000 && players.any((p) => p.online && !_complete(p))) return;
    if (result != null && result!.sure) return;
    for (final p in players) {
      p.sure = _complete(p);
    }
    result = Challenge(
      id: challengeId,
      room: room,
      code: code,
      exercise: exercise,
      seconds: seconds,
      at: result?.at ?? DateTime.now(),
      results: [
        for (final p in players)
          Result(pid: p.pid, name: p.name, valid: p.valid, invalid: p.invalid, form: p.form, sure: p.sure)
      ],
    );
    _sendAll({'t': 'result', 'c': result!.toJson()});
    notifyListeners();
    await records.save(result!);
  }

  bool _complete(Player p) => p.total != null && p.unbroken >= p.total!;

  // ---- Guest ----

  /// Rooms nearby, by code.
  final Map<String, RoomCard> nearby = {};
  String get joinedCode => _want;
  final _places = <String, String>{}; // place -> code
  String _want = '', _host = '', _trying = '';
  int _wantSince = 0, _tryingSince = 0, _pingAt = -5000, _rtt = -1, _got = 0, _triesSentAt = 0;
  bool _totalGot = false;
  final _tried = <String>{};

  Future<void> find() async {
    await leave();
    _go(Phase.finding);
    _tickOn();
    if (!await radio.prepare()) trouble = ArenaTrouble.noRadio;
    if (phase == Phase.finding) await radio.find();
    notifyListeners();
  }

  /// Joins the room with this code as soon as it is heard.
  void join(String code) {
    if (hosting || phase != Phase.finding) return;
    _want = code;
    _wantSince = now;
    trouble = null;
    _tried.clear();
    _go(Phase.joining);
    _try();
  }

  void _try() {
    if (_want.isEmpty || _host.isNotEmpty || _trying.isNotEmpty) return;
    final all = [for (final e in _places.entries) if (e.value == _want) e.key]..sort();
    if (all.isEmpty) return;
    if (all.every(_tried.contains)) _tried.clear();
    final place = _trying = all.firstWhere((p) => !_tried.contains(p));
    _tried.add(place);
    _tryingSince = now;
    radio.connect(place).catchError((Object e) {
      debugPrint('Connect: $e');
      if (_trying == place) _trying = '';
    });
  }

  void setReady(bool v) {
    final p = me;
    if (p == null || hosting) return;
    p.ready = v;
    _send(_host, {'t': 'ready', 'v': v});
    notifyListeners();
  }

  void _guestHears(Map<String, dynamic> m) {
    switch (m['t']) {
      case 'room':
        room = _tidy('${m['name']}', 20);
        exercise = Exercise.values.byName(m['ex'] as String);
        seconds = (m['sec'] as int).clamp(1, 3600);
        final cid = '${m['cid']}', theirs = Phase.values.byName(m['phase'] as String);
        final mine = {for (final p in players) p.pid: p};
        final list = [for (final j in m['players'] as List) _readPlayer(j as Map<String, dynamic>, mine)];
        players
          ..clear()
          ..addAll(list);
        if (theirs == Phase.lobby && phase != Phase.lobby) {
          me?.clear();
          result = null;
          challengeId = '';
          _go(Phase.lobby);
        } else if (theirs == Phase.place && cid != challengeId) {
          _begin(cid);
          _placeSince = now;
          _go(Phase.place);
        }
      case 'go':
        final cid = '${m['cid']}';
        if (cid != challengeId) _begin(cid);
        if (phase == Phase.results) return;
        _startAt = now + (m['in'] as int) - (_rtt < 0 ? 0 : _rtt ~/ 2);
        if (phase != Phase.live) _go(Phase.count);
      case 'pong':
        final r = now - (m['c'] as int);
        if (_rtt < 0 || r < _rtt) _rtt = r;
        return;
      case 'ack' when m['cid'] == challengeId:
        _got = math.max(_got, m['got'] as int);
        if (m['total'] == true && _got >= (me?.tries.length ?? 0)) _totalGot = true;
        return;
      case 'result':
        final c = Challenge.fromJson(m['c'] as Map<String, dynamic>);
        if (c.id != challengeId) return;
        result = c;
        if (phase != Phase.results) _finish();
        unawaited(records.save(c));
      case 'out':
        final why = m['why'] == 'busy' ? ArenaTrouble.busy : ArenaTrouble.removed;
        unawaited(leave().then((_) {
          trouble = why;
          notifyListeners();
        }));
        return;
    }
    notifyListeners();
  }

  void _begin(String cid) {
    challengeId = cid;
    result = null;
    me?.clear();
    _got = 0;
    _totalGot = false;
  }

  Player _readPlayer(Map<String, dynamic> j, Map<String, Player> old) {
    final id = '${j['pid']}';
    final p = old[id] ?? Player(id, '');
    p
      ..name = _tidy('${j['name']}', 16)
      ..online = j['on'] == true
      ..host = j['host'] == true
      ..seen = j['seen'] == true;
    // This phone knows its own points best.
    if (id != pid) {
      p
        ..ready = j['ready'] == true
        ..valid = j['v'] as int
        ..invalid = j['i'] as int
        ..form = j['f'] as int;
    }
    return p;
  }

  void _sendTries() {
    final p = me;
    if (p == null || !linked) return;
    _triesSentAt = now;
    _send(_host, {
      't': 'tries',
      'cid': challengeId,
      'list': [
        for (final e in p.tries.entries)
          if (e.key > _got) [e.key, e.value.$1, e.value.$2]
      ].take(60).toList(),
      if (phase == Phase.results) 'total': p.tries.length,
    });
  }

  // ---- Both ----

  /// The camera sees the body well enough, or does not any more.
  void setSeen(bool v) {
    final p = me;
    if (p == null || p.seen == v) return;
    p.seen = v;
    if (hosting) {
      _share();
    } else {
      _send(_host, {'t': 'seen', 'v': v});
    }
    notifyListeners();
  }

  /// A judged try. Outside the running time it does not count.
  void add(Attempt a) {
    final p = me;
    if (p == null || phase != Phase.live || msLeft <= 0) return;
    p.tries[p.tries.length + 1] = (a.ok, a.form);
    p.count();
    hosting ? _share() : _sendTries();
    notifyListeners();
  }

  /// Everybody now, best first, with shared places.
  List<Result> get standings => ranked([
        for (final p in players)
          Result(pid: p.pid, name: p.name, valid: p.valid, invalid: p.invalid, form: p.form, sure: p.online)
      ]);

  void _finish() {
    _endedAt = now;
    final p = me;
    if (p != null) p.total = p.tries.length;
    _go(Phase.results);
    if (!hosting) _sendTries();
  }

  void tick() {
    final t = now;
    if (phase == Phase.place && hosting) {
      final here = players.where((p) => p.online);
      if (here.every((p) => p.seen)) {
        if (_seenSince < 0) _seenSince = t;
        if (t - _seenSince > 1200) startNow();
      } else {
        _seenSince = -1;
        if (t - _placeSince > placeLimitMs && here.any((p) => p.seen)) startNow();
      }
    }
    if (phase == Phase.count) {
      if (t >= _startAt) _go(Phase.live);
      notifyListeners();
    }
    if (phase == Phase.live) {
      if (msLeft <= 0) _finish();
      notifyListeners();
    }
    if (hosting) {
      for (final peer in [for (final e in _dropAt.entries) if (t >= e.value) e.key]) {
        _dropAt.remove(peer);
        unawaited(radio.drop(peer));
      }
      if (phase == Phase.results && (result == null || !result!.sure)) {
        if (result == null) unawaited(_settle());
      }
      if (_dirty && t - _sentAt >= 150) {
        _dirty = false;
        _sentAt = t;
        _sendAll(_roomMessage());
      }
      return;
    }
    if (phase == Phase.off || phase == Phase.finding) return;
    if (linked) {
      if (t - _pingAt > 1000) {
        _pingAt = t;
        _send(_host, {'t': 'ping', 'c': t});
      }
      final owed = (me?.tries.length ?? 0) > _got || (phase == Phase.results && !_totalGot);
      if ((phase == Phase.live || phase == Phase.results) && owed && t - _triesSentAt > 700) _sendTries();
    } else {
      if (_trying.isNotEmpty && t - _tryingSince > 9000) _trying = '';
      _try();
      if (phase == Phase.joining && t - _wantSince > 25000) {
        _want = _trying = '';
        trouble = ArenaTrouble.notFound;
        _go(Phase.finding);
      }
      if ((phase == Phase.lobby || phase == Phase.place) && _lostSince >= 0 && t - _lostSince > 20000) {
        unawaited(leave().then((_) {
          trouble = ArenaTrouble.hostGone;
          notifyListeners();
        }));
      }
      // The host never came back: keep what this phone knows, marked as open.
      if (phase == Phase.results && result == null && t - _endedAt > 6000) _keepOwn();
    }
    if (phase == Phase.results && result == null && t - _endedAt > 12000) _keepOwn();
  }

  void _keepOwn() {
    result = Challenge(
      id: challengeId,
      room: room,
      code: _want,
      exercise: exercise,
      seconds: seconds,
      at: DateTime.now(),
      results: [
        for (final p in players)
          Result(pid: p.pid, name: p.name, valid: p.valid, invalid: p.invalid, form: p.form, sure: p.pid == pid)
      ],
    );
    unawaited(records.save(result!));
    notifyListeners();
  }

  void _send(String peer, Map<String, Object?> m) {
    if (peer.isNotEmpty) radio.send(peer, jsonEncode(m));
  }

  void _on(RadioEvent e) {
    switch (e) {
      case RoomFound():
        final card = RoomCard.read(e.card);
        if (card == null || hosting) return;
        _places[e.place] = card.code;
        nearby[card.code] = card;
        notifyListeners();
        if (!linked) _try();
      case RoomGone():
        final c = _places.remove(e.place);
        if (c != null && !_places.containsValue(c)) nearby.remove(c);
        notifyListeners();
      case Joined():
        if (hosting || _trying.isEmpty || linked) return;
        _trying = '';
        _host = e.peer;
        linked = true;
        _lostSince = -1;
        _tried.clear();
        // Searching and talking at the same time makes the link weak.
        unawaited(radio.stopFinding());
        _send(_host, {'t': 'hi', 'pid': pid, 'name': name});
        // Tell the host again what it may have missed.
        final p = me;
        if (p != null) {
          if (phase == Phase.lobby) _send(_host, {'t': 'ready', 'v': p.ready});
          if (phase == Phase.place) _send(_host, {'t': 'seen', 'v': p.seen});
          if (phase == Phase.live || phase == Phase.results) _sendTries();
        }
      case Left():
        if (hosting) {
          final id = _pidOf.remove(e.peer);
          final p = players.where((x) => x.pid == id).firstOrNull;
          if (p == null) return;
          if (phase == Phase.lobby) {
            players.remove(p);
          } else {
            p.online = false;
          }
          _share();
          notifyListeners();
        } else if (e.peer == _host) {
          _host = '';
          linked = false;
          _lostSince = now;
          notifyListeners();
          unawaited(radio.find());
        } else {
          _trying = '';
        }
      case Heard():
        try {
          if (e.text.length > 20000) return;
          final m = jsonDecode(e.text) as Map<String, dynamic>;
          if (hosting) {
            _hostHears(e.peer, m);
          } else if (e.peer == _host) {
            _guestHears(m);
          }
        } catch (x) {
          // Something that is not from this app, or from another version of it.
          debugPrint('Not understood: $x');
        }
    }
  }

  static String _tidy(String s, int most) {
    final t = s.replaceAll(RegExp(r'[\x00-\x1f|]'), ' ').trim();
    final runes = t.runes;
    return runes.length <= most ? t : String.fromCharCodes(runes.take(most));
  }

  Future<void> leave() async {
    _timer?.cancel();
    _timer = null;
    hosting = linked = _dirty = _totalGot = false;
    trouble = null;
    result = null;
    _want = _host = _trying = code = room = challengeId = '';
    _rtt = -1;
    _got = 0;
    _lostSince = -1;
    _pidOf.clear();
    _dropAt.clear();
    _removed.clear();
    _places.clear();
    _tried.clear();
    nearby.clear();
    players.clear();
    _go(Phase.off);
    await radio.stop();
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_sub.cancel());
    unawaited(radio.stop());
    super.dispose();
  }
}
