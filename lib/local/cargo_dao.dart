import 'package:sqflite/sqflite.dart';

import '../core/cargo_rules.dart';

class CargoDao {
  CargoDao(this._db);

  final Database _db;

  static const _select = '''
    SELECT c.*, u.name AS ownerName, u.phone AS ownerPhone
    FROM cargos c
    JOIN users u ON u.id = c.ownerId
  ''';

  /// Registers cargo for an existing user with optional weight.
  Future<int> insert({
    required int ownerId,
    required String code,
    double? weightKg,
    int tariff = 3000,
  }) {
    final data = <String, Object?>{
      'ownerId': ownerId,
      'code': code.trim().toUpperCase(),
      'status': CargoStatus.registered.name,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
    if (weightKg != null && weightKg > 0) {
      data['weight'] = weightKg;
      data['price'] = CargoRules.calculatePrice(weightKg, tariff);
    }
    return _db.insert('cargos', data);
  }

  /// User: only cargo belonging to this owner.
  Future<List<Map<String, Object?>>> getByOwner(int ownerId) {
    return _db.rawQuery(
      '$_select WHERE c.ownerId = ? ORDER BY c.createdAt DESC, c.id DESC',
      [ownerId],
    );
  }

  Future<Map<String, Object?>?> getByIdForOwner(int id, int ownerId) async {
    final rows = await _db.rawQuery(
      '$_select WHERE c.id = ? AND c.ownerId = ?',
      [id, ownerId],
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Admin: list all cargo, optionally filtered by status.
  Future<List<Map<String, Object?>>> getAll({CargoStatus? status}) {
    final filter = status == null ? '' : ' WHERE c.status = ?';
    return _db.rawQuery(
      '$_select$filter ORDER BY c.createdAt DESC, c.id DESC',
      status == null ? [] : [status.name],
    );
  }

  /// Admin: get any cargo by ID.
  Future<Map<String, Object?>?> getById(int id) async {
    final rows = await _db.rawQuery('$_select WHERE c.id = ?', [id]);
    return rows.isEmpty ? null : rows.first;
  }

  /// User: update only their own registered cargo.
  /// Returns 1 on success, 0 if the cargo cannot be edited.
  Future<int> update({
    required int id,
    required int ownerId,
    required String code,
    double? weightKg,
    int tariff = 3000,
  }) {
    final data = <String, Object?>{
      'code': code.trim().toUpperCase(),
    };
    if (weightKg != null && weightKg > 0) {
      data['weight'] = weightKg;
      data['price'] = CargoRules.calculatePrice(weightKg, tariff);
    }
    return _db.update(
      'cargos',
      data,
      where: 'id = ? AND ownerId = ? AND status = ?',
      whereArgs: [id, ownerId, CargoStatus.registered.name],
    );
  }

  /// Set weight and price for cargo owned by user.
  Future<int> setWeightForOwner({
    required int id,
    required int ownerId,
    required double weightKg,
    int tariff = 3000,
  }) {
    if (!weightKg.isFinite || weightKg <= 0) {
      throw ArgumentError('Weight must be positive.');
    }
    return _db.update(
      'cargos',
      {
        'weight': weightKg,
        'price': CargoRules.calculatePrice(weightKg, tariff),
      },
      where: 'id = ? AND ownerId = ?',
      whereArgs: [id, ownerId],
    );
  }

  /// User: delete only their own registered cargo.
  Future<int> delete(int id, int ownerId) {
    return _db.delete(
      'cargos',
      where: 'id = ? AND ownerId = ? AND status = ?',
      whereArgs: [id, ownerId, CargoStatus.registered.name],
    );
  }

  /// Admin: weigh arrived cargo and calculate its price.
  Future<int> setWeight({
    required int id,
    required double weightKg,
    required int tariff,
  }) async {
    if (!weightKg.isFinite || weightKg <= 0 || tariff <= 0) {
      throw ArgumentError('Weight and tariff must be positive.');
    }
    return _db.update(
      'cargos',
      {
        'weight': weightKg,
        'price': CargoRules.calculatePrice(weightKg, tariff),
      },
      where: 'id = ? AND status = ?',
      whereArgs: [id, CargoStatus.arrived.name],
    );
  }

  /// Admin: move cargo forward exactly one step.
  Future<int> advanceStatus(int id) {
    return _db.transaction((txn) async {
      final rows = await txn.query(
        'cargos',
        columns: ['status'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return 0;

      final current = CargoStatus.fromName(rows.first['status'] as String);
      final next = current.next;
      if (next == null) return 0;

      return txn.update(
        'cargos',
        {'status': next.name},
        where: 'id = ? AND status = ?',
        whereArgs: [id, current.name],
      );
    });
  }
}
