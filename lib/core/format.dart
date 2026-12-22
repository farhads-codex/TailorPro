// Formatting helpers: money (whole PKR), lengths (quarter-inches), dates.

String pkr(int v) {
  final neg = v < 0;
  final s = v.abs().toString();
  final b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '${neg ? '-' : ''}Rs ${b.toString()}';
}

/// 42 quarter-inches -> 10½
String inchText(int q) {
  const fr = ['', '¼', '½', '¾'];
  final whole = q ~/ 4;
  return '$whole${fr[q % 4]}';
}

const List<String> _monthsEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];
const List<String> _monthsUr = [
  'جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون', 'جولائی', 'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر'
];
const List<String> _daysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<String> _daysUr = ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'];

String dateText(DateTime d, String lang) {
  final m = lang == 'ur' ? _monthsUr[d.month - 1] : _monthsEn[d.month - 1];
  return '${d.day} $m ${d.year}';
}

String weekdayText(DateTime d, String lang) {
  return lang == 'ur' ? _daysUr[d.weekday - 1] : _daysEn[d.weekday - 1];
}

String ymd(DateTime d) {
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}
