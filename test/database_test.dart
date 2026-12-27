import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:cargo/local/app_database.dart';
import 'package:cargo/local/user_dao.dart';
import 'package:cargo/local/cargo_dao.dart';
import 'package:cargo/core/cargo_rules.dart';
import 'package:cargo/core/passwords.dart';
import 'package:cargo/local/token_storage.dart';
import 'package:cargo/provider/auth_provider.dart';

void main() {
  test('login, restore, role checks, cargo progress and history', () async {
    final db = await openAppDatabase(databasePath: inMemoryDatabasePath);
    addTearDown(db.close);
    final storage = MemoryTokenStorage();
    final auth = AuthProvider(storage: storage, openDatabase: () async => db);
    final restored = AuthProvider(storage: storage, openDatabase: () async => db);
    addTearDown(auth.dispose);
    addTearDown(restored.dispose);
    await auth.restore();
    expect(await auth.register('Test User', '88112233', 'pass123'), true);
    expect(await auth.register('Duplicate', '88112233', 'pass456'), false);
    expect(await auth.login('88112233', 'wrong123'), false);
    expect(await auth.login('88112233', 'pass123'), true);
    expect(auth.isAdmin, false);
    final userId = auth.userId!;
    final users = UserDao(db);
    final row = (await users.getByPhone('88112233'))!;
    expect(row['passwordHash'], isNot('pass123'));
    expect(await Passwords.verify('pass123', row['passwordHash'] as String), true);
    await restored.restore();
    expect(restored.userId, userId);
    await auth.logout();
    expect(auth.loggedIn, false);
    expect(await storage.read(), isNull);
    expect(await auth.login(demoAdminPhone, demoAdminPassword), true);
    expect(auth.isAdmin, true);
    final adminId = auth.userId!;
    final dao = CargoDao(db);
    final id = await dao.insert(ownerId: userId, code: 'ab123456', description: 'Test');
    expect((await dao.getByOwner(userId)).single['code'], 'AB123456');
    await expectLater(dao.getAll(userId), throwsStateError);
    await expectLater(dao.setWeight(adminId: userId, id: id, weightKg: 1, tariff: 2500), throwsStateError);
    expect(await dao.setWeight(adminId: adminId, id: id, weightKg: 1, tariff: 2500), 0);
    expect(await dao.advanceStatus(adminId: adminId, id: id), 1);
    await expectLater(dao.advanceStatus(adminId: adminId, id: id), throwsStateError);
    expect(await dao.setWeight(adminId: adminId, id: id, weightKg: 2.5, tariff: 2500), 1);
    expect(await dao.advanceStatus(adminId: adminId, id: id), 1);
    expect(await dao.delete(id, userId), 0);
    final history = await dao.history(id, userId);
    expect(history.map((r) => r['status']).toList(),
        [CargoStatus.registered.name, CargoStatus.arrived.name, CargoStatus.inTransit.name]);
    expect((await dao.getAll(adminId)).single['price'], 6250);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
