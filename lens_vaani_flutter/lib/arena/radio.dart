import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What happens on the air between phones.
sealed class RadioEvent {
  const RadioEvent();
}

/// A room is nearby. [card] is the short text its host sends out.
class RoomFound extends RadioEvent {
  const RoomFound(this.place, this.card);
  final String place, card;
}

class RoomGone extends RadioEvent {
  const RoomGone(this.place);
  final String place;
}

class Joined extends RadioEvent {
  const Joined(this.peer);
  final String peer;
}

class Left extends RadioEvent {
  const Left(this.peer);
  final String peer;
}

class Heard extends RadioEvent {
  const Heard(this.peer, this.text);
  final String peer, text;
}

/// A way for phones to talk to each other without internet or a server.
abstract class Radio {
  Stream<RadioEvent> get events;

  /// Asks for what this radio needs. False when something is missing.
  Future<bool> prepare();
  Future<void> host(String card);
  Future<void> find();
  Future<void> stopFinding();
  Future<void> connect(String place);
  void send(String peer, String text);
  Future<void> drop(String peer);
  Future<void> stop();
}

/// Uses every radio at once, so a room works over whichever link the phones
/// have: the same Wi-Fi or hotspot, or straight from phone to phone.
class AllRadios implements Radio {
  AllRadios(this._radios) {
    for (final (i, r) in _radios.indexed) {
      r.events.listen((e) => _events.add(switch (e) {
            RoomFound() => RoomFound('$i/${e.place}', e.card),
            RoomGone() => RoomGone('$i/${e.place}'),
            Joined() => Joined('$i/${e.peer}'),
            Left() => Left('$i/${e.peer}'),
            Heard() => Heard('$i/${e.peer}', e.text),
          }));
    }
  }

  final List<Radio> _radios;
  final _events = StreamController<RadioEvent>.broadcast();
  late List<bool> _usable = List.filled(_radios.length, true);

  @override
  Stream<RadioEvent> get events => _events.stream;

  Future<void> _each(Future<void> Function(Radio r) f) => Future.wait([
        for (final (i, r) in _radios.indexed)
          if (_usable[i])
            f(r).catchError((Object e) {
              debugPrint('Radio ${r.runtimeType}: $e');
            }),
      ]);

  (Radio, String) _of(String id) {
    final cut = id.indexOf('/');
    return (_radios[int.parse(id.substring(0, cut))], id.substring(cut + 1));
  }

  @override
  Future<bool> prepare() async {
    _usable = await Future.wait([for (final r in _radios) r.prepare().catchError((Object _) => false)]);
    return !_usable.contains(false);
  }

  @override
  Future<void> host(String card) => _each((r) => r.host(card));
  @override
  Future<void> find() => _each((r) => r.find());
  @override
  Future<void> stopFinding() => _each((r) => r.stopFinding());
  @override
  Future<void> connect(String place) {
    final (r, p) = _of(place);
    return r.connect(p);
  }

  @override
  void send(String peer, String text) {
    final (r, p) = _of(peer);
    r.send(p, text);
  }

  @override
  Future<void> drop(String peer) {
    final (r, p) = _of(peer);
    return r.drop(p);
  }

  @override
  Future<void> stop() => _each((r) => r.stop());
}

/// Google Nearby Connections: Bluetooth and Wi-Fi between phones, no network
/// needed. The Android side is in NearbyRadio.kt.
class NearbyRadio implements Radio {
  static const _channel = MethodChannel('lumi/nearby');
  static const _stream = EventChannel('lumi/nearby/events');

  @override
  late final Stream<RadioEvent> events = _stream.receiveBroadcastStream().map((e) {
    final m = (e as Map).cast<String, Object?>(), id = m['id']! as String, text = m['text'] as String? ?? '';
    return switch (m['what']) {
      'found' => RoomFound(id, text),
      'gone' => RoomGone(id),
      'joined' => Joined(id),
      'heard' => Heard(id, text),
      _ => Left(id),
    };
  });

  @override
  Future<bool> prepare() async => await _channel.invokeMethod<bool>('prepare') ?? false;
  @override
  Future<void> host(String card) => _channel.invokeMethod('host', card);
  @override
  Future<void> find() => _channel.invokeMethod('find');
  @override
  Future<void> stopFinding() => _channel.invokeMethod('stopFinding');
  @override
  Future<void> connect(String place) => _channel.invokeMethod('connect', place);
  @override
  void send(String peer, String text) =>
      unawaited(_channel.invokeMethod<void>('send', {'id': peer, 'text': text}).catchError((Object _) {}));
  @override
  Future<void> drop(String peer) => _channel.invokeMethod('drop', peer);
  @override
  Future<void> stop() => _channel.invokeMethod('stop');
}

