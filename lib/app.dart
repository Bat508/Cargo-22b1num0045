import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'provider/cargo_provider.dart';
import 'screens/admin_screen.dart';
import 'screens/homeshell.dart';
import 'screens/login_screen.dart';

class CargoApp extends StatefulWidget {
  const CargoApp({super.key});

  @override
  State<CargoApp> createState() => _CargoAppState();
}

class _CargoAppState extends State<CargoApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CargoProvider(),
      child: MaterialApp(
        title: 'Cargo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: _themeMode,
        home: const LoginScreen(),
        routes: {
          '/user': (context) => HomeShell(
            username: ModalRoute.of(context)?.settings.arguments as String? ?? '',
            darkMode: _themeMode == ThemeMode.dark,
            onDarkModeChanged: (value) => setState(
              () => _themeMode = value ? ThemeMode.dark : ThemeMode.light,
            ),
          ),
          '/admin': (_) => const AdminScreen(),
        },
      ),
    );
  }
}
