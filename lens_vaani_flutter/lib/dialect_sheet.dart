import 'package:flutter/material.dart';
import 'package:lens_vaani_client/lens_vaani_client.dart';

import 'app_state.dart';
import 'ui.dart';
import 'words.dart';

/// What people in different districts call this object.
Future<void> showDialects(BuildContext context, AppState app, String label, String name) {
  if (!app.link.joined) {
    say(context, W.joinFirst[app.lang]);
    return Future.value();
  }
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: paper,
    showDragHandle: true,
    builder: (_) => _Dialects(app, label, name),
  );
}

class _Dialects extends StatefulWidget {
  const _Dialects(this.app, this.label, this.name);
  final AppState app;
  final String label, name;

  @override
  State<_Dialects> createState() => _DialectsState();
}

class _DialectsState extends State<_Dialects> {
  final _word = TextEditingController(), _district = TextEditingController();
  List<DialectView>? _list;
  bool _busy = false, _failed = false;

  AppState get app => widget.app;

  @override
  void initState() {
    super.initState();
    _do(() async {});
  }

  @override
  void dispose() {
    _word.dispose();
    _district.dispose();
    super.dispose();
  }

  Future<void> _do(Future<void> Function() change) async {
    if (_busy) return;
    _busy = true;
    try {
      await change();
      final list = await app.link.words(widget.label, app.lang.name);
      if (mounted) {
        setState(() {
          _list = list;
          _failed = false;
        });
      }
    } catch (e) {
      debugPrint('Local words: $e');
      if (mounted) setState(() => _failed = true);
    } finally {
      _busy = false;
    }
  }

  Future<void> _add() async {
    final w = _word.text.trim(), d = _district.text.trim();
    if (w.isEmpty || d.isEmpty) return;
    await _do(() => app.link.addWord(widget.label, app.lang.name, w, d));
    if (mounted && !_failed) _word.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = app.lang, list = _list;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.name, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: colors.ink)),
          Text(W.localWords[l], style: const TextStyle(fontSize: 16, color: muted)),
          const SizedBox(height: 12),
          if (_failed)
            Text(W.failed[l], style: const TextStyle(fontSize: 16, color: Color(0xFFB3261E)))
          else if (list == null)
            const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
          else if (list.isEmpty)
            Text(W.noWords[l], style: const TextStyle(fontSize: 16, color: muted)),
          if (list != null)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .3),
              child: ListView(shrinkWrap: true, children: [
                for (final w in list)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(w.word, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    subtitle: Text(w.district, style: const TextStyle(fontSize: 15)),
                    trailing: TextButton.icon(
                      onPressed: w.voted ? null : () => _do(() => app.link.voteWord(w.id)),
                      icon: Icon(w.voted ? Icons.thumb_up_rounded : Icons.thumb_up_outlined),
                      label: Text('${w.votes}', style: const TextStyle(fontSize: 16)),
                    ),
                  ),
              ]),
            ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _word, maxLength: 60, decoration: InputDecoration(labelText: W.word[l], counterText: ''))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _district, maxLength: 40, decoration: InputDecoration(labelText: W.district[l], counterText: ''))),
          ]),
          const SizedBox(height: 16),
          BigButton(W.add[l], icon: Icons.add_rounded, onTap: _add),
        ]),
      ),
    );
  }
}
