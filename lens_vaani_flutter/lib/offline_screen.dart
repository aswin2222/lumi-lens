import 'package:flutter/material.dart';

import 'ai/gemma_service.dart';
import 'ai/offline_ai_screen.dart';
import 'ai/translation_service.dart';
import 'app_state.dart';
import 'brain.dart';
import 'buddy.dart';
import 'phone_brain.dart';
import 'ui.dart';
import 'words.dart';

/// What works without internet, in plain words.
class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key, required this.app, required this.brain, this.gemma});
  final AppState app;
  final Brain brain;
  final GemmaService? gemma;

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  /// Null while unknown.
  bool? _words, _voice;
  bool _getting = false;

  // Look again after coming back from the phone's voice page.
  late final _back = AppLifecycleListener(onResume: _check);

  Lang get _l => widget.app.lang;

  @override
  void initState() {
    super.initState();
    _back;
    _check();
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final brain = widget.brain;
    if (brain is! PhoneBrain) return;
    final words = await brain.hasPack(_l), voice = await brain.hasOfflineVoice(_l);
    if (mounted) {
      setState(() {
        _words = words;
        _voice = voice;
      });
    }
  }

  Future<void> _getWords() async {
    setState(() => _getting = true);
    var ok = false;
    try {
      ok = await (widget.brain as PhoneBrain).getPack(_l);
    } catch (e) {
      debugPrint('Language pack: $e');
    }
    if (!mounted) return;
    setState(() => _getting = false);
    say(context, ok ? W.packsReady[_l] : W.failed[_l]);
    await _check();
  }

  Future<void> _getVoice() async {
    try {
      await (widget.brain as PhoneBrain).getVoices();
    } catch (e) {
      debugPrint('Voices: $e');
      if (mounted) say(context, W.noVoice[_l]);
    }
  }

  void _developers() {
    final brain = widget.brain;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => OfflineAiScreen(
        gemma: widget.gemma!,
        translation: brain is PhoneBrain ? brain.translation : OfflineTranslationService(),
        targetLang: PhoneBrain.toSupportedLang(_l),
        hasOfflineVoice: () async => brain is PhoneBrain && await brain.hasOfflineVoice(_l),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = _l, gemma = widget.gemma;
    return Scaffold(
      backgroundColor: paper,
      body: SafeArea(
        child: Column(children: [
          const BackBar(''),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), children: [
              const Center(child: Buddy(size: 200, mood: BuddyMood.found)),
              const SizedBox(height: 8),
              Text(W.noInternet[l], textAlign: TextAlign.center, style: heavy(32, height: 1.15)),
              const SizedBox(height: 10),
              Text(W.onYourPhone[l], textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: muted)),
              const SizedBox(height: 18),
              if (gemma != null)
                ListenableBuilder(
                  listenable: gemma,
                  builder: (_, _) => _line(W.lumiAnswers[l], gemma.isModelInstalled, _developers),
                ),
              _line('${l.label} ${W.wordsPack[l]}', _words, _getWords, busy: _getting),
              _line('${l.label} ${W.voicePack[l]}', _voice, _getVoice),
              if (gemma != null) ...[
                const Divider(height: 1, color: Color(0x1A12302C)),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: 64,
                  title: Text(W.developers[l], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: muted)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: muted),
                  onTap: _developers,
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _line(String t, bool? have, VoidCallback get, {bool busy = false}) => Container(
        constraints: const BoxConstraints(minHeight: 68),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0x1A12302C)))),
        child: Row(children: [
          Expanded(child: Text(t, style: heavy(18))),
          if (busy)
            const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 3, color: okGreen))
          else if (have == true)
            Icon(Icons.check_circle_rounded, size: 32, color: okGreen, semanticLabel: W.ready[_l])
          else if (have == false)
            Press(
              label: '${W.getIt[_l]}: $t',
              onTap: get,
              child: Container(
                height: 48,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(color: Hue.orange, borderRadius: BorderRadius.circular(24)),
                child: Text(W.getIt[_l], style: heavy(16)),
              ),
            ),
        ]),
      );
}
