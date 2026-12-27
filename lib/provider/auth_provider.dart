import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../core/passwords.dart';
import '../core/validators.dart';
import '../local/app_database.dart';
import '../local/token_storage.dart';
import '../local/user_dao.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({TokenStorage? storage, Future<Database> Function()? openDatabase})
      : _storage = storage ?? SecureTokenStorage(),
        _open = openDatabase ?? openAppDatabase;

  final TokenStorage _storage;
  final Future<Database> Function() _open;
  bool _disposed = false;
  @override
  void notifyListeners() { if (!_disposed) super.notifyListeners(); }
  @override
  void dispose() { _disposed = true; super.dispose(); }

  UserDao? _dao;
  Map<String, Object?>? _user;
  String? _sessionHash;
  bool restoring = true;
  bool busy = false;
  String? error;

  int? get userId => _user?['id'] as int?;
  String get name => _user?['name'] as String? ?? '';
  String get phone => _user?['phone'] as String? ?? '';
  bool get loggedIn => userId != null;
  bool get isAdmin => _user?['role'] == 'admin';

  Future<UserDao> _users() async {
    return _dao ??= UserDao(await _open());
  }

  Future<void> restore() async {
    try {
      final token = await _storage.read();
      if (token != null) {
        final hash = await Passwords.tokenHash(token);
        _user = await (await _users()).restoreSession(hash);
        if (_user != null) {
          _sessionHash = hash;
        } else {
          await _storage.clear();
        }
      }
    } catch (_) {
      _user = null;
      error = 'Нэвтрэлтийг сэргээж чадсангүй';
    } finally {
      restoring = false;
      notifyListeners();
    }
  }

  Future<bool> login(String phone, String password) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final dao = await _users();
      final row = await dao.getByPhone(phone);
      if (row == null || !await Passwords.verify(password, row['passwordHash'] as String)) {
        error = 'Утас эсвэл нууц үг буруу байна';
        return false;
      }
      final id = row['id'] as int;
      final token = Passwords.newToken();
      final hash = await Passwords.tokenHash(token);
      await dao.saveSession(id, hash);
      final user = await dao.getById(id);
      if (user == null) throw StateError('User not found');
      try {
        await _storage.write(token);
      } catch (_) {
        await dao.deleteSession(hash);
        rethrow;
      }
      _sessionHash = hash;
      _user = user;
      return true;
    } catch (_) {
      error = 'Нэвтрэхэд алдаа гарлаа';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> register(String name, String phone, String password) async {
    if (busy) return false;
    error = Validators.requiredText(name, 'Нэрээ оруулна уу') ??
        Validators.phone(phone) ?? Validators.password(password);
    if (error != null) { notifyListeners(); return false; }
    busy = true;
    notifyListeners();
    try {
      final dao = await _users();
      await dao.insert(name: name, phone: phone, passwordHash: await Passwords.hash(password));
      return true;
    } on DatabaseException catch (e) {
      final isUnique = e.isUniqueConstraintError() ||
          e.toString().toLowerCase().contains('unique');
      error = isUnique
          ? 'Энэ утасны дугаар системд бүртгэгдсэн байна'
          : 'Бүртгэхэд алдаа гарлаа: $e';
      return false;
    } catch (e) {
      error = 'Бүртгэхэд алдаа гарлаа: $e';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    if (busy) return;
    busy = true;
    notifyListeners();
    try {
      final hash = _sessionHash;
      if (hash != null) await (await _users()).deleteSession(hash);
      _user = null;
      _sessionHash = null;
      await _storage.clear();
      error = null;
    } catch (_) {
      error = 'Гарахад алдаа гарлаа. Дахин оролдоно уу';
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
