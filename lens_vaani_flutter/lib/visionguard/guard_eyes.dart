import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import 'guard_rules.dart';

/// Looks at camera pictures with three small models, all inside the phone:
/// things.tflite names people, vehicles and furniture, ground.tflite tells
/// ground from walls, poles, stairs and water, and hole.tflite looks for
/// potholes and open manholes. It works in its own isolate, so the screen and
/// the voice never wait for it.
class Eyes {
  Eyes._(this._isolate, this._to, this._from);

  final Isolate _isolate;
  final SendPort _to;
  final StreamIterator<dynamic> _from;
  bool _closed = false;

  static Future<Eyes> open() async {
    final models = <TransferableTypedData>[];
    for (final name in ['things', 'ground', 'hole']) {
      final d = await rootBundle.load('assets/models/$name.tflite');
      models.add(TransferableTypedData.fromList([d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes)]));
    }
    final port = ReceivePort();
    final isolate = await Isolate.spawn(_work, (port.sendPort, models));
    final from = StreamIterator<dynamic>(port);
    await from.moveNext();
    final first = from.current;
    if (first is! SendPort) {
      isolate.kill();
      await from.cancel();
      throw StateError('$first');
    }
    return Eyes._(isolate, first, from);
  }

  /// One look. Throws when the models fail. Ask for one look at a time.
  Future<Look> look(CameraImage image, int turns) async {
    final p = image.planes.first;
    _to.send((TransferableTypedData.fromList([p.bytes]), image.width, image.height, p.bytesPerRow, turns));
    if (_closed || !await _from.moveNext()) throw StateError('closed');
    final r = _from.current;
    if (r is Look) return r;
    throw StateError('$r');
  }

  void close() {
    _closed = true;
    _to.send(null);
    unawaited(_from.cancel());
    // It stops by itself; this is only in case it is stuck.
    Timer(const Duration(seconds: 3), _isolate.kill);
  }
}

Future<void> _work((SendPort, List<TransferableTypedData>) start) async {
  final (out, models) = start;
  final nets = <Interpreter>[];
  try {
    for (final m in models) {
      nets.add(Interpreter.fromBuffer(m.materialize().asUint8List(), options: InterpreterOptions()..threads = 4)..allocateTensors());
    }
  } catch (e) {
    out.send('$e');
    return;
  }
  final inbox = ReceivePort();
  out.send(inbox.sendPort);
  await for (final m in inbox) {
    if (m == null) break;
    final (data, w, h, stride, turns) = m as (TransferableTypedData, int, int, int, int);
    try {
      out.send(lookAt(nets, Picture(data.materialize().asUint8List(), w, h, stride, turns)));
    } catch (e) {
      out.send('$e');
    }
  }
  for (final n in nets) {
    n.close();
  }
  inbox.close();
}

/// A camera picture as Android gives it (NV21), read upright.
class Picture {
  Picture(this.bytes, this.width, this.height, this.stride, this.turns);
  final Uint8List bytes;
  final int width, height, stride;

  /// Quarter turns clockwise until the picture is upright.
  final int turns;

  /// The whole picture squeezed into [size] by [size], as red, green, blue.
  Uint8List square(int size) {
    final out = Uint8List(size * size * 3), uv = stride * height;
    var o = 0;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final u = (c + .5) / size, v = (r + .5) / size;
        final (fx, fy) = switch (turns % 4) { 0 => (u, v), 1 => (v, 1 - u), 2 => (1 - u, 1 - v), _ => (1 - v, u) };
        final x = (fx * width).toInt().clamp(0, width - 1), y = (fy * height).toInt().clamp(0, height - 1);
        final luma = bytes[y * stride + x], at = uv + (y >> 1) * stride + (x & ~1);
        final cr = at + 1 < bytes.length ? bytes[at] - 128 : 0, cb = at + 1 < bytes.length ? bytes[at + 1] - 128 : 0;
        out[o++] = (luma + 1.402 * cr).toInt().clamp(0, 255);
        out[o++] = (luma - .344 * cb - .714 * cr).toInt().clamp(0, 255);
        out[o++] = (luma + 1.772 * cb).toInt().clamp(0, 255);
      }
    }
    return out;
  }
}

Float32List _floats(Uint8List rgb) {
  final f = Float32List(rgb.length);
  for (var i = 0; i < f.length; i++) {
    f[i] = rgb[i] / 127.5 - 1;
  }
  return f;
}

Uint8List _raw(TypedData d) => d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);

/// A copy, because the model writes over its own memory next time.
Uint8List _result(Tensor t) => Uint8List.fromList(t.data);

Look lookAt(List<Interpreter> nets, Picture picture) {
  final [things, ground, hole] = nets;
  final small = picture.square(320);

  things.getInputTensor(0).data = small;
  things.invoke();
  final outs = things.getOutputTensors(), boxesFirst = outs[0].shape.last == 4;
  final seen = readThings(
    _result(outs[boxesFirst ? 0 : 1]).buffer.asFloat32List(),
    _result(outs[boxesFirst ? 1 : 0]).buffer.asFloat32List(),
  );

  ground.getInputTensor(0).data = _raw(_floats(picture.square(513)));
  ground.invoke();
  final map = _result(ground.getOutputTensor(0)).buffer.asInt32List();

  hole.getInputTensor(0).data = _raw(_floats(small));
  hole.invoke();
  final holes = _result(hole.getOutputTensor(0)).buffer.asFloat32List();

  return readLook(seen, map, holes, small);
}

