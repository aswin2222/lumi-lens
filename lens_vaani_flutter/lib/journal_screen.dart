import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ai/gemma_service.dart';
import 'app_state.dart';
import 'board_screen.dart';
import 'brain.dart';
import 'buddy.dart';
import 'offline_screen.dart';
import 'ui.dart';
import 'word_screen.dart';
import 'words.dart';

/// Every word this person has found, like cards in a wallet.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key, required this.app, required this.brain, this.gemma});
  final AppState app;
  final Brain brain;
  final GemmaService? gemma;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  bool _friends = false;

  AppState get app => widget.app;

  @override
  void dispose() {
    widget.brain.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = app.lang;
    return SafeArea(
      bottom: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
          child: Row(children: [
            Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(W.journal[l], style: heavy(26)))),
            if (app.days > 0) ...[
              const SizedBox(width: 8),
              Pill('${app.days} ${(app.days == 1 ? W.day : W.daysWord)[l]}', icon: Icons.local_fire_department_rounded, color: Hue.sun, on: ink),
            ],
            const SizedBox(width: 8),
            LangPicker(l, app.setLang, light: true),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Segments<bool>({
            false: app.journal.isEmpty ? W.mine[l] : '${W.mine[l]}, ${app.journal.length}',
            true: W.friendsFound[l],
          }, _friends, (v) => setState(() => _friends = v)),
        ),
        Expanded(child: _friends ? SafeArea(top: false, child: FriendsWords(app: app)) : _mine(l)),
      ]),
    );
  }

  Widget _mine(Lang l) {
    final offline = Center(
      child: TextButton.icon(
        onPressed: () => Navigator.of(context, rootNavigator: true)
            .push(MaterialPageRoute<void>(builder: (_) => OfflineScreen(app: app, brain: widget.brain, gemma: widget.gemma))),
        icon: const Icon(Icons.cloud_off_rounded, size: 22),
        label: Text(W.worksOffline[l]),
        style: TextButton.styleFrom(
            foregroundColor: muted, minimumSize: const Size(48, 52), textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
    );
    if (app.journal.isEmpty) {
      return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Buddy(size: 190),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(W.emptyJournal[l], textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: muted)),
        ),
        const SizedBox(height: 12),
        offline,
      ]);
    }
    final n = app.journal.length;
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.paddingOf(context).bottom),
      itemCount: n + 1,
      itemBuilder: (_, i) => i == n
          ? offline
          // Each card lies over the lower edge of the one before it.
          : SizedBox(
              key: ValueKey(app.journal[i].id),
              height: i == n - 1 ? 156 : 112,
              child: OverflowBox(
                alignment: Alignment.topCenter,
                minHeight: 148,
                maxHeight: 148,
                child: _WordCard(app: app, brain: widget.brain, entry: app.journal[i], color: Hue.all[(n - i) % Hue.all.length]),
              ),
            ),
    );
  }
}

class _WordCard extends StatelessWidget {
  const _WordCard({required this.app, required this.brain, required this.entry, required this.color});
  final AppState app;
  final Brain brain;
  final Entry entry;
  final Color color;

  @override
  Widget build(BuildContext context) => Press(
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.of(context, rootNavigator: true)
              .push(growRoute<void>(context, WordScreen(app: app, brain: brain, entry: entry, color: color), radius: 32));
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 18, 0),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [BoxShadow(color: Color(0x1F12302C), blurRadius: 16, offset: Offset(0, -4))],
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  height: 46,
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(entry.name, style: heavy(32, height: 1.25))),
                ),
                if (entry.label.toLowerCase() != entry.name.toLowerCase())
                  Text(entry.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink)),
              ]),
            ),
            const SizedBox(width: 12),
            ClipRRect(borderRadius: BorderRadius.circular(20), child: PhotoOf(app, entry, 74)),
          ]),
        ),
      );
}

/// The photo of a word, or a quiet box when it is gone.
class PhotoOf extends StatelessWidget {
  const PhotoOf(this.app, this.entry, this.size, {super.key});
  final AppState app;
  final Entry entry;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final none = Container(width: size, height: size, color: const Color(0x40FFFFFF), child: const Icon(Icons.image_rounded, color: ink));
    final f = app.photoOf(entry);
    if (f == null) return none;
    return Image.file(f,
        width: size, height: size, fit: BoxFit.cover, cacheWidth: size == null ? null : 240, errorBuilder: (_, _, _) => none);
  }
}
