import 'package:flutter_test/flutter_test.dart';
import 'package:cargo/core/cargo_rules.dart';
import 'package:cargo/core/validators.dart';
import 'package:cargo/app.dart';
import 'package:cargo/provider/auth_provider.dart';
import 'package:cargo/local/token_storage.dart';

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

void main() {
  test('2.5 kg at 2500', () => expect(CargoRules.calculatePrice(2.5, 2500), 6250));
  test('minimum price', () => expect(CargoRules.calculatePrice(0.5, 2500), 3000));
  test('rounded price', () => expect(CargoRules.calculatePrice(1.234, 2500), 3085));
  test('weight constraints', () {
    expect(CargoRules.validWeight(0), false);
    expect(CargoRules.validWeight(1001), false);
    expect(CargoRules.validWeight(1000), true);
    expect(CargoRules.validWeight(double.nan), false);
  });
  test('status cannot skip or go back', () {
    expect(CargoRules.canAdvance(CargoStatus.registered, CargoStatus.arrived), true);
    expect(CargoRules.canAdvance(CargoStatus.registered, CargoStatus.inTransit), false);
    expect(CargoStatus.delivered.next, isNull);
  });
  test('only registered editable', () => expect(CargoRules.canEditOrDelete(CargoStatus.arrived), false));
  test('valid phone and tracking code', () {
    expect(Validators.phone('99112233'), isNull);
    expect(Validators.phone('12345678'), isNotNull);
    expect(Validators.trackingCode('ABC12345'), isNull);
    expect(Validators.trackingCode('AB-12345'), isNotNull);
  });
  test('password minimum length', () => expect(Validators.password('12345'), isNotNull));
  test('route guard: signed out and user cannot access admin', () {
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
}
