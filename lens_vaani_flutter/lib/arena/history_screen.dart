import 'package:flutter/material.dart';

import '../app_state.dart';
import '../brain.dart';
import '../buddy.dart';
import '../coach.dart';
import '../figure.dart';
import '../ui.dart';
import '../words.dart';
import 'records.dart';
import 'result_view.dart';

String dayText(DateTime t, DateTime now, Lang l) {
  final days = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
  final date = switch (days) {
    0 => W.today[l],
    1 => W.yesterday[l],
    _ => '${t.day}/${t.month}/${t.year}',
  };
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$date, $h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// Every challenge on this phone, newest first.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.app});
  final AppState app;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Exercise? _exercise;
  DateTime? _day;

  Future<void> _pickDay() async {
    if (_day != null) return setState(() => _day = null);
    final now = DateTime.now(), all = widget.app.records.all;
    final first = all.isEmpty ? now : all.last.at;
    final d = await showDatePicker(context: context, firstDate: DateTime(first.year, first.month, first.day), lastDate: now);
    if (d != null && mounted) setState(() => _day = d);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.app.lang, records = widget.app.records;
    return Scaffold(
      backgroundColor: paper,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: records,
          builder: (context, _) {
            final kinds = {for (final c in records.all) c.exercise};
            final list = [
              for (final c in records.all)
                if ((_exercise == null || c.exercise == _exercise) && (_day == null || DateUtils.isSameDay(c.at, _day))) c
            ];
            return Column(children: [
              BackBar(W.history[l]),
              SizedBox(
                height: 60,
                child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6), children: [
                  _chip(W.all[l], _exercise == null, () => setState(() => _exercise = null)),
                  for (final e in Exercise.values)
                    if (kinds.contains(e)) _chip(exerciseName(e, l), _exercise == e, () => setState(() => _exercise = e)),
                  _chip(_day == null ? W.anyDate[l] : '${_day!.day}/${_day!.month}/${_day!.year}', _day != null, _pickDay,
                      icon: _day == null ? Icons.calendar_month_rounded : Icons.close_rounded),
                ]),
              ),
              Expanded(
                child: list.isEmpty
                    ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Buddy(size: 180),
                        const SizedBox(height: 16),
                        Text(W.emptyHistory[l], style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: muted)),
                      ])
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _Card(list[i], l, widget.app.playerId),
                      ),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _chip(String t, bool on, VoidCallback tap, {IconData? icon}) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Press(
          selected: on,
          onTap: tap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: on ? ink : soft, borderRadius: BorderRadius.circular(24)),
            child: Row(children: [
              if (icon != null) ...[Icon(icon, size: 20, color: on ? Colors.white : ink), const SizedBox(width: 6)],
              Text(t, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: on ? Colors.white : ink)),
            ]),
          ),
        ),
      );
}

class _Card extends StatelessWidget {
  const _Card(this.c, this.l, this.me);
  final Challenge c;
  final Lang l;
  final String me;

  @override
  Widget build(BuildContext context) {
    final w = c.winners;
    final line = w.isEmpty
        ? W.noPoints[l]
        : w.length > 1
            ? W.draw[l]
            : '${w.single.name} ${W.wonWith[l]} ${w.single.valid}${c.exercise.isHold ? ' ${W.sec[l]}' : ''}';
    return Press(
      onTap: () => Navigator.of(context).push(growRoute<void>(
          context,
          Scaffold(
            body: Builder(builder: (context) => ResultView(challenge: c, lang: l, me: me, onBack: () => Navigator.of(context).pop())),
          ),
          radius: 28)),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: hueOf(c.exercise), borderRadius: BorderRadius.circular(28)),
        child: Row(children: [
          Figure(c.exercise, size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.room, style: heavy(21)),
              Text(line, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ink)),
              Text(dayText(c.at, DateTime.now(), l), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: ink)),
              if (!c.sure) Text(W.notConfirmed[l], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ink)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, size: 30, color: ink),
        ]),
      ),
    );
  }
}

/// Who wins most often, counted from the challenges on this phone.
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final l = app.lang;
    return Scaffold(
      backgroundColor: Hue.sun,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: app.records,
          builder: (context, _) {
            final rows = app.records.board;
            String wins(int n) => '$n ${(n == 1 ? W.winOne : W.winsCount)[l]}';
            return Column(children: [
              BackBar(W.leaderboard[l]),
              Expanded(
                child: rows.isEmpty
                    ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Buddy(size: 180),
                        const SizedBox(height: 16),
                        Text(W.emptyHistory[l], style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: ink)),
                      ])
                    : ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
                        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          for (final (i, h) in const [(1, 130.0), (0, 180.0), (2, 100.0)]) ...[
                            if (i != 1) const SizedBox(width: 12),
                            Expanded(
                              child: i >= rows.length
                                  ? const SizedBox()
                                  : Column(children: [
                                      Avatar(rows[i].name, id: rows[i].pid, size: i == 0 ? 84 : 64),
                                      const SizedBox(height: 8),
                                      Text(rows[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: heavy(18)),
                                      const SizedBox(height: 6),
                                      Container(
                                        height: h,
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(8),
                                        decoration: const BoxDecoration(
                                            color: Color(0x99FFFFFF), borderRadius: BorderRadius.vertical(top: Radius.circular(24), bottom: Radius.circular(10))),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.topCenter,
                                          child: Column(children: [
                                            Text('${i + 1}', style: heavy(44, height: 1.1)),
                                            Text(wins(rows[i].wins), style: heavy(17)),
                                          ]),
                                        ),
                                      ),
                                    ]),
                            ),
                          ],
                        ]),
                        const SizedBox(height: 20),
                        if (rows.length > 3)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
                            child: Column(children: [
                              for (final r in rows.skip(3))
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  child: Row(children: [
                                    Avatar(r.name, id: r.pid, size: 44),
                                    const SizedBox(width: 14),
                                    Expanded(child: Text(r.name, style: heavy(18))),
                                    const SizedBox(width: 8),
                                    Flexible(child: Text(wins(r.wins), textAlign: TextAlign.end, style: heavy(17))),
                                  ]),
                                ),
                            ]),
                          ),
                        const SizedBox(height: 18),
                        Text(W.savedHere[l], textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ink)),
                      ]),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
