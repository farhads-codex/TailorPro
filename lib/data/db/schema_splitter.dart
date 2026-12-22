/// Splits schema.sql into single statements (the database plugin runs one statement per call).
/// Handles CREATE TRIGGER ... BEGIN ... END; blocks, which contain semicolons inside.
List<String> splitSqlStatements(String sql) {
  final out = <String>[];
  final buf = StringBuffer();
  bool inTrigger = false;
  final endRe = RegExp(r'\bEND\s*;\s*$', caseSensitive: false);
  for (final raw in sql.split('\n')) {
    String line = raw;
    final c = line.indexOf('--');
    if (c >= 0) line = line.substring(0, c);
    if (line.trim().isEmpty) continue;
    buf.writeln(line);
    final t = buf.toString().trim();
    if (!inTrigger && t.toUpperCase().startsWith('CREATE TRIGGER')) inTrigger = true;
    final done = inTrigger ? endRe.hasMatch(t) : t.endsWith(';');
    if (done) {
      out.add(inTrigger ? t : t.substring(0, t.length - 1).trim());
      buf.clear();
      inTrigger = false;
    }
  }
  final rest = buf.toString().trim();
  if (rest.isNotEmpty) out.add(rest);
  return out;
}

/// True when the first bytes are the plain SQLite header "SQLite format 3\0" (i.e. NOT encrypted).
bool looksLikePlainSqlite(List<int> head) {
  const magic = 'SQLite format 3';
  if (head.length < magic.length) return false;
  for (int i = 0; i < magic.length; i++) {
    if (head[i] != magic.codeUnitAt(i)) return false;
  }
  return true;
}
