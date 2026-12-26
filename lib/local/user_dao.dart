import 'package:sqflite/sqflite.dart';

class UserDao {
  UserDao(this._db);

  final Database _db;

  /// Creates a user account. Pass a securely derived password hash,
  /// never a plain-text password. Admin creation is a separate setup task.
  Future<int> insert({
    required String username,
    required String name,
    required String phone,
    required String passwordHash,
  }) {
    return _db.insert('users', {
      'username': username.trim(),
      'name': name.trim(),
      'phone': phone.trim(),
      'passwordHash': passwordHash,
      'role': 'user',
    });
  }

  /// Only for the existing demo login. No password is stored or verified.
  /// The prefix and marker keep demo profiles separate from real accounts.
  Future<int> getOrCreateDemoOwner(String username) {
    final rawName = username.trim();
    final name = rawName.isEmpty ? 'user' : rawName;
    final key = 'demo:$name';
    const marker = '!demo-login-disabled';

    return _db.transaction((txn) async {
      final rows = await txn.query(
        'users',
        where: 'username = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final row = rows.first;
        return row['id'] as int;
      }

      return txn.insert('users', {
        'username': key,
        'name': name,
        'phone': '',
        'passwordHash': marker,
        'role': 'user',
      });
    });
  }

  Future<Map<String, Object?>?> getByUsername(String username) async {
    final rows = await _db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username.trim()],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> getById(int id) async {
    final rows = await _db.query(
      'users',
      columns: ['id', 'username', 'name', 'phone', 'role'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }
}
