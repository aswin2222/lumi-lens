import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:lens_vaani_client/lens_vaani_client.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

enum LinkState { off, connecting, live, lost }

/// Where the server runs, unless the person types another address.
/// Set it when building: --dart-define=SERVER_URL=https://….api.serverpod.space/
const defaultServer = String.fromEnvironment('SERVER_URL');

/// Accepts what people type: adds https:// and the last slash. Plain http is
/// only for a server on the same network.
String? tidyServer(String text) {
  var t = text.trim();
  if (t.isEmpty) return null;
  if (!t.contains('://')) t = 'https://$t';
  final uri = Uri.tryParse(t);
  if (uri == null || uri.host.isEmpty || (uri.scheme != 'https' && uri.scheme != 'http')) return null;
  final local = RegExp(r'^(localhost|127\.|10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)').hasMatch(uri.host);
  if (uri.scheme == 'http' && !local) return null;
  return uri.toString().endsWith('/') ? uri.toString() : '$uri/';
}

/// The connection to Serverpod: guest sign-in, the live room and everything
/// sent to it. The rest of the app works without it.
class Link extends ChangeNotifier {
  Client? _client;
  StreamSubscription<RoomView>? _watch;
  Timer? _retry;
  int _tries = 0, _run = 0;

  String room = '', nickname = '';
  LinkState state = LinkState.off;
  RoomView? view;
  final _photos = <int, Future<ByteData?>>{};

  bool get joined => room.isNotEmpty;

  Future<void> join({required String server, required String room, required String nickname}) async {
    final url = tidyServer(server);
    if (url == null) throw const FormatException('server');
    await leave();
    this.room = room.trim().toUpperCase();
    this.nickname = nickname.trim();
    _client = Client(url)..authSessionManager = FlutterAuthSessionManager();
    await _connect();
  }

  Future<void> leave() async {
    _run++;
    _retry?.cancel();
    unawaited(_watch?.cancel());
    _watch = null;
    _client?.close();
    _client = null;
    _photos.clear();
    _pending = null;
    room = '';
    view = null;
    _set(LinkState.off);
  }

  void _set(LinkState s) {
    state = s;
    notifyListeners();
  }

  Future<void> _connect() async {
    final run = ++_run, client = _client!;
    unawaited(_watch?.cancel());
    _set(LinkState.connecting);
    try {
      await client.auth.initialize();
      if (!client.auth.isAuthenticated) await _signIn(client);
      try {
        await client.room.setNickname(nickname);
      } on ServerpodClientUnauthorized {
        // The saved sign-in belongs to another server, or is too old.
        await client.auth.updateSignedInUser(null);
        await _signIn(client);
        await client.room.setNickname(nickname);
      }
      if (run != _run) return;
      _watch = client.room.watch(room).listen(
        (v) {
          if (run != _run) return;
          view = v;
          _tries = 0;
          _set(LinkState.live);
          unawaited(_flush());
        },
        onError: (Object _) => _lost(run),
        onDone: () => _lost(run),
        cancelOnError: true,
      );
    } on BadInput {
      await leave();
      rethrow;
    } catch (e) {
      debugPrint('Could not connect: $e');
      _lost(run);
    }
  }

  Future<void> _signIn(Client client) async =>
      client.auth.updateSignedInUser(await client.guest.login());

  void _lost(int run) {
    if (run != _run) return;
    _run++;
    _set(LinkState.lost);
    _retry?.cancel();
    _retry = Timer(Duration(seconds: math.min(15, 1 << math.min(_tries++, 4))), () {
      if (_client != null) _connect();
    });
  }

  /// The newest state of the round. Older ones are skipped, never queued.
  ({UuidValue id, String exercise, int reps, int score})? _pending;
  bool _sending = false;

  void sendWorkout(String id, String exercise, int reps, int score) {
    if (!joined) return;
    _pending = (id: UuidValue.fromString(id), exercise: exercise, reps: reps, score: score);
    unawaited(_flush());
  }

  Future<void> _flush() async {
    if (_sending) return;
    _sending = true;
    try {
      while (_pending != null && _client != null) {
        final p = _pending!;
        await _client!.room.saveWorkout(room, p.id, p.exercise, p.reps, p.score);
        if (_pending == p) _pending = null;
      }
    } catch (e) {
      // Kept, and sent again with the next rep or when the room is back.
      debugPrint('Could not send the round: $e');
    } finally {
      _sending = false;
    }
  }

  Future<void> share(String id, String label, String word, String lang, Uint8List photo) =>
      _client!.room.shareFind(room, UuidValue.fromString(id), label, word, lang, ByteData.sublistView(photo));

  Future<void> removeFind(int id) => _client!.room.removeFind(id);

  Future<ByteData?> photo(int id) => _photos[id] ??= _client!.room.photo(room, id).catchError((Object _) {
        _photos.remove(id);
        return null;
      });

  Future<List<DialectView>> words(String label, String lang) => _client!.dialect.list(label, lang);
  Future<void> addWord(String label, String lang, String word, String district) =>
      _client!.dialect.add(label, lang, word, district);
  Future<void> voteWord(int id) => _client!.dialect.vote(id);

  static String newId() => const Uuid().v4();
}
