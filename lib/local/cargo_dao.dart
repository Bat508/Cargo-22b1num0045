import 'package:sqflite/sqflite.dart';
import '../core/cargo_rules.dart';
import '../core/validators.dart';

class CargoDao {
  CargoDao(this._db);
  final Database _db;

  static const _select = '''
    SELECT c.*, u.name AS ownerName, u.phone AS ownerPhone
    FROM cargos c JOIN users u ON u.id=c.ownerId
  ''';

  Future<void> _requireRole(DatabaseExecutor db, int actorId, String role) async {
    final rows = await db.query('users', columns: ['role'],
      where: 'id=?', whereArgs: [actorId]);
    if (rows.isEmpty || rows.first['role'] != role) {
      throw StateError('Permission denied');
    }
  }

  void _validateCode(String code) {
    final error = Validators.trackingCode(code);
    if (error != null) throw ArgumentError(error);
  }

  Future<int> insert({
    required int ownerId,
    required String code,
    required String description,
  }) {
    _validateCode(code);
    return _db.transaction((txn) async {
      await _requireRole(txn, ownerId, 'user');
      final time = DateTime.now().toUtc().toIso8601String();
      final id = await txn.insert('cargos', {
        'ownerId': ownerId,
        'code': code.trim().toUpperCase(),
        'description': description.trim(),
        'status': CargoStatus.registered.name,
        'createdAt': time,
      });
      await txn.insert('cargo_history', {
        'cargoId': id, 'status': CargoStatus.registered.name, 'changedAt': time,
      });
      return id;
    });
  }

  Future<List<Map<String, Object?>>> getByOwner(int ownerId) async {
    await _requireRole(_db, ownerId, 'user');
    return _db.rawQuery(
      '$_select WHERE c.ownerId=? ORDER BY c.createdAt DESC,c.id DESC', [ownerId]);
  }

  Future<int> update({
    required int id,
    required int ownerId,
    required String code,
    required String description,
  }) async {
    _validateCode(code);
    await _requireRole(_db, ownerId, 'user');
    return _db.update('cargos', {'code': code.trim().toUpperCase(), 'description': description.trim()},
      where: 'id=? AND ownerId=? AND status=?',
      whereArgs: [id, ownerId, CargoStatus.registered.name]);
  }

  Future<int> delete(int id, int ownerId) async {
    await _requireRole(_db, ownerId, 'user');
    return _db.delete('cargos', where: 'id=? AND ownerId=? AND status=?',
      whereArgs: [id, ownerId, CargoStatus.registered.name]);
  }

  Future<List<Map<String, Object?>>> getAll(int adminId) async {
    await _requireRole(_db, adminId, 'admin');
    return _db.rawQuery('$_select ORDER BY c.createdAt DESC,c.id DESC');
  }

  Future<List<Map<String, Object?>>> history(int id, int actorId) async {
    final user = await _db.query('users', columns: ['role'], where: 'id=?', whereArgs: [actorId]);
    if (user.isEmpty) throw StateError('Permission denied');
    final cargo = await _db.query('cargos', columns: ['ownerId'], where: 'id=?', whereArgs: [id]);
    if (cargo.isEmpty || (user.first['role'] != 'admin' && cargo.first['ownerId'] != actorId)) {
      throw StateError('Permission denied');
    }
    return _db.query('cargo_history', where: 'cargoId=?', whereArgs: [id], orderBy: 'id ASC');
  }

  Future<int> setWeight({
    required int adminId,
    required int id,
    required double weightKg,
    required int tariff,
  }) async {
    await _requireRole(_db, adminId, 'admin');
    if (!CargoRules.validWeight(weightKg) || tariff <= 0) {
      throw ArgumentError('Weight must be between 0 and 1000 kg');
    }
    return _db.update('cargos', {
      'weight': weightKg,
      'price': CargoRules.calculatePrice(weightKg, tariff),
    }, where: 'id=? AND status=?', whereArgs: [id,CargoStatus.arrived.name]);
  }

  Future<int> advanceStatus({required int adminId, required int id}) {
    return _db.transaction((txn) async {
      await _requireRole(txn, adminId, 'admin');
      final rows = await txn.query('cargos', where: 'id=?', whereArgs: [id], limit: 1);
      if (rows.isEmpty) return 0;
      final row = rows.first;
      final current = CargoStatus.fromName(row['status'] as String);
      final next = current.next;
      if (next == null) return 0;
      final weight = (row['weight'] as num?)?.toDouble();
      if (current == CargoStatus.arrived &&
          (weight == null || !CargoRules.validWeight(weight) || row['price'] == null)) {
        throw StateError('Жин бүртгэх шаардлагатай');
      }
      final count = await txn.update('cargos', {'status': next.name},
        where: 'id=? AND status=?', whereArgs: [id,current.name]);
      if (count == 1) {
        await txn.insert('cargo_history', {
          'cargoId': id, 'status': next.name,
          'changedAt': DateTime.now().toUtc().toIso8601String(),
        });
      }
      return count;
    });
  }
}
