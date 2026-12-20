import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai/gemma_response.dart';
import 'arena/arena.dart';
import 'arena/radio.dart';
import 'arena/records.dart';
import 'brain.dart';
import 'link.dart';

/// One scanned object, kept on this phone.
class Entry {
  Entry({
    required this.id,
    required this.label,
    required this.name,
    required this.about,
    required this.lang,
    required this.time,
    this.shared = false,
    this.use = '',
    this.fact = '',
    this.modelId = '',
    this.source = AiResponseSource.builtinFallback,
  });
  final String id, label, name, about, use, fact, modelId;
  final Lang lang;
  final DateTime time;
  final AiResponseSource source;
  bool shared;

  Map<String, Object> toJson() => {
        'id': id,
        'label': label,
        'name': name,
        'about': about,
        'lang': lang.name,
        'time': time.toIso8601String(),
        'shared': shared,
        if (use.isNotEmpty) 'use': use,
        if (fact.isNotEmpty) 'fact': fact,
        if (modelId.isNotEmpty) 'modelId': modelId,
        'source': source.name,
      };

  static Entry fromJson(Map<String, dynamic> j) => Entry(
        id: j['id'] as String,
        label: j['label'] as String,
        name: j['name'] as String,
        about: j['about'] as String,
        lang: Lang.values.byName(j['lang'] as String),
        time: DateTime.parse(j['time'] as String),
        shared: j['shared'] as bool? ?? false,
        use: j['use'] as String? ?? '',
        fact: j['fact'] as String? ?? '',
        modelId: j['modelId'] as String? ?? '',
        source: AiResponseSource.values.asNameMap()[j['source']] ??
            AiResponseSource.builtinFallback,
      );
}

/// Days in a row, ending today or yesterday, with something in [times].
int streak(Iterable<DateTime> times, DateTime now) {
  DateTime day(DateTime t) => DateTime.utc(t.year, t.month, t.day);
  final days = times.map(day).toSet();
  var d = day(now);
  if (!days.contains(d)) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (days.contains(d)) {
    n++;
    d = d.subtract(const Duration(days: 1));
  }
  return n;
}

/// The choices and the word journal, saved on the phone.
class AppState extends ChangeNotifier {
  AppState({Link? link}) : link = link ?? Link();

  final Link link;
  SharedPreferences? _prefs;
  Directory? _dir;

  Lang lang = Lang.en;
  bool cameraOn = false;
  String nickname = '', room = '', server = defaultServer;
  final List<Entry> journal = [];

  /// Finished challenges, and the room between phones. Neither needs internet.
  final Records records = Records();
  String playerId = Link.newId();
  Arena? _arena;
  Arena get arena => _arena ??= Arena(
        radio: AllRadios([WifiRadio(), if (Platform.isAndroid) NearbyRadio()]),
        records: records,
        newId: Link.newId,
      )
        ..pid = playerId
        ..name = nickname;
  @visibleForTesting
  set arena(Arena a) => _arena = a;

  int get newWords => {for (final e in journal) e.label}.length;
  int get days => streak(journal.map((e) => e.time), DateTime.now());

  Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    lang = Lang.values.asNameMap()[p.getString('lang')] ?? Lang.en;
    cameraOn = p.getBool('camera') ?? false;
    nickname = p.getString('nickname') ?? '';
    room = p.getString('room') ?? '';
    server = p.getString('server') ?? defaultServer;
    playerId = p.getString('player') ?? playerId;
    unawaited(p.setString('player', playerId));
    final docs = (await getApplicationDocumentsDirectory()).path;
    _dir = await Directory('$docs/journal').create(recursive: true);
    unawaited(records.load(Directory('$docs/challenges')).catchError((Object e) => debugPrint('Challenges: $e')));
    try {
      final list = jsonDecode(p.getString('journal') ?? '[]') as List;
      journal.addAll(list.map((e) => Entry.fromJson(e as Map<String, dynamic>)));
    } catch (e) {
      debugPrint('The journal could not be read: $e');
    }
    notifyListeners();
    if (room.isNotEmpty && server.isNotEmpty && nickname.isNotEmpty) {
      unawaited(link.join(server: server, room: room, nickname: nickname).catchError((Object _) {}));
    }
  }

  void setLang(Lang l) {
    lang = l;
    _prefs?.setString('lang', l.name);
    notifyListeners();
  }

  void setName(String name) {
    nickname = name.trim();
    _arena?.name = nickname;
    _prefs?.setString('nickname', nickname);
    notifyListeners();
  }

  void setCamera(bool on) {
    if (cameraOn == on) return;
    cameraOn = on;
    _prefs?.setBool('camera', on);
    notifyListeners();
  }

  Future<void> join({required String server, required String room, required String nickname}) async {
    await link.join(server: server, room: room, nickname: nickname);
    this.server = server;
    this.room = link.room;
    this.nickname = nickname;
    await _prefs?.setString('server', server);
    await _prefs?.setString('room', link.room);
    await _prefs?.setString('nickname', nickname);
    notifyListeners();
  }

  Future<void> leave() async {
    room = '';
    await _prefs?.remove('room');
    await link.leave();
  }

  File? photoOf(Entry e) => _dir == null ? null : File('${_dir!.path}/${e.id}.jpg');

  /// Keeps a scan. The same [id] again (a new language or AI update) replaces it.
  Future<Entry> keep(String id, Found found, Uint8List photo) async {
    final at = journal.indexWhere((e) => e.id == id);
    final entry = Entry(
      id: id,
      label: found.label,
      name: found.name,
      about: found.about,
      lang: lang,
      time: at < 0 ? DateTime.now() : journal[at].time,
      shared: at >= 0 && journal[at].shared,
      use: found.use,
      fact: found.fact,
      modelId: found.modelId,
      source: found.source,
    );
    if (at < 0) {
      await photoOf(entry)?.writeAsBytes(photo);
      journal.insert(0, entry);
    } else {
      journal[at] = entry;
    }
    await _saveJournal();
    return entry;
  }

  Future<void> remove(Entry e) async {
    journal.removeWhere((x) => x.id == e.id);
    await _saveJournal();
    final f = photoOf(e);
    if (f != null && await f.exists()) await f.delete();
  }

  Future<void> share(Entry e) async {
    await link.share(e.id, e.label, e.name, e.lang.name, await photoOf(e)!.readAsBytes());
    e.shared = true;
    await _saveJournal();
  }

  Future<void> _saveJournal() async {
    await _prefs?.setString('journal', jsonEncode([for (final e in journal) e.toJson()]));
    notifyListeners();
  }
}
