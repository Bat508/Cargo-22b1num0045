import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'provider/auth_provider.dart';
import 'provider/cargo_provider.dart';
import 'provider/settings_provider.dart';

export 'core/router.dart' show authRedirect;

class CargoApp extends StatefulWidget {
  const CargoApp({super.key, this.auth, this.createCargoProvider, this.prefs});
  final AuthProvider? auth;
  final CargoProvider Function()? createCargoProvider;
  final SharedPreferences? prefs;

  @override
  State<CargoApp> createState() => _CargoAppState();
}

class _CargoAppState extends State<CargoApp> {
  late final SettingsProvider _settings;
  late final AuthProvider _auth;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _settings = SettingsProvider(widget.prefs);
    _auth = widget.auth ?? AuthProvider();
    _router = createAppRouter(
      auth: _auth,
      createCargoProvider: widget.createCargoProvider,
    );
    _auth.restore();
  }

  @override
  void dispose() {
    _router.dispose();
    if (widget.auth == null) _auth.dispose();
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _settings),
        ChangeNotifierProvider.value(value: _auth),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, child) {
          return MaterialApp.router(
            title: 'Cargo',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: settings.themeMode,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
