import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'ai/gemma_response.dart';
import 'app_state.dart';
import 'brain.dart';
import 'buddy.dart';
import 'demo_camera.dart';
import 'dialect_sheet.dart';
import 'lens_camera.dart';
import 'link.dart';
import 'phone_brain.dart';
import 'ui.dart';
import 'words.dart';

const _text = {
  Lang.en: (
    hint: 'Tap something to find out what it is',
    looking: 'Looking…',
    hold: 'Hold to ask a question',
    listening: 'Listening…',
    thinking: 'Let me think…',
    failed: 'That didn’t work. Tap to try again.',
  ),
  Lang.te: (
    hint: 'అది ఏమిటో తెలుసుకోవడానికి తాకండి',
    looking: 'చూస్తున్నాను…',
    hold: 'అడగడానికి నొక్కి పట్టుకోండి',
    listening: 'వింటున్నాను…',
    thinking: 'ఆలోచిస్తున్నాను…',
    failed: 'కుదరలేదు. మళ్లీ ప్రయత్నించండి.',
  ),
  Lang.hi: (
    hint: 'किसी चीज़ को छूकर जानें कि वह क्या है',
    looking: 'देख रहा हूँ…',
    hold: 'पूछने के लिए दबाकर रखें',
    listening: 'सुन रहा हूँ…',
    thinking: 'सोच रहा हूँ…',
    failed: 'नहीं हो पाया। फिर कोशिश करें।',
  ),
  Lang.ta: (
    hint: 'அது என்ன என்று அறியத் தொடுங்கள்',
    looking: 'பார்க்கிறேன்…',
    hold: 'கேட்க அழுத்திப் பிடியுங்கள்',
    listening: 'கேட்கிறேன்…',
    thinking: 'யோசிக்கிறேன்…',
    failed: 'முடியவில்லை. மீண்டும் முயலுங்கள்.',
  ),
};

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.brain, required this.app});
  final Brain brain;
  final AppState app;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with SingleTickerProviderStateMixin {
  /// How far the answer panel is open, 0 to 1. It runs on a spring, so it can
  /// be grabbed and turned around at any moment.
  late final _open = AnimationController.unbounded(vsync: this, value: 0);

  final _scroll = ScrollController();
  final _questionCtrl = TextEditingController();

  BuddyMood _mood = BuddyMood.idle;
  Lang get _lang => widget.app.lang;
  final _camera = GlobalKey<LensCameraState>();
  bool _cameraReady = false;
  Entry? _entry;
  bool _sharing = false;
  bool _aiThinking = false;

  /// Why the last try failed, when there is something better to say.
  String? _why;
  Shot? _shot;
  Rect? _box;
  Found? _found;
  String _question = '', _answer = '';
  bool _failed = false, _holding = false, _taking = false;

  /// Goes up when something new starts, so late replies are ignored.
  int _run = 0;

  Brain get _brain => widget.brain;

  @override
  void dispose() {
    _run++;
    _brain.cancelAi();
    _brain.stop();
    _open.dispose();
    _scroll.dispose();
    _questionCtrl.dispose();
    super.dispose();
  }

  /// A tap on the live camera: photo first, then the same scan as the shelf.
  Future<void> _snap(Offset at, Size s) async {
    final camera = _camera.currentState;
    if (camera == null || !_cameraReady || _taking) return;
    _taking = true;
    final run = ++_run, side = s.width * .56;
    final box = Rect.fromCenter(center: at, width: side, height: side);
    HapticFeedback.selectionClick();
    _slide(0);
    setState(() {
      _box = box;
      _failed = false;
      _mood = BuddyMood.scanning;
    });
    try {
      final photo = await camera.photoAround(at);
      if (!mounted || run != _run) return;
      if (photo == null) throw NotSure();
      await _scan(Shot(jpeg: photo, id: Link.newId()), box);
    } catch (e) {
      _fail(run, e);
    } finally {
      _taking = false;
    }
  }

  Future<void> _share() async {
    final entry = _entry;
    if (entry == null || _sharing) return;
    if (!widget.app.link.joined) {
      say(context, W.joinFirst[_lang]);
      return;
    }
    setState(() => _sharing = true);
    try {
      await widget.app.share(entry);
    } catch (e) {
      debugPrint('Share: $e');
      if (mounted) say(context, W.failed[_lang]);
    }
    if (mounted) setState(() => _sharing = false);
  }

  void _slide(double to, [double velocity = 0]) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _open.value = to;
      return;
    }
    _open.animateWith(SpringSimulation(
        SpringDescription.withDampingRatio(mass: 1, stiffness: 260, ratio: .78), _open.value, to, velocity));
  }

  /// Brings a new question or answer into view.
  void _showLatest() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
      });

  Future<void> _scan(Shot shot, Rect box) async {
    final run = ++_run;
    HapticFeedback.selectionClick();
    _slide(0);
    _brain.resetConversation();
    setState(() {
      _shot = shot;
      _box = box;
      _failed = false;
      _aiThinking = false;
      _entry = null;
      _question = _answer = '';
      _mood = BuddyMood.scanning;
    });
    try {
      await _brain.cancelAi();
      await _brain.stop();
      final found = await _brain.identify(shot, _lang);
      if (!mounted || run != _run) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _found = found;
        _mood = BuddyMood.found;
      });
      _slide(1);
      if (shot.id != null) {
        final entry = await widget.app.keep(shot.id!, found, shot.jpeg!);
        if (!mounted || run != _run) return;
        setState(() => _entry = entry);
      }

      final brain = _brain;
      if (brain is PhoneBrain && (brain.gemma?.isModelInstalled ?? false)) {
        setState(() {
          _aiThinking = true;
          _mood = BuddyMood.thinking;
        });
        final enriched = await brain.enrichWithAi(found, _lang);
        if (!mounted || run != _run) return;
        setState(() => _aiThinking = false);
        if (enriched != null) {
          setState(() => _found = enriched);
          if (shot.id != null) {
            final updated = await widget.app.keep(shot.id!, enriched, shot.jpeg!);
            if (!mounted || run != _run) return;
            setState(() => _entry = updated);
          }
        }
      }

      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted || run != _run) return;
      final active = _found ?? found;
      setState(() => _mood = BuddyMood.talking);
      await _brain.speak([active.name, if (active.about.isNotEmpty) active.about].join('. '), _lang);
      if (mounted && run == _run) setState(() => _mood = BuddyMood.idle);
    } catch (e) {
      if (mounted && run == _run) setState(() => _aiThinking = false);
      _fail(run, e);
    }
  }

  Future<void> _regenerateAi() async {
    final found = _found;
    final shot = _shot;
    final brain = _brain;
    if (found == null || shot == null || brain is! PhoneBrain || _aiThinking) return;
    final run = ++_run;
    setState(() {
      _aiThinking = true;
      _mood = BuddyMood.thinking;
    });
    try {
      await brain.stop();
      final enriched = await brain.enrichWithAi(found, _lang, forceRefresh: true);
      if (!mounted || run != _run) return;
      setState(() => _aiThinking = false);
      if (enriched != null) {
        setState(() => _found = enriched);
        if (shot.id != null && shot.jpeg != null) {
          final updated = await widget.app.keep(shot.id!, enriched, shot.jpeg!);
          if (!mounted || run != _run) return;
          setState(() => _entry = updated);
        }
        setState(() => _mood = BuddyMood.talking);
        await _brain.speak([enriched.name, if (enriched.about.isNotEmpty) enriched.about].join('. '), _lang);
      }
      if (mounted && run == _run) setState(() => _mood = BuddyMood.idle);
    } catch (e) {
      if (mounted && run == _run) setState(() => _aiThinking = false);
      _fail(run, e);
    }
  }

  Future<void> _askText(String raw) async {
    final q = raw.trim();
    if (q.isEmpty || _shot == null || _found == null) return;
    FocusScope.of(context).unfocus();
    _questionCtrl.clear();
    final run = ++_run;
    final shot = _shot!;
    setState(() {
      _failed = false;
      _question = q;
      _answer = '';
      _mood = BuddyMood.thinking;
    });
    _showLatest();
    try {
      await _brain.cancelAi();
      await _brain.stop();
      final answer = await _brain.answer(shot, q, _lang, _found!);
      if (!mounted || run != _run) return;
      setState(() {
        _answer = answer;
        _mood = BuddyMood.talking;
      });
      _showLatest();
      await _brain.speak(answer, _lang);
      if (mounted && run == _run) setState(() => _mood = BuddyMood.idle);
    } catch (e) {
      _fail(run, e);
    }
  }

  Future<void> _listen() async {
    if (_holding || _shot == null) return;
    final run = ++_run;
    _holding = true;
    HapticFeedback.lightImpact();
    setState(() {
      _failed = false;
      _question = _answer = '';
      _mood = BuddyMood.listening;
    });
    try {
      await _brain.stop();
      if (run == _run) await _brain.startListening(_lang);
    } catch (e) {
      _fail(run, e);
    }
  }

  Future<void> _ask() async {
    if (!_holding) return;
    _holding = false;
    final run = _run, shot = _shot!;
    if (_mood != BuddyMood.listening) return;
    try {
      // A quick tap still listens for a moment.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (run != _run) return;
      final said = await _brain.stopListening();
      if (!mounted || run != _run) return;
      if (said.trim().isEmpty) {
        setState(() => _mood = BuddyMood.idle);
        return;
      }
      setState(() {
        _question = said;
        _mood = BuddyMood.thinking;
      });
      _showLatest();
      final answer = await _brain.answer(shot, said, _lang, _found!);
      if (!mounted || run != _run) return;
      setState(() {
        _answer = answer;
        _mood = BuddyMood.talking;
      });
      _showLatest();
      await _brain.speak(answer, _lang);
      if (mounted && run == _run) setState(() => _mood = BuddyMood.idle);
    } catch (e) {
      _fail(run, e);
    }
  }

  void _fail(int run, Object why) {
    if (!mounted || run != _run) return;
    debugPrint('Scan: $why');
    setState(() {
      _why = why is NotSure
          ? W.notSure[_lang]
          : why is NoMicrophone
              ? W.noMic[_lang]
              : null;
      _failed = true;
      _mood = BuddyMood.idle;
    });
  }

  void _close([double velocity = 0]) {
    _run++;
    _holding = false;
    _aiThinking = false;
    _brain.cancelAi();
    _brain.resetConversation();
    _brain.stop();
    _slide(0, velocity);
    setState(() {
      _box = null;
      _failed = false;
      _mood = BuddyMood.idle;
    });
  }

  void _setLang(Lang lang) {
    if (lang == _lang) return;
    setState(() => widget.app.setLang(lang));
    // Say it again in the new language.
    if (_shot != null && _box != null) {
      _scan(_shot!, _box!);
    } else {
      _checkVoice();
    }
  }

  /// Says so early when the phone cannot speak the chosen language.
  Future<void> _checkVoice() async {
    final brain = _brain;
    if (brain is PhoneBrain && !await brain.hasVoice(_lang) && mounted) say(context, W.noVoice[_lang]);
  }

  @override
  Widget build(BuildContext context) {
    final t = _text[_lang]!;
    return Scaffold(
      backgroundColor: const Color(0xFF17433D),
      body: LayoutBuilder(builder: (context, size) {
        final s = size.biggest;
        final safe = MediaQuery.paddingOf(context);
        final low = 92 + safe.bottom;
        final high = (s.height * .45).clamp(320.0, 440.0) + safe.bottom;
        final frame = Rect.fromLTWH(28, safe.top + 84, s.width - 56, s.height * .41 - safe.top - 54);
        final box = _box;
        return Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              onTapUp: (d) {
                if (widget.app.cameraOn) {
                  _snap(d.localPosition, s);
                  return;
                }
                final id = DemoCamera.hit(d.localPosition, s);
                if (id != null) {
                  _scan(Shot(demoId: id), DemoCamera.boxOf(id, s).inflate(14));
                } else if (_box != null) {
                  _close();
                }
              },
              child: widget.app.cameraOn
                  ? LensCamera(
                      key: _camera,
                      onReady: () => _cameraReady = true,
                      onDenied: () {
                        widget.app.setCamera(false);
                        setState(() => _cameraReady = false);
                        say(context, W.cameraOff[_lang]);
                      },
                    )
                  : const DemoCamera(),
            ),
          ),
          IgnorePointer(child: _Viewfinder(rect: box ?? frame, locked: box != null)),
          Positioned(
            top: safe.top + 12,
            left: 20,
            right: 16,
            child: Row(children: [
              const Expanded(
                child: Text('Lens Vaani',
                    style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.3)),
              ),
              LangPicker(_lang, _setLang),
            ]),
          ),
          if (!widget.app.cameraOn && box == null)
            Positioned(
              top: safe.top + 84 + frame.height + 16,
              left: 24,
              right: 24,
              child: Center(
                child: BigButton(W.useCamera[_lang], icon: Icons.photo_camera_rounded, onTap: () {
                  _close();
                  widget.app.setCamera(true);
                }),
              ),
            ),
          AnimatedBuilder(
            animation: _open,
            builder: (context, _) {
              final v = _open.value, shown = v.clamp(0.0, 1.0);
              final height = low + (high - low) * v;
              final buddy = 186 - 56 * shown;
              // Steps aside, so he never hides what you scanned.
              final middle = (s.width - buddy) / 2;
              final side = (box?.center.dx ?? 0) > s.width * .6 ? 12.0 : s.width - buddy - 12;
              return Stack(children: [
                // The panel runs past the screen's bottom, so a springy
                // overshoot never shows a gap.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -60,
                  height: height + 60,
                  child: GestureDetector(
                    onVerticalDragUpdate: (d) {
                      if (_found == null || _box == null || _mood == BuddyMood.scanning) return;
                      _open.value = (_open.value - d.delta.dy / (high - low)).clamp(0.0, 1.08);
                    },
                    onVerticalDragEnd: (d) {
                      if (_found == null || _box == null || _mood == BuddyMood.scanning) return;
                      final speed = -d.velocity.pixelsPerSecond.dy / (high - low);
                      // Judge by where the flick is heading.
                      _open.value + speed * .2 < .55 ? _close(speed) : _slide(1, speed);
                    },
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: paper,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                        boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 30, offset: Offset(0, -6))],
                      ),
                      child: Stack(children: [
                        if (shown < .6)
                          Positioned(
                            top: 0,
                            left: 24,
                            right: 24,
                            height: 92,
                            child: Opacity(
                              opacity: 1 - shown / .6,
                              child: Center(
                                child: _Swap(
                                  _failed ? _why ?? t.failed : (_mood == BuddyMood.scanning ? t.looking : t.hint),
                                  style: TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w600, color: colors.ink),
                                ),
                              ),
                            ),
                          ),
                        if (shown > .05 && _found != null)
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: high,
                            child: Opacity(opacity: ((shown - .3) / .7).clamp(0, 1), child: _answerPanel(t, safe.bottom)),
                          ),
                      ]),
                    ),
                  ),
                ),
                // He stands on the panel's edge and rides it up and down.
                Positioned(
                  bottom: height - buddy * .1,
                  left: middle + (side - middle) * shown,
                  child: Buddy(
                    mood: _mood,
                    size: buddy,
                    colors: colors,
                    lookAt: box == null || _mood != BuddyMood.scanning
                        ? null
                        : Offset((box.center.dx - s.width / 2) / (s.width / 2), -.8),
                  ),
                ),
              ]);
            },
          ),
        ]);
      }),
    );
  }

  Widget _answerPanel(
      ({String failed, String hint, String hold, String listening, String looking, String thinking}) t, double bottom) {
    final found = _found!;
    final listening = _mood == BuddyMood.listening;
    final hasGemma = _brain is PhoneBrain && ((_brain as PhoneBrain).gemma?.isModelInstalled ?? false);
    final sourceLabel = switch (found.source) {
      AiResponseSource.gemmaLive => 'Generated locally by Gemma 3',
      AiResponseSource.gemmaCached => 'Saved offline AI response',
      AiResponseSource.builtinFallback => 'Built-in explanation',
    };
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 26, 24, 14 + bottom),
      child: Column(children: [
        // Outside the scrolling part, so the panel can be pulled down by it.
        SizedBox(
          width: double.infinity,
          child: Text(found.name,
              style: TextStyle(fontSize: 28, height: 1.25, fontWeight: FontWeight.w800, letterSpacing: -.4, color: colors.ink)),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text(sourceLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: muted)),
                if (_aiThinking) ...[
                  const SizedBox(width: 8),
                  const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: () {
                      _run++;
                      _brain.cancelAi();
                      setState(() {
                        _aiThinking = false;
                        _mood = BuddyMood.idle;
                      });
                    },
                    style: TextButton.styleFrom(minimumSize: Size.zero, padding: const EdgeInsets.symmetric(horizontal: 6)),
                    child: const Text('Stop', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ]),
              const SizedBox(height: 4),
              if (found.about.isNotEmpty)
                Text(found.about, style: const TextStyle(fontSize: 17, height: 1.45, color: muted)),
              if (found.use.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('Use: ${found.use}', style: TextStyle(fontSize: 15, height: 1.4, color: colors.ink)),
              ],
              if (found.fact.isNotEmpty && found.source != AiResponseSource.builtinFallback) ...[
                const SizedBox(height: 6),
                Text('Fact: ${found.fact}', style: const TextStyle(fontSize: 15, height: 1.4, color: muted)),
              ],
              if (_entry != null || hasGemma) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 10, runSpacing: 8, children: [
                  if (_entry != null) ...[
                    _Chip(
                      _entry!.shared ? W.shared[_lang] : W.share[_lang],
                      _entry!.shared ? Icons.check_rounded : Icons.send_rounded,
                      _entry!.shared || _sharing ? null : _share,
                    ),
                    _Chip(W.localWords[_lang], Icons.forum_rounded,
                        () => showDialects(context, widget.app, _entry!.label, _entry!.name)),
                  ],
                  if (hasGemma && !_aiThinking)
                    _Chip('Generate Again', Icons.auto_awesome_rounded, _regenerateAi),
                ]),
              ],
              if (_question.isNotEmpty) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(20)),
                    child: Text(_question, style: TextStyle(fontSize: 16, height: 1.4, color: colors.ink)),
                  ),
                ),
              ],
              if (_answer.isNotEmpty) ...[
                const SizedBox(height: 12),
                _Words(_answer,
                    key: ValueKey('$_run$_answer'),
                    style: TextStyle(fontSize: 18, height: 1.45, fontWeight: FontWeight.w600, color: colors.ink)),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _questionCtrl,
              textInputAction: TextInputAction.send,
              onSubmitted: _askText,
              decoration: InputDecoration(
                hintText: 'Type a question…',
                isDense: true,
                filled: true,
                fillColor: soft,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: () => _askText(_questionCtrl.text),
            icon: const Icon(Icons.send_rounded, size: 20),
            style: IconButton.styleFrom(backgroundColor: colors.ink, foregroundColor: Colors.white),
          ),
          const SizedBox(width: 8),
          _MicButton(on: listening, label: t.hold, onDown: _listen, onUp: _ask),
        ]),
        const SizedBox(height: 10),
        _Swap(
          _failed
              ? _why ?? t.failed
              : listening
                  ? t.listening
                  : _mood == BuddyMood.thinking
                      ? t.thinking
                      : t.hold,
          style: const TextStyle(fontSize: 15, height: 1.3, fontWeight: FontWeight.w600, color: muted),
        ),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.icon, this.onTap);
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: TextButton.styleFrom(
          backgroundColor: soft,
          foregroundColor: colors.ink,
          disabledForegroundColor: muted,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      );
}

