import 'package:flutter/material.dart';
import 'package:lens_vaani_client/lens_vaani_client.dart';

import 'app_state.dart';
import 'brain.dart';
import 'dialect_sheet.dart';
import 'journal_screen.dart';
import 'romanise.dart';
import 'ui.dart';
import 'words.dart';

/// One word, filling the screen.
class WordScreen extends StatefulWidget {
  const WordScreen({super.key, required this.app, required this.brain, required this.entry, required this.color});
  final AppState app;
  final Brain brain;
  final Entry entry;
  final Color color;

  @override
  State<WordScreen> createState() => _WordScreenState();
}

class _WordScreenState extends State<WordScreen> {
  List<DialectView> _local = const [];
  bool _sharing = false;

  Entry get e => widget.entry;
  AppState get app => widget.app;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    widget.brain.stop().catchError((Object _) {});
    super.dispose();
  }

  Future<void> _load() async {
    if (!app.link.joined) return;
    try {
      final list = await app.link.words(e.label, app.lang.name);
      if (mounted) setState(() => _local = list);
    } catch (x) {
      debugPrint('Local words: $x');
    }
  }

  Future<void> _vote(DialectView w) async {
    if (w.voted) return;
    try {
      await app.link.voteWord(w.id);
      await _load();
    } catch (_) {
      if (mounted) say(context, W.failed[app.lang]);
    }
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      await app.share(e);
    } catch (_) {
      if (mounted) say(context, W.failed[app.lang]);
    }
    if (mounted) setState(() => _sharing = false);
  }

  Future<void> _delete() async {
    final l = app.lang;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: paper,
        title: Text(W.deleteWord[l], style: heavy(24)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(W.delete[l], style: const TextStyle(fontSize: 18, color: alarm))),
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(W.keep[l], style: const TextStyle(fontSize: 18, color: ink, fontWeight: FontWeight.w800))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    Navigator.of(context).pop();
    await app.remove(e);
  }

  @override
  Widget build(BuildContext context) {
    final l = app.lang, sound = romanise(e.name);
    final under = {if (sound != e.name) sound, if (e.label.toLowerCase() != e.name.toLowerCase()) e.label}.join(' · ');
    return Scaffold(
      backgroundColor: widget.color,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            BackBar('',
                trailing: RoundButton(Icons.delete_outline_rounded, label: W.delete[l], color: const Color(0x80FFFFFF), onTap: _delete)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Semantics(
                header: true,
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(e.name, style: heavy(54, height: 1.25))),
              ),
            ),
            if (under.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(under, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: ink)),
              ),
            const SizedBox(height: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Stack(fit: StackFit.expand, children: [
                  ClipRRect(borderRadius: BorderRadius.circular(32), child: PhotoOf(app, e, null)),
                  Positioned(
                    right: 14,
                    bottom: 14,
                    child: RoundButton(Icons.volume_up_rounded,
                        label: '${W.hear[l]}: ${e.name}',
                        color: Hue.orange,
                        size: 72,
                        onTap: () => widget.brain.speak(e.name, e.lang).catchError((Object _) {
                              if (context.mounted) say(context, W.noVoice[l]);
                            })),
                  ),
                ]),
              ),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 10), child: Text(W.inMyTown[l], style: heavy(19))),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                _chip(W.addMine[l], Icons.add_rounded, () async {
                  await showDialects(context, app, e.label, e.name);
                  await _load();
                }, dark: true),
                for (final w in _local)
                  _chip('${w.word}  ${w.votes}', w.voted ? Icons.thumb_up_rounded : Icons.thumb_up_outlined, () => _vote(w), label: '${w.word}, ${w.district}, ${w.votes}'),
                if (app.link.joined)
                  _chip(e.shared ? W.shared[l] : W.share[l], e.shared ? Icons.check_rounded : Icons.send_rounded,
                      e.shared || _sharing ? null : _share),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _chip(String t, IconData i, VoidCallback? tap, {bool dark = false, String? label}) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Press(
          label: label,
          onTap: tap,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(color: dark ? ink : const Color(0x8CFFFFFF), borderRadius: BorderRadius.circular(26)),
            child: Row(children: [
              Icon(i, size: 20, color: dark ? Colors.white : ink),
              const SizedBox(width: 8),
              Text(t, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: dark ? Colors.white : ink)),
            ]),
          ),
        ),
      );
}
