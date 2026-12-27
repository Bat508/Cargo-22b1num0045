import 'package:sqflite/sqflite.dart';

class UserDao {
  UserDao(this._db);
  final Database _db;

  Future<int> insert({
    required String name,
    required String phone,
    required String passwordHash,
  }) => _db.insert('users', {
    'username': 'phone:${phone.trim()}',
    'name': name.trim(),
    'phone': phone.trim(),
    'passwordHash': passwordHash,
    'role': 'user',
  });

  Future<Map<String, Object?>?> getByPhone(String phone) async {
    final rows = await _db.query('users', where: 'phone = ?',
        whereArgs: [phone.trim()], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> getById(int id) async {
    final rows = await _db.query('users',
      columns: ['id', 'name', 'phone', 'role'],
      where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveSession(int userId, String hash) async {
    await _db.transaction((txn) async {
      await txn.delete('sessions');
      await txn.insert('sessions', {'tokenHash': hash, 'userId': userId});
    });
  }

  Future<Map<String, Object?>?> restoreSession(String hash) async {
    final rows = await _db.rawQuery('''
      SELECT u.id,u.name,u.phone,u.role FROM users u
      JOIN sessions s ON s.userId=u.id WHERE s.tokenHash=?
    ''', [hash]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> deleteSession(String hash) async {
    await _db.delete('sessions', where: 'tokenHash = ?', whereArgs: [hash]);
  }
}
