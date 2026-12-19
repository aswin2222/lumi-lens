import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lens_vaani_client/lens_vaani_client.dart';

import 'app_state.dart';
import 'buddy.dart';
import 'link.dart';
import 'ui.dart';
import 'words.dart';

/// The live room: scores, and what everyone has found.
class BoardScreen extends StatelessWidget {
  const BoardScreen({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ListenableBuilder(
          listenable: app.link,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TopBar(app.link.joined ? '${W.room[app.lang]} ${app.link.room}' : W.room[app.lang], app.lang, app.setLang),
              Expanded(child: app.link.joined ? _Room(app) : _Join(app)),
            ]),
          ),
        ),
      );
}

class _Join extends StatefulWidget {
  const _Join(this.app);
  final AppState app;

  @override
  State<_Join> createState() => _JoinState();
}

class _JoinState extends State<_Join> {
  late final _name = TextEditingController(text: widget.app.nickname);
  late final _room = TextEditingController(text: widget.app.room);
  late final _server = TextEditingController(text: widget.app.server);
  late bool _showServer = widget.app.server.isEmpty;

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    _server.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final l = widget.app.lang;
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    if (_name.text.trim().isEmpty || !RegExp(r'^[A-Za-z0-9]{3,12}$').hasMatch(_room.text.trim())) {
      say(context, '${W.yourName[l]}, ${W.roomCode[l]} (ABC123)');
      return;
    }
    try {
      await widget.app.join(server: _server.text.trim(), room: _room.text.trim(), nickname: _name.text.trim());
    } on FormatException {
      if (mounted) setState(() => _showServer = true);
      messenger.showSnackBar(SnackBar(content: Text('${W.server[l]}: https://…')));
    } catch (e) {
      debugPrint('Join: $e');
      messenger.showSnackBar(SnackBar(content: Text(W.failed[l])));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.app.lang;
    InputDecoration deco(String label) => InputDecoration(
        labelText: label, counterText: '', filled: true, fillColor: soft, border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none));
    return ListView(padding: const EdgeInsets.only(top: 8, bottom: 24), children: [
      const Center(child: Buddy(size: 150)),
      const SizedBox(height: 12),
      Text(W.joinRoom[l], textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: colors.ink)),
      Text(W.joinHint[l], textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: muted)),
      const SizedBox(height: 20),
      TextField(controller: _name, maxLength: 20, textCapitalization: TextCapitalization.words, textInputAction: TextInputAction.next, decoration: deco(W.yourName[l])),
      const SizedBox(height: 12),
      TextField(controller: _room, maxLength: 12, autocorrect: false, textCapitalization: TextCapitalization.characters, decoration: deco(W.roomCode[l])),
      const SizedBox(height: 12),
      if (_showServer)
        TextField(controller: _server, autocorrect: false, keyboardType: TextInputType.url, decoration: deco(W.server[l]))
      else
        TextButton(onPressed: () => setState(() => _showServer = true), child: Text(W.server[l])),
      const SizedBox(height: 16),
      BigButton(W.join[l], icon: Icons.login_rounded, onTap: _join),
    ]);
  }
}

class _Room extends StatelessWidget {
  const _Room(this.app);
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final l = app.lang, link = app.link, view = link.view;
    final status = switch (link.state) {
      LinkState.lost => W.offline[l],
      LinkState.connecting => W.connecting[l],
      _ => null,
    };
    return ListView(padding: const EdgeInsets.only(top: 8, bottom: 24), children: [
      Row(children: [
        Expanded(child: Text(status ?? '● Live', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: status == null ? const Color(0xFF0B7A6E) : muted))),
        TextButton(onPressed: app.leave, child: Text(W.leave[l], style: const TextStyle(fontSize: 16))),
      ]),
      if (view != null) ...[
        if (view.scores.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(W.noScores[l], textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: muted)),
          ),
        for (final (i, s) in view.scores.indexed) _score(i, s),
        if (view.wall.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(W.wall[l], style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: colors.ink)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: .78,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (final w in view.wall) _found(context, w)],
          ),
        ],
      ],
    ]);
  }

  Widget _score(int i, ScoreRow s) {
    final l = app.lang;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: s.me ? colors.spark.withValues(alpha: .45) : soft, borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        SizedBox(width: 36, child: Text('${i + 1}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: colors.ink))),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.nickname, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: colors.ink)),
            Text('${s.reps} ${W.reps[l]}', style: const TextStyle(fontSize: 15, color: muted)),
          ]),
        ),
        TweenAnimationBuilder(
          tween: Tween<double>(end: s.points.toDouble()),
          duration: const Duration(milliseconds: 500),
          builder: (_, v, _) => Text('${v.round()}', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: colors.ink)),
        ),
        Text(' ${W.points[l]}', style: const TextStyle(fontSize: 14, color: muted)),
      ]),
    );
  }

  Widget _found(BuildContext context, WallItem w) => ClipRRect(
        key: ValueKey(w.id),
        borderRadius: BorderRadius.circular(20),
        child: ColoredBox(
          color: soft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: Stack(fit: StackFit.expand, children: [
                FutureBuilder<ByteData?>(
                  future: app.link.photo(w.id),
                  builder: (_, s) => s.data == null ? const SizedBox() : Image.memory(Uint8List.sublistView(s.data!), fit: BoxFit.cover, gaplessPlayback: true),
                ),
                if (w.mine)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: IconButton.filledTonal(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () async {
                        try {
                          await app.link.removeFind(w.id);
                        } catch (_) {
                          if (context.mounted) say(context, W.failed[app.lang]);
                        }
                      },
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(w.word, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.ink)),
                Text(w.nickname, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, color: muted)),
              ]),
            ),
          ]),
        ),
      );
}
