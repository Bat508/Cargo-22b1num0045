import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sqflite/sqflite.dart';

import 'package:cargo/core/cargo_rules.dart';
import 'package:cargo/core/validators.dart';
import 'package:cargo/core/passwords.dart';
import 'package:cargo/app.dart';
import 'package:cargo/provider/auth_provider.dart';
import 'package:cargo/provider/cargo_provider.dart';
import 'package:cargo/local/token_storage.dart';
import 'package:cargo/local/app_database.dart';
import 'package:cargo/local/user_dao.dart';
import 'package:cargo/local/cargo_dao.dart';

class RouteAuth extends AuthProvider {
  RouteAuth(this.signedIn, this.admin) : super(storage: MemoryTokenStorage()) {
    restoring = false;
  }
  final bool signedIn;
  final bool admin;
  @override
  bool get loggedIn => signedIn;
  @override
  bool get isAdmin => admin;
}

class FakeAuth extends AuthProvider {
  FakeAuth({this.signedIn = false}) : super(storage: MemoryTokenStorage());
  final bool signedIn;

  @override
  bool get loggedIn => signedIn;
  @override
  int? get userId => signedIn ? 1 : null;
  @override
  String get name => 'Test user';

  @override
  Future<void> restore() async {
    restoring = false;
    notifyListeners();
  }
}

class FakeCargoProvider extends CargoProvider {
  int loads = 0;
  @override
  bool get loading => false;
  @override
  Future<void> load(int ownerId) async {
    loads++;
  }
}

void main() {
  group('Бизнесийн дүрэм болон шалгуур (Validators) тестүүд', () {
    test('2.5 кг ачааны үнэ 2500 тарифаар тооцох', () => expect(CargoRules.calculatePrice(2.5, 2500), 6250));
    test('хамгийн бага үнийн хязгаар шалгах', () => expect(CargoRules.calculatePrice(0.5, 2500), 3000));
    test('үнэ тоймлох тооцоолол', () => expect(CargoRules.calculatePrice(1.234, 2500), 3085));
    test('жингийн хязгаарлалт шалгах', () {
      expect(CargoRules.validWeight(0), false);
      expect(CargoRules.validWeight(1001), false);
      expect(CargoRules.validWeight(1000), true);
      expect(CargoRules.validWeight(double.nan), false);
    });
    test('ачааны төлөв буцахгүй бас ухрахгүй байх', () {
      expect(CargoRules.canAdvance(CargoStatus.registered, CargoStatus.arrived), true);
      expect(CargoRules.canAdvance(CargoStatus.registered, CargoStatus.inTransit), false);
      expect(CargoStatus.delivered.next, isNull);
    });
    test('зөвхөн бүртгүүлсэн төлөвтэй ачааг засах боломжтой', () => expect(CargoRules.canEditOrDelete(CargoStatus.arrived), false));
    test('утас болон трак кодын шалгуур (validator)', () {
      expect(Validators.phone('99112233'), isNull);
      expect(Validators.phone('12345678'), isNotNull);
      expect(Validators.trackingCode('ABC12345'), isNull);
      expect(Validators.trackingCode('AB-12345'), isNotNull);
    });
    test('нууц үгийн уртын хязгаарлалт шалгах', () => expect(Validators.password('12345'), isNotNull));
    test('хандалтын эрх (Route guard): нэвтрээгүй болон энгийн хэрэглэгч админ руу хандахгүй байх', () {
      final anon = RouteAuth(false, false);
      final user = RouteAuth(true, false);
      final admin = RouteAuth(true, true);
      expect(authRedirect(anon, '/admin'), '/login');
      expect(authRedirect(user, '/admin'), '/user');
      expect(authRedirect(user, '/cargo'), isNull);
      expect(authRedirect(user, '/profile'), isNull);
      expect(authRedirect(anon, '/cargo'), '/login');
      expect(authRedirect(anon, '/profile'), '/login');
      expect(authRedirect(admin, '/cargo'), '/admin');
      expect(authRedirect(admin, '/profile'), '/admin');
      expect(authRedirect(admin, '/user'), '/admin');
      expect(authRedirect(admin, '/admin'), isNull);
      anon.dispose(); user.dispose(); admin.dispose();
    });
  });

  group('Өгөгдлийн сан болон DAO тестүүд', () {
    test('нэвтрэх, сэргээх, эрх шалгах, ачааны явц болон түүх', () async {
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
  });

  group('Виджет болон Роутер тестүүд', () {
    testWidgets('нэвтрэх хэсэгт утас, нууц үг байх ба бүртгүүлэх рүү шилжих', (tester) async {
      final auth = FakeAuth();
      await tester.pumpWidget(CargoApp(auth: auth));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, 'Утас'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Нууц үг'), findsOneWidget);
      await tester.tap(find.text('Шинээр бүртгүүлэх'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, 'Нэр'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(3));
      await tester.pumpWidget(const SizedBox.shrink());
      auth.dispose();
    });

    testWidgets('доод табууд GoRouter ашиглах ба карго provider-ийг хуваалцах', (tester) async {
      final auth = FakeAuth(signedIn: true);
      final cargo = FakeCargoProvider();
      await tester.pumpWidget(CargoApp(auth: auth, createCargoProvider: () => cargo));
      await tester.pumpAndSettle();

      final nav = find.byType(NavigationBar);
      final router = GoRouter.of(tester.element(nav));
      expect(router.routeInformationProvider.value.uri.path, '/user');
      expect(tester.widget<NavigationBar>(nav).selectedIndex, 0);

      await tester.tap(find.descendant(of: nav, matching: find.text('Карго')));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/cargo');
      expect(tester.widget<NavigationBar>(nav).selectedIndex, 1);

      await tester.tap(find.byTooltip('Хүснэгтээр харах'));
      await tester.pumpAndSettle();
      expect(cargo.isTableView, true);

      await tester.tap(find.descendant(of: nav, matching: find.text('Профайл')));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/profile');
      expect(tester.widget<NavigationBar>(nav).selectedIndex, 2);

      router.go('/cargo');
      await tester.pumpAndSettle();
      expect(tester.widget<NavigationBar>(nav).selectedIndex, 1);
      expect(cargo.isTableView, true);
      expect(cargo.loads, 1);

      // Direct access to the admin route is redirected for a normal user.
      router.go('/admin');
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/user');
      expect(tester.widget<NavigationBar>(nav).selectedIndex, 0);

      await tester.pumpWidget(const SizedBox.shrink());
      auth.dispose();
    });
  });
}
