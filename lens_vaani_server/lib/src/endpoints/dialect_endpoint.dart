import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'rules.dart';

/// Words for the same object that differ from one district to the next.
class DialectEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The local words for an object, most votes first.
  Future<List<DialectView>> list(
    Session session,
    String label,
    String lang,
  ) async {
    final words = await DialectWord.db.find(
      session,
      where: (t) =>
          t.label.equals(clean(label, 'object', 60).toLowerCase()) &
          t.lang.equals(cleanLang(lang)),
      limit: 200,
    );
    if (words.isEmpty) return [];
    final votes = await DialectVote.db.find(
      session,
      where: (t) => t.wordId.inSet({for (final w in words) w.id!}),
    );
    final id = me(session);
    return [
      for (final w in words)
        DialectView(
          id: w.id!,
          word: w.word,
          district: w.district,
          votes: votes.where((v) => v.wordId == w.id).length,
          voted: votes.any((v) => v.wordId == w.id && v.voterId == id),
        ),
    ]..sort((a, b) => b.votes.compareTo(a.votes));
  }

  /// Adds a word, with its author's vote.
  Future<void> add(
    Session session,
    String label,
    String lang,
    String word,
    String district,
  ) async {
    final entry = DialectWord(
      ownerId: me(session),
      label: clean(label, 'object', 60).toLowerCase(),
      lang: cleanLang(lang),
      word: clean(word, 'word', 60),
      district: clean(district, 'district', 40),
    );
    final old = await DialectWord.db.findFirstRow(
      session,
      where: (t) =>
          t.label.equals(entry.label) &
          t.lang.equals(entry.lang) &
          t.word.equals(entry.word) &
          t.district.equals(entry.district),
    );
    final saved = old ?? await DialectWord.db.insertRow(session, entry);
    await vote(session, saved.id!);
  }

  /// One vote for each person and word.
  Future<void> vote(Session session, int wordId) async {
    final id = me(session);
    if (await DialectWord.db.findById(session, wordId) == null) {
      throw BadInput(message: 'That word is gone.');
    }
    final old = await DialectVote.db.findFirstRow(
      session,
      where: (t) => t.wordId.equals(wordId) & t.voterId.equals(id),
    );
    if (old != null) return;
    await DialectVote.db.insertRow(
      session,
      DialectVote(wordId: wordId, voterId: id),
    );
  }
}