/// Text that fades to its next line.
class _Swap extends StatelessWidget {
  const _Swap(this.text, {required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: Text(text, key: ValueKey(text), textAlign: TextAlign.center, style: style),
      );
}

/// An answer that arrives word by word, at about speaking speed.
class _Words extends StatelessWidget {
  const _Words(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final words = text.split(' ');
    if (MediaQuery.disableAnimationsOf(context)) return Text(text, style: style);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: TweenAnimationBuilder(
        tween: Tween(begin: 0.0, end: words.length + 2.0),
        duration: Duration(milliseconds: words.length * 170),
        builder: (context, at, _) => Text.rich(TextSpan(children: [
          for (final (i, w) in words.indexed)
            TextSpan(
                text: i == words.length - 1 ? w : '$w ',
                style: TextStyle(color: style.color!.withValues(alpha: ((at - i) / 2).clamp(0, 1)))),
        ], style: style)),
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({required this.on, required this.label, required this.onDown, required this.onUp});
  final bool on;
  final String label;
  final VoidCallback onDown, onUp;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        onTap: () {
          onDown();
          onUp();
        },
        child: Listener(
          onPointerDown: (_) => onDown(),
          onPointerUp: (_) => onUp(),
          onPointerCancel: (_) => onUp(),
          child: AnimatedScale(
            scale: on ? 1.14 : 1,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? colors.body : colors.ink,
                boxShadow: [BoxShadow(color: colors.body.withValues(alpha: on ? .35 : 0), spreadRadius: on ? 12 : 0)],
              ),
              child: Icon(Icons.mic_rounded, color: on ? colors.ink : Colors.white, size: 32),
            ),
          ),
        ),
      );
}

