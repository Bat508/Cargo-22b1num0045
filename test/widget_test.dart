import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:cargo/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('login opens the user screen', (tester) async {
    await tester.pumpWidget(const CargoApp());

    expect(find.text('Нэвтрэх эрхээ сонгоно уу'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'user');
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.tap(find.text('Нэвтрэх'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Нүүр'), findsAtLeastNWidgets(1));
  });

  testWidgets('admin role opens the admin screen', (tester) async {
    await tester.pumpWidget(const CargoApp());

    await tester.tap(find.text('Админ'));
    await tester.enterText(find.byType(TextFormField).at(0), 'admin');
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.tap(find.text('Нэвтрэх'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Админ хяналтын самбар'), findsOneWidget);
  });
}