/// The same Wi-Fi network or one phone's hotspot. No internet is used.
class WifiRadio implements Radio {
  WifiRadio({this.port = 45454, this.targets});

  /// Where rooms are announced.
  final int port;

  /// Only for tests: announce to these addresses instead of the whole network.
  final List<InternetAddress>? targets;

  static const _hello = 'LUMI1';
  final _events = StreamController<RadioEvent>.broadcast();
  final _peers = <String, Socket>{};
  final _seen = <String, DateTime>{};
  ServerSocket? _server;
  RawDatagramSocket? _out, _in;
  Timer? _announce, _forget;
  String _card = '';
  int _count = 0;

  @override
  Stream<RadioEvent> get events => _events.stream;

  @override
  Future<bool> prepare() async => true;

  @override
  Future<void> host(String card) async {
    _card = card;
    if (_server != null) return;
    final server = _server = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    server.listen(_accept, onError: (Object _) {});
    final out = _out = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    out.broadcastEnabled = true;
    Future<void> shout() async {
      final data = utf8.encode('$_hello ${server.port} $_card');
      for (final a in targets ?? await _everyone()) {
        try {
          out.send(data, a, port);
        } catch (_) {
          // This network does not allow it. Another one may.
        }
      }
    }

    unawaited(shout());
    _announce = Timer.periodic(const Duration(seconds: 1), (_) => shout());
  }

  /// The broadcast address of every network this phone is on. A hotspot's own
  /// network is only reached this way.
  static Future<List<InternetAddress>> _everyone() async => [
        InternetAddress('255.255.255.255'),
        for (final n in await NetworkInterface.list(type: InternetAddressType.IPv4))
          for (final a in n.addresses)
            if (a.address.startsWith('192.168.') || a.address.startsWith('10.') || a.address.startsWith('172.'))
              InternetAddress('${a.address.substring(0, a.address.lastIndexOf('.'))}.255'),
      ];

  @override
  Future<void> find() async {
    if (_in != null) return;
    final sock = _in = await RawDatagramSocket.bind(InternetAddress.anyIPv4, port, reuseAddress: true);
    sock.listen((e) {
      if (e != RawSocketEvent.read) return;
      final d = sock.receive();
      if (d == null || d.data.length > 400) return;
      final parts = utf8.decode(d.data, allowMalformed: true).split(' ');
      if (parts.length < 3 || parts.first != _hello || int.tryParse(parts[1]) == null) return;
      final place = '${d.address.address}:${parts[1]}';
      _seen[place] = DateTime.now();
      _events.add(RoomFound(place, parts.skip(2).join(' ')));
    }, onError: (Object _) {});
    _forget = Timer.periodic(const Duration(seconds: 1), (_) {
      final old = DateTime.now().subtract(const Duration(seconds: 5));
      for (final p in [for (final e in _seen.entries) if (e.value.isBefore(old)) e.key]) {
        _seen.remove(p);
        _events.add(RoomGone(p));
      }
    });
  }

  @override
  Future<void> stopFinding() async {
    _forget?.cancel();
    _in?.close();
    _in = null;
    _seen.clear();
  }

  @override
  Future<void> connect(String place) async {
    final cut = place.lastIndexOf(':');
    _accept(await Socket.connect(place.substring(0, cut), int.parse(place.substring(cut + 1)),
        timeout: const Duration(seconds: 4)));
  }

  void _accept(Socket s) {
    if (_peers.length >= 12) return s.destroy();
    final id = '${++_count}';
    _peers[id] = s;
    try {
      s.setOption(SocketOption.tcpNoDelay, true);
    } catch (_) {}
    void left() {
      if (_peers.remove(id) == null) return;
      s.destroy();
      _events.add(Left(id));
    }

    s
        .cast<List<int>>()
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((line) => _events.add(Heard(id, line)), onDone: left, onError: (Object _) => left());
    unawaited(s.done.then((_) => left(), onError: (Object _) => left()));
    _events.add(Joined(id));
  }

  @override
  void send(String peer, String text) {
    try {
      _peers[peer]?.add(utf8.encode('$text\n'));
    } catch (_) {
      // The socket is closing. Left() follows.
    }
  }

  @override
  Future<void> drop(String peer) async {
    final s = _peers[peer];
    try {
      await s?.flush().timeout(const Duration(seconds: 1));
    } catch (_) {}
    s?.destroy();
  }

  @override
  Future<void> stop() async {
    await stopFinding();
    _announce?.cancel();
    _out?.close();
    _out = null;
    await _server?.close();
    _server = null;
    for (final s in _peers.values.toList()) {
      s.destroy();
    }
    _peers.clear();
  }
}