// ---------------------------------------------------------------------------
// Reading the models' answers. Plain functions, so they can be tested.

/// The 90 COCO classes that matter on the street, by number.
const _cocoThing = {
  0: Thing.person,
  1: Thing.vehicle, 2: Thing.vehicle, 3: Thing.vehicle, 5: Thing.vehicle, 6: Thing.vehicle, 7: Thing.vehicle,
  16: Thing.animal, 17: Thing.animal, 18: Thing.animal, 19: Thing.animal, 20: Thing.animal, 21: Thing.animal,
  10: Thing.pole, 12: Thing.pole, 13: Thing.pole,
  14: Thing.furniture, 61: Thing.furniture, 62: Thing.furniture, 64: Thing.furniture, 66: Thing.furniture, //
};

List<(double, double, double, double)>? _anchorCache;

/// Where EfficientDet-Lite0 looks, as centre y, centre x, height and width.
List<(double, double, double, double)> _anchors() => _anchorCache ??= [
      for (var level = 3; level < 8; level++)
        for (var y = 0; y < (320 / (1 << level)).ceil(); y++)
          for (var x = 0; x < (320 / (1 << level)).ceil(); x++)
            for (var octave = 0; octave < 3; octave++)
              for (final ratio in const [1.0, 2.0, .5])
                (
                  (y + .5) * (1 << level),
                  (x + .5) * (1 << level),
                  3.0 * (1 << level) * math.pow(2, octave / 3) / math.sqrt(ratio),
                  3.0 * (1 << level) * math.pow(2, octave / 3) * math.sqrt(ratio),
                ),
    ];

List<Seen> readThings(Float32List boxes, Float32List scores, {double atLeast = .45}) {
  final found = <Seen>[], anchors = _anchors();
  for (var i = 0; i < anchors.length; i++) {
    for (final MapEntry(key: c, value: thing) in _cocoThing.entries) {
      final s = scores[i * 90 + c];
      if (s < atLeast) continue;
      final (ay, ax, ah, aw) = anchors[i];
      final y = boxes[i * 4] * ah + ay, x = boxes[i * 4 + 1] * aw + ax;
      final h = math.exp(boxes[i * 4 + 2]) * ah, w = math.exp(boxes[i * 4 + 3]) * aw;
      double f(double v) => (v / 320).clamp(0, 1).toDouble();
      found.add(Seen(thing, f(x - w / 2), f(y - h / 2), f(x + w / 2), f(y + h / 2), s));
    }
  }
  found.sort((a, b) => b.sure.compareTo(a.sure));
  final keep = <Seen>[];
  for (final s in found) {
    if (keep.every((k) => k.thing != s.thing || overlap(k, s) < .45)) keep.add(s);
  }
  return keep;
}

/// Shared area of two boxes, from 0 to 1.
double overlap(Seen a, Seen b) {
  final w = math.min(a.right, b.right) - math.max(a.left, b.left), h = math.min(a.bottom, b.bottom) - math.max(a.top, b.top);
  if (w <= 0 || h <= 0) return 0;
  double area(Seen s) => (s.right - s.left) * (s.bottom - s.top);
  return w * h / (area(a) + area(b) - w * h);
}

/// Side of the ground map.
const mapSize = 129;

/// ADE20K classes one can walk on: floor, road, grass, pavement, earth, rug,
/// field, path, runway, dirt track, land, sand, bridge.
const _walkable = {4, 7, 10, 12, 14, 29, 30, 53, 55, 92, 95, 47, 62};
const _groups = {
  Thing.wall: {1, 2, 9, 26, 19, 49},
  Thing.door: {15, 59},
  Thing.pole: {94, 43, 88, 5, 73, 44, 137},
  Thing.fence: {33, 39, 96},
  Thing.furniture: {8, 11, 16, 20, 24, 25, 31, 32, 34, 36, 45, 46, 63, 65, 70, 71, 74, 76, 98, 111, 57, 51},
  Thing.person: {13},
  Thing.vehicle: {21, 81, 84, 103, 117, 128},
  Thing.animal: {127},
  Thing.stairs: {54, 60, 122, 97},
  Thing.water: {22, 61, 110, 129},
};
final _thingOf = {
  for (final MapEntry(:key, :value) in _groups.entries)
    for (final c in value) c: key,
};