/// Four corners that jump from the whole view onto the thing you tapped.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder({required this.rect, required this.locked});
  final Rect rect;
  final bool locked;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<Rect?>(
        tween: RectTween(end: rect),
        duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 460),
        curve: Curves.easeOutBack,
        builder: (_, r, _) => CustomPaint(size: Size.infinite, painter: _Corners(r!, locked)),
      );
}

class _Corners extends CustomPainter {
  _Corners(this.r, this.locked);
  final Rect r;
  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = locked ? 5 : 3.5
      ..strokeCap = StrokeCap.round
      ..color = locked ? colors.spark : Colors.white.withValues(alpha: .75);
    const l = 14.0, c = 16.0;
    for (final (x, y, dx, dy) in [
      (r.left, r.top, 1, 1),
      (r.right, r.top, -1, 1),
      (r.left, r.bottom, 1, -1),
      (r.right, r.bottom, -1, -1)
    ]) {
      canvas.drawPath(
          Path()
            ..moveTo(x, y + dy * (c + l))
            ..lineTo(x, y + dy * c)
            ..quadraticBezierTo(x, y, x + dx * c, y)
            ..lineTo(x + dx * (c + l), y),
          p);
    }
  }

  @override
  bool shouldRepaint(_Corners old) => old.r != r || old.locked != locked;
}
