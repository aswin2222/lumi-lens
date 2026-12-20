/// Telugu, Hindi and Tamil words in English letters, so a learner can say them.
/// The Indian alphabets lie in Unicode in the same order, so one table is enough.
String romanise(String text) {
  final out = StringBuffer();
  var open = false; // a consonant that still has its own "a"
  var last = 0;
  for (final r in text.runes) {
    final base = r & ~0x7F;
    // Joiners only change how the letters are drawn.
    if (r == 0x200C || r == 0x200D) continue;
    if (base != 0x0900 && base != 0x0C00 && base != 0x0B80) {
      if (open && last != 0x0900) out.write('a');
      open = false;
      out.writeCharCode(r);
      continue;
    }
    last = base;
    final at = r & 0x7F;
    if (_consonants[at] case final c?) {
      if (open) out.write('a');
      out.write(c);
      open = true;
    } else if (_signs[at] case final v?) {
      out.write(v);
      open = false;
    } else if (at == 0x4D) {
      open = false; // no vowel
    } else {
      if (open) out.write('a');
      open = false;
      if (_vowels[at] case final v?) {
        out.write(v);
      } else if (at == 0x01 || at == 0x02) {
        out.write('n');
      } else if (at == 0x03) {
        out.write('h');
      }
    }
  }
  // Hindi does not say the last short "a".
  if (open && last != 0x0900) out.write('a');
  return out.toString();
}

const _vowels = {
  0x05: 'a', 0x06: 'aa', 0x07: 'i', 0x08: 'ee', 0x09: 'u', 0x0A: 'oo', 0x0B: 'ru', 0x0D: 'e', 0x0E: 'e', 0x0F: 'e', 0x10: 'ai', //
  0x11: 'o', 0x12: 'o', 0x13: 'o', 0x14: 'au',
};
const _signs = {
  0x3E: 'aa', 0x3F: 'i', 0x40: 'ee', 0x41: 'u', 0x42: 'oo', 0x43: 'ru', 0x45: 'e', 0x46: 'e', 0x47: 'e', 0x48: 'ai', 0x49: 'o', //
  0x4A: 'o', 0x4B: 'o', 0x4C: 'au',
};
const _consonants = {
  0x15: 'k', 0x16: 'kh', 0x17: 'g', 0x18: 'gh', 0x19: 'n', 0x1A: 'ch', 0x1B: 'chh', 0x1C: 'j', 0x1D: 'jh', 0x1E: 'n', //
  0x1F: 't', 0x20: 'th', 0x21: 'd', 0x22: 'dh', 0x23: 'n', 0x24: 't', 0x25: 'th', 0x26: 'd', 0x27: 'dh', 0x28: 'n', 0x29: 'n',
  0x2A: 'p', 0x2B: 'ph', 0x2C: 'b', 0x2D: 'bh', 0x2E: 'm', 0x2F: 'y', 0x30: 'r', 0x31: 'r', 0x32: 'l', 0x33: 'l', 0x34: 'zh',
  0x35: 'v', 0x36: 'sh', 0x37: 'sh', 0x38: 's', 0x39: 'h',
};
