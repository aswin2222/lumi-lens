import 'package:flutter/material.dart';

import 'brain.dart';
import 'buddy.dart';

const colors = BuddyColors();
const paper = Color(0xFFFFF9F0), soft = Color(0xFFF4EADB), muted = Color(0xFF56706C), deep = Color(0xFF17433D);

/// The big button used across the app.
class BigButton extends StatelessWidget {
  const BigButton(this.label, {super.key, required this.onTap, this.icon, this.quiet = false});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool quiet;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        onPressed: onTap,
        icon: icon == null ? null : Icon(icon, size: 22),
        label: Text(label, textAlign: TextAlign.center),
        style: FilledButton.styleFrom(
          backgroundColor: quiet ? soft : colors.body,
          foregroundColor: colors.ink,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        ),
      );
}

void say(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(
    content: Text(text, style: const TextStyle(fontSize: 16)),
    behavior: SnackBarBehavior.floating,
    backgroundColor: colors.ink,
  ));

/// A screen title with the language choice beside it.
class TopBar extends StatelessWidget {
  const TopBar(this.title, this.lang, this.onLang, {super.key, this.light = false});
  final String title;
  final Lang lang;
  final ValueChanged<Lang> onLang;
  final bool light;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: light ? Colors.white : colors.ink, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.3)),
        ),
        LangPicker(lang, onLang),
      ]);
}

class LangPicker extends StatelessWidget {
  const LangPicker(this.value, this.onChanged, {super.key});
  final Lang value;
  final ValueChanged<Lang> onChanged;

  @override
  Widget build(BuildContext context) => PopupMenuButton<Lang>(
        initialValue: value,
        onSelected: onChanged,
        tooltip: 'Language',
        color: paper,
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        itemBuilder: (_) => [
          for (final l in Lang.values)
            PopupMenuItem(
                value: l, child: Text(l.label, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: colors.ink))),
        ],
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: const Color(0xCC12302C), borderRadius: BorderRadius.circular(24)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(value.label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(width: 4),
            const Icon(Icons.expand_more_rounded, color: Colors.white, size: 22),
          ]),
        ),
      );
}
