import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:cargo/provider/cargo_provider.dart';
import 'package:cargo/app.dart';
import 'package:cargo/provider/auth_provider.dart';
import 'package:cargo/local/token_storage.dart';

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
  testWidgets('login has phone/password and opens registration', (tester) async {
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

  testWidgets('bottom tabs use GoRouter and share one cargo provider', (tester) async {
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
}
