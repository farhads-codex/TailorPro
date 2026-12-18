// Roman Urdu name normaliser. Port of the tested Python reference in design/verify_schema.py.
// "Ali", "Aly" and "علی" all give the key "ali"; "Mohammed"/"Muhammad" share a consonant skeleton.

const Map<String, String> _urduToRoman = {
  'ا': 'a', 'آ': 'a', 'ب': 'b', 'پ': 'p', 'ت': 't', 'ٹ': 't', 'ث': 's', 'ج': 'j',
  'چ': 'ch', 'ح': 'h', 'خ': 'kh', 'د': 'd', 'ڈ': 'd', 'ذ': 'z', 'ر': 'r', 'ڑ': 'r',
  'ز': 'z', 'ژ': 'zh', 'س': 's', 'ش': 'sh', 'ص': 's', 'ض': 'z', 'ط': 't', 'ظ': 'z',
  'ع': 'a', 'غ': 'gh', 'ف': 'f', 'ق': 'q', 'ک': 'k', 'گ': 'g', 'ل': 'l', 'م': 'm',
  'ن': 'n', 'ں': 'n', 'و': 'u', 'ہ': 'h', 'ھ': 'h', 'ء': '', 'ی': 'i', 'ے': 'e',
  'ئ': 'i', 'ؤ': 'u', 'ۃ': 'h', 'ٰ': 'a',
};

String urduToRoman(String s) {
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final m = _urduToRoman[ch];
    b.write(m ?? ch);
  }
  return b.toString();
}

String nameKey(String input) {
  var s = urduToRoman(input).toLowerCase();
  s = s.replaceAll(RegExp(r'[^a-z ]'), ' ');
  const pairs = <List<String>>[
    ['aa', 'a'],
    ['ee', 'i'],
    ['oo', 'u'],
    ['ou', 'u'],
    ['ck', 'k'],
    ['ph', 'f'],
  ];
  for (final p in pairs) {
    s = s.replaceAll(p[0], p[1]);
  }
  const single = <String, String>{'q': 'k', 'w': 'v', 'y': 'i', 'e': 'i', 'o': 'u'};
  final b = StringBuffer();
  for (final ch in s.split('')) {
    b.write(single[ch] ?? ch);
  }
  s = b.toString();
  s = s.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!); // collapse doubled letters
  return s.split(' ').where((w) => w.isNotEmpty).join(' ');
}

/// consonant skeleton PER WORD, e.g. "mohammad butt" -> "mhmd bt"
String nameSkel(String input) {
  final words = nameKey(input).split(' ').where((w) => w.isNotEmpty);
  return words.map((w) {
    final r = w.replaceAll(RegExp(r'[aiu]'), '');
    return r.isEmpty ? w : r;
  }).join(' ');
}
