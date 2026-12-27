import 'package:flutter/foundation.dart';
import '../core/cargo_rules.dart';
import '../local/app_database.dart';
import '../local/cargo_dao.dart';

class AdminProvider extends ChangeNotifier {
  AdminProvider(this.adminId);
  final int adminId;
  CargoDao? _dao;
  List<Map<String, Object?>> _all = [];
  bool loading = true;
  bool saving = false;
  bool _disposed = false;
  String? error;
  String query = '';
  CargoStatus? filter;

  @override
  void notifyListeners() { if (!_disposed) super.notifyListeners(); }
  @override
  void dispose() { _disposed = true; super.dispose(); }

  int count(CargoStatus status) => _all.where((row) => row['status'] == status.name).length;
  int get total => _all.length;

  List<Map<String, Object?>> get cargos {
    final q = query.trim().toUpperCase();
    return _all.where((row) {
      final matchesStatus = filter == null || row['status'] == filter!.name;
      final matchesSearch = (row['code'] as String).contains(q) ||
          (row['ownerPhone'] as String).contains(q);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  void setQuery(String value) { query = value; notifyListeners(); }
  void setFilter(CargoStatus? value) { filter = value; notifyListeners(); }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      _dao ??= CargoDao(await openAppDatabase());
      _all = await _dao!.getAll(adminId);
    } catch (_) {
      error = 'Ачааны жагсаалт уншихад алдаа гарлаа';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<String?> _save(Future<int> Function() action) async {
    if (saving || loading || _dao == null) return 'Түр хүлээнэ үү';
    saving = true;
    notifyListeners();
    try {
      final count = await action();
      await load();
      return count == 0 ? 'Энэ үйлдэл хийх боломжгүй' : null;
    } on StateError catch (e) {
      return e.message.toString() == 'Жин бүртгэх шаардлагатай'
          ? 'Эхлээд жин бүртгэнэ үү' : 'Үйлдэл хийх эрхгүй';
    } catch (_) {
      return 'Үйлдэл амжилтгүй боллоо';
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<String?> setWeight(int id, double weight) => _save(
    () => _dao!.setWeight(adminId: adminId, id: id, weightKg: weight, tariff: CargoRules.tariff));

  Future<String?> advance(int id) => _save(
    () => _dao!.advanceStatus(adminId: adminId, id: id));

  Future<List<Map<String, Object?>>> history(int id) => _dao!.history(id, adminId);
}
