import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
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
    return MaterialApp(
      title: 'Cargo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: const LoginScreen(),
      routes: {
        '/user': (_) => HomeShell(
          darkMode: _themeMode == ThemeMode.dark,
          onDarkModeChanged: (value) => setState(
            () => _themeMode = value ? ThemeMode.dark : ThemeMode.light,
          ),
        ),
        '/admin': (_) => const AdminScreen(),
      },
    );
  }
}
