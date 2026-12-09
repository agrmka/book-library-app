/// Search helpers that let readers type in Devanagari or English letters.
///
/// "gita", "geeta", "गीता" and "Gītā" all reduce to the same key.
library;

const _vowelsIndep = {
  'अ': 'a',
  'आ': 'a',
  'इ': 'i',
  'ई': 'i',
  'उ': 'u',
  'ऊ': 'u',
  'ऋ': 'ri',
  'ए': 'e',
  'ऐ': 'ai',
  'ओ': 'o',
  'औ': 'au',
};
const _matras = {'ा': 'a', 'ि': 'i', 'ी': 'i', 'ु': 'u', 'ू': 'u', 'ृ': 'ri', 'े': 'e', 'ै': 'ai', 'ो': 'o', 'ौ': 'au'};
const _consonants = {
  'क': 'k',
  'ख': 'kh',
  'ग': 'g',
  'घ': 'gh',
  'ङ': 'n',
  'च': 'ch',
  'छ': 'chh',
  'ज': 'j',
  'झ': 'jh',
  'ञ': 'n',
  'ट': 't',
  'ठ': 'th',
  'ड': 'd',
  'ढ': 'dh',
  'ण': 'n',
  'त': 't',
  'थ': 'th',
  'द': 'd',
  'ध': 'dh',
  'न': 'n',
  'प': 'p',
  'फ': 'ph',
  'ब': 'b',
  'भ': 'bh',
  'म': 'm',
  'य': 'y',
  'र': 'r',
  'ल': 'l',
  'व': 'v',
  'श': 'sh',
  'ष': 'sh',
  'स': 's',
  'ह': 'h',
  'ळ': 'l',
  'क़': 'k',
  'ज़': 'z',
  'फ़': 'f',
};
const _virama = '्';

/// Rough Devanagari -> roman letters, good enough for matching.
String devanagariToRoman(String s) {
  final out = StringBuffer();
  final chars = s.runes.map(String.fromCharCode).toList();
  for (var i = 0; i < chars.length; i++) {
    final c = chars[i];
    if (_consonants.containsKey(c)) {
      out.write(_consonants[c]);
      final next = i + 1 < chars.length ? chars[i + 1] : '';
      final isEnd = next.isEmpty || next == ' ';
      // Inherent "a" unless a matra/virama follows; drop it at word end (Hindi style).
      if (!_matras.containsKey(next) && next != _virama && !isEnd && !(next == 'ं' || next == 'ँ' || next == 'ः')) {
        out.write('a');
      } else if (next == 'ं' || next == 'ँ' || next == 'ः') {
        out.write('a');
      }
    } else if (_matras.containsKey(c)) {
      out.write(_matras[c]);
    } else if (_vowelsIndep.containsKey(c)) {
      out.write(_vowelsIndep[c]);
    } else if (c == 'ं' || c == 'ँ') {
      out.write('n');
    } else if (c == 'ः' || c == _virama || c == '़') {
      // skip
    } else {
      out.write(c);
    }
  }
  return out.toString();
}

const _diacritics = {
  'ā': 'a',
  'ī': 'i',
  'ū': 'u',
  'ṛ': 'ri',
  'ṝ': 'ri',
  'ḷ': 'l',
  'ē': 'e',
  'ō': 'o',
  'ṃ': 'm',
  'ṁ': 'm',
  'ḥ': 'h',
  'ṅ': 'n',
  'ñ': 'n',
  'ṭ': 't',
  'ḍ': 'd',
  'ṇ': 'n',
  'ś': 'sh',
  'ṣ': 'sh',
};

/// Reduce any text to a loose comparable key: lower case, roman letters,
/// long vowels folded ("ee"->"i", "oo"->"u"), "w"->"v", no punctuation.
String searchKey(String input) {
  var s = devanagariToRoman(input.toLowerCase());
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    b.write(_diacritics[c] ?? c);
  }
  s = b
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .replaceAll('ee', 'i')
      .replaceAll('oo', 'u')
      .replaceAll('aa', 'a')
      .replaceAll('w', 'v')
      .replaceAll('sh', 's')
      .replaceAll('ph', 'f')
      .replaceAllMapped(RegExp(r'([a-z])h'), (m) => m[1]!) // bh->b, dh->d (loose)
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  // Ignore the short "a" vowel entirely. Hindi often drops it in speech
  // ("tulsidas" vs तुलसीदास = "tulasidasa"), so this makes matching forgiving.
  s = s.replaceAll('a', '');
  return s;
}

/// True if every word typed by the reader appears in the haystack.
bool matchesQuery(String haystack, String query) {
  final q = searchKey(query);
  if (q.isEmpty) return true;
  final h = searchKey(haystack);
  return q.split(' ').every(h.contains);
}
