import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens or creates the local Cargo SQLite database.
Future<Database> openAppDatabase() async {
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  final path = p.join(await getDatabasesPath(), 'cargo.db');

  return openDatabase(
    path,
    version: 1,
    onConfigure: (db) async {
      await db.execute('PRAGMA foreign_keys = ON');
    },
    onCreate: (db, version) async {
      await _createTables(db);
    },
    onOpen: (db) async {
      await _ensureSchemaValid(db);
    },
  );
}

Future<void> _createTables(Database db) async {
  await db.execute("""
    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      username TEXT NOT NULL UNIQUE,
      name TEXT NOT NULL,
      phone TEXT NOT NULL,
      passwordHash TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'user'
        CHECK (role IN ('user', 'admin'))
    )
  """);

  await db.execute("""
    CREATE TABLE IF NOT EXISTS cargos (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      ownerId INTEGER NOT NULL,
      code TEXT NOT NULL UNIQUE,
      weight REAL CHECK (weight > 0),
      price INTEGER CHECK (price >= 0),
      status TEXT NOT NULL DEFAULT 'registered'
        CHECK (status IN ('registered', 'arrived', 'inTransit',
                          'atHub', 'delivered')),
      createdAt TEXT NOT NULL,
      FOREIGN KEY (ownerId) REFERENCES users(id) ON DELETE RESTRICT
    )
  """);

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_cargos_owner ON cargos(ownerId)',
  );
}

Future<void> _ensureSchemaValid(Database db) async {
  try {
    final columns = await db.rawQuery("PRAGMA table_info(users)");
    final hasUsername = columns.any((c) => c['name'] == 'username');
    if (!hasUsername) {
      await db.execute('DROP TABLE IF EXISTS cargos');
      await db.execute('DROP TABLE IF EXISTS users');
      await _createTables(db);
    }
  } catch (_) {
    await _createTables(db);
  }
}
