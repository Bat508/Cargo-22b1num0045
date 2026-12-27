import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

import '../core/passwords.dart';

const demoAdminPhone = '99990000';
const demoAdminPassword = 'Admin123!';

Future<Database> openAppDatabase({String? databasePath}) async {
  if (kIsWeb) throw UnsupportedError('SQLite requires a native device');
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    ffi.sqfliteFfiInit();
    databaseFactory = ffi.databaseFactoryFfi;
  }

  final path = databasePath ?? p.join(await getDatabasesPath(), 'cargo.db');
  return openDatabase(
    path,
    version: 2,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, version) async {
      await db.execute("""
        CREATE TABLE IF NOT EXISTS users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          username TEXT NOT NULL UNIQUE,
          name TEXT NOT NULL,
          phone TEXT NOT NULL,
          passwordHash TEXT NOT NULL,
          role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin'))
        )
      """);
      await db.execute("""
        CREATE TABLE IF NOT EXISTS cargos (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          ownerId INTEGER NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
          code TEXT NOT NULL UNIQUE,
          description TEXT NOT NULL DEFAULT '',
          weight REAL CHECK (weight > 0 AND weight <= 1000),
          price INTEGER CHECK (price >= 0),
          status TEXT NOT NULL DEFAULT 'registered'
            CHECK (status IN ('registered','arrived','inTransit','atHub','delivered')),
          createdAt TEXT NOT NULL
        )
      """);
      await _createV2Tables(db);
      await _seedAdmin(db);
    },
    onUpgrade: (db, oldVersion, newVersion) async {
      if (oldVersion < 2) {
        try {
          await db.execute("ALTER TABLE cargos ADD COLUMN description TEXT NOT NULL DEFAULT ''");
        } catch (_) {}
        await db.execute("UPDATE cargos SET weight=NULL, price=NULL WHERE status='registered'");
        await db.execute("UPDATE cargos SET weight=NULL, price=NULL WHERE status='arrived' AND (weight <= 0 OR weight > 1000)");
        await _createV2Tables(db);
        try {
          await db.execute("""
            INSERT INTO cargo_history(cargoId,status,changedAt)
            SELECT id,'registered',createdAt FROM cargos
          """);
        } catch (_) {}
        await _seedAdmin(db);
      }
    },
    onOpen: (db) async {
      await _ensureSchemaValid(db);
    },
  );
}

Future<void> _createV2Tables(Database db) async {
  await db.execute('CREATE INDEX IF NOT EXISTS idx_cargos_owner ON cargos(ownerId)');
  await db.execute("CREATE UNIQUE INDEX IF NOT EXISTS idx_users_phone ON users(phone) WHERE phone <> ''");
  await db.execute("""
    CREATE TABLE IF NOT EXISTS cargo_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      cargoId INTEGER NOT NULL REFERENCES cargos(id) ON DELETE CASCADE,
      status TEXT NOT NULL,
      changedAt TEXT NOT NULL
    )
  """);
  await db.execute("""
    CREATE TABLE IF NOT EXISTS sessions (
      tokenHash TEXT PRIMARY KEY,
      userId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE
    )
  """);
}

Future<void> _ensureSchemaValid(Database db) async {
  try {
    final historyInfo = await db.rawQuery("PRAGMA table_info(cargo_history)");
    final hasCargoId = historyInfo.any((c) => c['name'] == 'cargoId');
    final hasChangedAt = historyInfo.any((c) => c['name'] == 'changedAt');
    if (historyInfo.isNotEmpty && (!hasCargoId || !hasChangedAt)) {
      await db.execute('DROP TABLE IF EXISTS cargo_history');
      await db.execute("""
        CREATE TABLE cargo_history (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          cargoId INTEGER NOT NULL REFERENCES cargos(id) ON DELETE CASCADE,
          status TEXT NOT NULL,
          changedAt TEXT NOT NULL
        )
      """);
    } else if (historyInfo.isEmpty) {
      await db.execute("""
        CREATE TABLE IF NOT EXISTS cargo_history (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          cargoId INTEGER NOT NULL REFERENCES cargos(id) ON DELETE CASCADE,
          status TEXT NOT NULL,
          changedAt TEXT NOT NULL
        )
      """);
    }
  } catch (_) {}

  try {
    final cargoInfo = await db.rawQuery("PRAGMA table_info(cargos)");
    final hasDescription = cargoInfo.any((c) => c['name'] == 'description');
    if (cargoInfo.isNotEmpty && !hasDescription) {
      await db.execute("ALTER TABLE cargos ADD COLUMN description TEXT NOT NULL DEFAULT ''");
    }
  } catch (_) {}

  try {
    final userInfo = await db.rawQuery("PRAGMA table_info(users)");
    final hasUsername = userInfo.any((c) => c['name'] == 'username');
    if (userInfo.isNotEmpty && !hasUsername) {
      await db.execute("ALTER TABLE users ADD COLUMN username TEXT NOT NULL DEFAULT ''");
    }
  } catch (_) {}
}

Future<void> _seedAdmin(Database db) async {
  final rows = await db.query('users', where: 'phone = ?', whereArgs: [demoAdminPhone]);
  if (rows.isNotEmpty) {
    if (rows.first['role'] != 'admin') {
      throw StateError('Demo admin phone already belongs to a user');
    }
    return;
  }
  await db.insert('users', {
    'username': 'admin:$demoAdminPhone',
    'name': 'Админ',
    'phone': demoAdminPhone,
    'passwordHash': await Passwords.hash(demoAdminPassword),
    'role': 'admin',
  });
}
