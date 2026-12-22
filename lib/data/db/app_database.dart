import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite_sqlcipher/sqflite.dart';

import 'schema_splitter.dart';

class DbHealth {
  final bool fileExists;
  final bool encryptedOnDisk;
  final int tables;
  final int views;
  final int triggers;
  const DbHealth({required this.fileExists, required this.encryptedOnDisk, required this.tables, required this.views, required this.triggers});
}

/// What the security layer needs from the database (a fake is used in tests).
abstract class DbGateway {
  bool get isOpen;
  Future<void> createNew(String keyHex);
  Future<void> open(String keyHex);
  Future<void> close();
  Future<void> deleteFile();
  Future<DbHealth> health();
}

/// SQLCipher database (AES-256). The key is a 64-character hex string made by the app and kept in the Android Keystore.
class SqlCipherGateway implements DbGateway {
  Database? _db;

  Future<String> _path() async => '${await getDatabasesPath()}/tailorpro.db';

  /// Exposed for later modules (customers, orders ...).
  Database? get database => _db;

  @override
  bool get isOpen => _db != null;

  @override
  Future<void> createNew(String keyHex) async {
    await close();
    await deleteFile();
    final path = await _path();
    final schema = await rootBundle.loadString('assets/db/schema.sql');
    final db = await openDatabase(
      path,
      password: keyHex,
      version: 1,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (d, version) async {
        for (final stmt in splitSqlStatements(schema)) {
          if (stmt.toUpperCase().startsWith('PRAGMA')) continue;
          await d.execute(stmt);
        }
      },
    );
    await db.rawQuery('SELECT count(*) FROM sqlite_master');
    _db = db;
  }

  @override
  Future<void> open(String keyHex) async {
    if (_db != null) return;
    final path = await _path();
    final db = await openDatabase(
      path,
      password: keyHex,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
    );
    // a wrong key only fails on the first read
    await db.rawQuery('SELECT count(*) FROM sqlite_master');
    _db = db;
  }

  @override
  Future<void> close() async {
    final d = _db;
    _db = null;
    if (d != null) await d.close();
  }

  @override
  Future<void> deleteFile() async {
    final path = await _path();
    for (final suffix in const ['', '-journal', '-wal', '-shm']) {
      final f = File('$path$suffix');
      if (await f.exists()) await f.delete();
    }
  }

  @override
  Future<DbHealth> health() async {
    final path = await _path();
    final f = File(path);
    final exists = await f.exists();
    bool plain = false;
    if (exists) {
      final head = <int>[];
      await for (final chunk in f.openRead(0, 16)) {
        head.addAll(chunk);
      }
      plain = looksLikePlainSqlite(head);
    }
    int count(List<Map<String, Object?>> rows) => (rows.first.values.first as int?) ?? 0;
    final d = _db;
    int tables = 0, views = 0, triggers = 0;
    if (d != null) {
      tables = count(await d.rawQuery("SELECT count(*) FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"));
      views = count(await d.rawQuery("SELECT count(*) FROM sqlite_master WHERE type='view'"));
      triggers = count(await d.rawQuery("SELECT count(*) FROM sqlite_master WHERE type='trigger'"));
    }
    return DbHealth(fileExists: exists, encryptedOnDisk: exists && !plain, tables: tables, views: views, triggers: triggers);
  }
}
