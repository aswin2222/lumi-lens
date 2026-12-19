/// Minimal, fast-prefill prompts tuned for Gemma 3 270M IT & Gemma 3 1B IT.
class GemmaPrompts {
  const GemmaPrompts._();

  static const objectSystemInstruction =
      'You are Vaani. Explain everyday objects in simple English. '
      'Output only valid JSON with keys "description", "use", "fact". '
      'One short sentence per key. Do not invent facts.';

  static String objectUserPrompt(String englishLabel) =>
      'Object: $englishLabel\n'
      'Return JSON: {"description":"...","use":"...","fact":"..."}';

  static String objectPlainFallbackPrompt(String englishLabel) =>
      'In 2 short simple sentences, explain what "$englishLabel" is and its common use.';

  static const qaSystemInstruction =
      'You are Vaani. Answer the user\'s question about the object in 1 or 2 '
      'simple, accurate English sentences. Be concise.';

  static String qaUserPrompt({
    required String objectLabel,
    String description = '',
    String use = '',
    String fact = '',
    List<({String question, String answer})> history = const [],
    required String question,
  }) {
    final buf = StringBuffer()..writeln('Object: $objectLabel');
    if (description.isNotEmpty) buf.writeln('Info: $description');
    if (use.isNotEmpty) buf.writeln('Use: $use');
    if (fact.isNotEmpty && description.isEmpty) buf.writeln('Fact: $fact');
    // Keep at most 1 recent turn for fast prefill on 270M/1B models.
    if (history.isNotEmpty) {
      final last = history.last;
      buf.writeln('Prev Q: ${last.question}');
      buf.writeln('Prev A: ${last.answer}');
    }
    buf.writeln('Q: $question');
    buf.write('A:');
    return buf.toString();
  }
}