Look readLook(List<Seen> things, List<int> map, Float32List holes, Uint8List rgb) {
  const n = mapSize;
  bool walk(int r, int c) => _walkable.contains(map[r * n + c]);

  // How much of the lower part of the picture is ground.
  var low = 0;
  const from = n * 6 ~/ 10;
  for (var r = from; r < n; r++) {
    for (var c = 0; c < n; c++) {
      if (walk(r, c)) low++;
    }
  }

  // In every column, go up from the feet until something stands in the way.
  final contact = List.filled(n, 0), what = List<Thing?>.filled(n, null);
  for (var c = 0; c < n; c++) {
    var r = n - 1;
    while (r >= 2 && (walk(r, c) || walk(r - 1, c) || walk(r - 2, c))) {
      r--;
    }
    contact[c] = r;
    final votes = <Thing, int>{};
    for (var k = r; k > r - 10 && k >= 0; k--) {
      final t = _thingOf[map[k * n + c]] ?? (map[k * n + c] == 3 || map[k * n + c] == 6 ? null : Thing.obstacle);
      if (t != null) votes[t] = (votes[t] ?? 0) + 1;
    }
    if (votes.isNotEmpty) what[c] = votes.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  final edges = [0, (n * .36).round(), (n * .64).round(), n];
  final open = <double>[], standing = <Seen>[];
  for (var z = 0; z < 3; z++) {
    final part = contact.sublist(edges[z], edges[z + 1])..sort();
    open.add(((1 - part[part.length * 2 ~/ 3] / n) / .6).clamp(0, 1).toDouble());
    for (var c = edges[z]; c < edges[z + 1];) {
      final t = what[c];
      var e = c + 1;
      while (e < edges[z + 1] && what[e] == t) {
        e++;
      }
      final wide = e - c;
      if (t != null && t != Thing.stairs && t != Thing.water && wide >= (t == Thing.pole ? 3 : 9)) {
        final feet = contact.sublist(c, e)..sort();
        final bottom = feet[feet.length ~/ 2];
        var top = bottom;
        final mid = (c + e) ~/ 2;
        while (top > 0 && (t == Thing.obstacle ? !walk(top, mid) : _thingOf[map[top * n + mid]] == t)) {
          top--;
        }
        standing.add(Seen(t, c / n, top / n, e / n, (bottom + 1) / n, .6));
      }
      c = e;
    }
  }

  // Stairs and water lie in the ground, so take the whole patch.
  for (final (t, least) in const [(Thing.stairs, .025), (Thing.water, .03)]) {
    var count = 0, l = n, right = 0, top = n, bottom = 0;
    for (var r = n * 3 ~/ 10; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (_thingOf[map[r * n + c]] != t) continue;
        count++;
        l = math.min(l, c);
        right = math.max(right, c);
        top = math.min(top, r);
        bottom = math.max(bottom, r);
      }
    }
    if (count > n * n * least) standing.add(Seen(t, l / n, top / n, (right + 1) / n, (bottom + 1) / n, .6));
  }

  bool known(Seen s) => things.any((t) {
        final w = math.min(t.right, s.right) - math.max(t.left, s.left);
        return w > (s.right - s.left) * .4 && (t.thing == s.thing || s.thing == Thing.obstacle || (t.bottom - s.bottom).abs() < .12);
      });

  final (light, detail) = _brightness(rgb);
  return Look(
    seen: [...things, ...standing.where((s) => !known(s)), ...readHoles(holes)],
    open: open,
    ground: low / ((n - from) * n),
    light: light,
    detail: detail,
  );
}

/// How sure the hole model has to be. Chosen on photos it never trained on.
const holeAtLeast = .5;

/// Groups the hole model's 20 by 20 answers into holes.
List<Seen> readHoles(Float32List p) {
  const g = 20;
  final done = List.filled(g * g, false), out = <Seen>[];
  for (var i = 0; i < g * g; i++) {
    if (done[i] || p[i] < holeAtLeast) continue;
    final todo = [i];
    done[i] = true;
    var l = g, r = 0, t = g, b = 0, best = 0.0;
    while (todo.isNotEmpty) {
      final k = todo.removeLast(), y = k ~/ g, x = k % g;
      l = math.min(l, x);
      r = math.max(r, x);
      t = math.min(t, y);
      b = math.max(b, y);
      best = math.max(best, p[k]);
      for (final (dy, dx) in const [(0, 1), (1, 0), (0, -1), (-1, 0)]) {
        final ny = y + dy, nx = x + dx, nk = ny * g + nx;
        if (ny < 0 || nx < 0 || ny >= g || nx >= g || done[nk] || p[nk] < holeAtLeast * .7) continue;
        done[nk] = true;
        todo.add(nk);
      }
    }
    // Holes are on the ground, so not in the top of the picture. Asking the
    // ground model as well was tried, and it threw away half of the real holes.
    if ((b + 1) / g < .4) continue;
    out.add(Seen(Thing.hole, l / g, t / g, (r + 1) / g, (b + 1) / g, best));
  }
  return out;
}

(double, double) _brightness(Uint8List rgb) {
  var sum = 0.0, squares = 0.0, count = 0;
  for (var i = 1; i < rgb.length; i += 3 * 37) {
    sum += rgb[i];
    squares += rgb[i] * rgb[i];
    count++;
  }
  final mean = sum / count;
  return (mean, math.sqrt(math.max(0, squares / count - mean * mean)));
}
