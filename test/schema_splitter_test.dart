import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tailorpro/data/db/schema_splitter.dart';

int count(List<String> l, String prefix) => l.where((s) => s.toUpperCase().startsWith(prefix)).length;

void main() {
  test('schema.sql splits into the expected statements', () {
    final sql = File('assets/db/schema.sql').readAsStringSync();
    final st = splitSqlStatements(sql);
    expect(st.length, 36);
    expect(count(st, 'CREATE TABLE'), 11);
    expect(count(st, 'CREATE INDEX'), 14);
    expect(count(st, 'CREATE TRIGGER'), 7);
    expect(count(st, 'CREATE VIEW'), 2);
    for (final s in st.where((s) => s.toUpperCase().startsWith('CREATE TRIGGER'))) {
      expect(s.trimRight().endsWith(';'), isTrue);
    }
  });

  test('plain SQLite header detection', () {
    expect(looksLikePlainSqlite('SQLite format 3\u0000'.codeUnits), isTrue);
    expect(looksLikePlainSqlite(List<int>.filled(16, 7)), isFalse);
    expect(looksLikePlainSqlite(const [1, 2]), isFalse);
  });
}
