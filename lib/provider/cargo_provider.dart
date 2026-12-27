import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../local/app_database.dart';
import '../local/cargo_dao.dart';
import '../core/cargo_rules.dart';

class CargoProvider extends ChangeNotifier {
  CargoDao? _dao;
  int? _ownerId;
  bool _disposed = false;
  @override
  void notifyListeners() { if (!_disposed) super.notifyListeners(); }
  @override
  void dispose() { _disposed = true; super.dispose(); }

  List<Map<String, Object?>> _cargos = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;
  bool _isTableView = false;

  List<Map<String, Object?>> get cargos => _cargos;
  bool get loading => _loading;
  bool get saving => _saving;
  String? get error => _error;
  bool get isTableView => _isTableView;
  bool get ready => !_loading && !_saving && _error == null;

  int get totalPrice {
    int total = 0;
    for (final cargo in _cargos) {
      if (cargo['status'] == CargoStatus.delivered.name) continue;
      final price = cargo['price'];
      if (price is int) {
        total += price;
      } else if (price is num) {
        total += price.toInt();
      }
    }
    return total;
  }

  double get totalWeight {
    double total = 0;
    for (final cargo in _cargos) {
      final weight = cargo['weight'];
      if (weight is num) {
        total += weight.toDouble();
      }
    }
    return total;
  }

  void toggleTableView() {
    _isTableView = !_isTableView;
    notifyListeners();
  }

  void setTableView(bool value) {
    _isTableView = value;
    notifyListeners();
  }

  Future<void> load(int ownerId) async {
    _ownerId = ownerId;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final db = await openAppDatabase();

      _dao = CargoDao(db);
      _ownerId = ownerId;

      _cargos = await _dao!.getByOwner(_ownerId!);
    } catch (e) {
      _error = 'Ачааны мэдээллийг уншиж чадсангүй: $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> reload() async {
    if (_ownerId != null) {
      await load(_ownerId!);
    }
  }

  Future<String?> addCargo(String code, {required String description}) async {
    if (_saving || _dao == null || _ownerId == null) return 'Төлөв бэлэн биш байна';
    _saving = true;
    notifyListeners();

    try {
      await _dao!.insert(
        ownerId: _ownerId!,
        code: code,
        description: description,
      );
      _cargos = await _dao!.getByOwner(_ownerId!);
      return null;
    } on DatabaseException catch (e) {
      final isUnique = e.isUniqueConstraintError() ||
          e.toString().toLowerCase().contains('unique');
      return isUnique
          ? 'Энэ трак код бүртгэгдсэн байна'
          : 'Өгөгдлийн санд хадгалахад алдаа гарлаа: $e';
    } catch (e) {
      return 'Үйлдэл амжилтгүй боллоо: $e';
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<String?> editCargo(int id, String code, {required String description}) async {
    if (_saving || _dao == null || _ownerId == null) return 'Төлөв бэлэн биш байна';
    _saving = true;
    notifyListeners();

    try {
      final result = await _dao!.update(
        id: id,
        ownerId: _ownerId!,
        code: code,
        description: description,
      );
      if (result == 0) {
        return 'Энэ ачааг өөрчлөх боломжгүй';
      }
      _cargos = await _dao!.getByOwner(_ownerId!);
      return null;
    } on DatabaseException catch (e) {
      final isUnique = e.isUniqueConstraintError() ||
          e.toString().toLowerCase().contains('unique');
      return isUnique
          ? 'Энэ трак код бүртгэгдсэн байна'
          : 'Өгөгдлийн санд хадгалахад алдаа гарлаа: $e';
    } catch (e) {
      return 'Үйлдэл амжилтгүй боллоо: $e';
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<List<Map<String, Object?>>> history(int id) =>
      _dao!.history(id, _ownerId!);

  Future<String?> deleteCargo(int id) async {
    if (_saving || _dao == null || _ownerId == null) return 'Төлөв бэлэн биш байна';
    _saving = true;
    notifyListeners();

    try {
      final result = await _dao!.delete(id, _ownerId!);
      if (result == 0) {
        return 'Энэ ачааг устгах боломжгүй';
      }
      _cargos = await _dao!.getByOwner(_ownerId!);
      return null;
    } catch (e) {
      return 'Үйлдэл амжилтгүй боллоо: $e';
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
