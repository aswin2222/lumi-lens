import 'package:flutter/material.dart';

import 'ai/gemma_service.dart';
import 'ai/gemma_status.dart';
import 'ai/offline_ai_screen.dart';
import 'ai/translation_service.dart';
import 'app_state.dart';
import 'brain.dart';
import 'buddy.dart';
import 'dialect_sheet.dart';
import 'phone_brain.dart';
import 'ui.dart';
import 'words.dart';

/// Everything this person has scanned, kept on the phone.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key, required this.app, required this.brain, this.gemma});
  final AppState app;
  final Brain brain;
  final GemmaService? gemma;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  /// null while unknown.
  bool? _pack, _voice;
  bool _getting = false;

  // Look again after coming back from the phone's voice page.
  late final _back = AppLifecycleListener(onResume: _checkPack);

  AppState get app => widget.app;

  @override
  void initState() {
    super.initState();
    _back;
    _checkPack();
  }

  @override
  void dispose() {
    _back.dispose();
    widget.brain.stop();
    super.dispose();
  }

  Future<void> _checkPack() async {
    final brain = widget.brain, l = app.lang;
    if (brain is! PhoneBrain) return;
    final pack = await brain.hasPack(l), voice = await brain.hasOfflineVoice(l);
    if (mounted && l == app.lang) {
      setState(() {
        _pack = pack;
        _voice = voice;
      });
    }
  }

  Future<void> _getPack() async {
    setState(() => _getting = true);
    var ok = false;
    try {
      ok = await (widget.brain as PhoneBrain).getPack(app.lang);
    } catch (e) {
      debugPrint('Language pack: $e');
    }
    if (!mounted) return;
    setState(() => _getting = false);
    say(context, ok ? W.packsReady[app.lang] : W.failed[app.lang]);
    await _checkPack();
  }

  Future<void> _getVoice() async {
    try {
      await (widget.brain as PhoneBrain).getVoices();
    } catch (e) {
      debugPrint('Voices: $e');
      if (mounted) say(context, W.noVoice[app.lang]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = app.lang;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TopBar(W.journal[l], l, (x) {
            setState(() => _pack = _voice = null);
            app.setLang(x);
            _checkPack();
          }),
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.menu_book_rounded, size: 20, color: muted),
            Text('  ${app.newWords}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(width: 20),
            Icon(Icons.local_fire_department_rounded, size: 22, color: colors.body),
            Text('  ${app.days}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ]),
          if (_pack == false) ...[
            const SizedBox(height: 12),
            BigButton(W.packs[l], icon: _getting ? Icons.hourglass_top_rounded : Icons.download_rounded, quiet: true, onTap: _getting ? null : _getPack),
          ],
          if (_voice == false) ...[
            const SizedBox(height: 12),
            BigButton(W.getVoice[l], icon: Icons.record_voice_over_rounded, quiet: true, onTap: _getVoice),
          ],
          if (widget.gemma != null) ...[
            const SizedBox(height: 12),
            _offlineAiCard(l, widget.gemma!),
          ],
          const SizedBox(height: 12),
          Expanded(
            child: app.journal.isEmpty
                ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Buddy(size: 180),
                    const SizedBox(height: 16),
                    Text(W.emptyJournal[l], textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: muted)),
                  ])
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: app.journal.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _card(app.journal[i]),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _offlineAiCard(Lang l, GemmaService gemma) => ListenableBuilder(
        listenable: gemma,
        builder: (context, _) {
          final slot = gemma.modelManager.slot(gemma.activeModelId);
          final statusText = switch (gemma.state) {
            GemmaLifecycleState.notInstalled =>
              'Not installed (${(slot.spec.expectedSizeBytes / (1024 * 1024)).round()} MB)',
            GemmaLifecycleState.downloading =>
              'Downloading ${(slot.progress * 100).toStringAsFixed(0)}%',
            GemmaLifecycleState.paused =>
              'Paused (${(slot.progress * 100).toStringAsFixed(0)}%)',
            GemmaLifecycleState.verifying => 'Verifying SHA-256…',
            GemmaLifecycleState.registering => 'Registering runtime…',
            GemmaLifecycleState.ready =>
              gemma.verifiedWorking ? W.offlineAiReady[l] : 'Ready (Run Test)',
            GemmaLifecycleState.loading => 'Loading…',
            GemmaLifecycleState.running => 'Running…',
            GemmaLifecycleState.recoverableError => 'Needs attention (Tap to fix)',
          };
          final brain = widget.brain;
          final translation = brain is PhoneBrain
              ? brain.translation
              : OfflineTranslationService();
          return Material(
            color: soft,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => OfflineAiScreen(
                    gemma: gemma,
                    translation: translation,
                    targetLang: PhoneBrain.toSupportedLang(l),
                    hasOfflineVoice: () async =>
                        brain is PhoneBrain && await brain.hasOfflineVoice(l),
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(
                      gemma.verifiedWorking
                          ? Icons.verified_rounded
                          : Icons.auto_awesome_rounded,
                      color: gemma.verifiedWorking ? deep : colors.ink,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${gemma.activeSpec.displayName} • ${gemma.performanceMode.title}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: colors.ink,
                            ),
                          ),
                          Text(
                            '$statusText • ${gemma.activeBackend.label}',
                            style: const TextStyle(fontSize: 13, color: muted),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: muted),
                  ],
                ),
              ),
            ),
          );
        },
      );

  Widget _card(Entry e) => Material(
        key: ValueKey(e.id),
        color: soft,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => widget.brain.speak(e.name, e.lang).catchError((Object _) {}),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(app.photoOf(e)!,
                    width: 84, height: 84, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.square(dimension: 84)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.name, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: colors.ink)),
                  if (e.label != e.name) Text(e.label, style: const TextStyle(fontSize: 16, color: muted)),
                  if (e.shared) const Icon(Icons.cloud_done_rounded, size: 18, color: muted),
                ]),
              ),
              IconButton(
                  tooltip: W.localWords[app.lang],
                  icon: const Icon(Icons.forum_rounded),
                  onPressed: () => showDialects(context, app, e.label, e.name)),
              IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline_rounded), onPressed: () => app.remove(e)),
            ]),
          ),
        ),
      );
}
