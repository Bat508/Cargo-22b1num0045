import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../provider/auth_provider.dart';
import '../provider/cargo_provider.dart';
import '../provider/admin_provider.dart';
import '../screens/admin_screen.dart';
import '../screens/homeshell.dart';
import '../screens/login_screen.dart';
import '../screens/home_screen.dart';
import '../screens/cargo_screen.dart';
import '../screens/profile_screen.dart';

/// Only the verified account role determines the allowed route.
String? authRedirect(AuthProvider auth, String location) {
  if (auth.restoring) return location == '/loading' ? null : '/loading';
  if (!auth.loggedIn) {
    return location == '/login' || location == '/register' ? null : '/login';
  }
  if (auth.isAdmin) return location == '/admin' ? null : '/admin';
  const userPaths = {'/user', '/cargo', '/profile'};
  return userPaths.contains(location) ? null : '/user';
}

GoRouter createAppRouter({
  required AuthProvider auth,
  CargoProvider Function()? createCargoProvider,
}) {
  return GoRouter(
    initialLocation: '/loading',
    refreshListenable: auth,
    redirect: (_, state) => authRedirect(auth, state.uri.path),
    routes: [
      GoRoute(path: '/', builder: (_, state) => const LoginScreen()),
      GoRoute(
        path: '/loading',
        builder: (_, state) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/login', builder: (_, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (_, state) => const LoginScreen(register: true),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          final ownerId = auth.userId;
          if (ownerId == null || auth.isAdmin) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          // A single CargoProvider is shared by the three user tabs.
          // It is disposed when the user leaves the protected shell.
          return ChangeNotifierProvider(
            key: ValueKey(ownerId),
            create: (_) {
              final provider = createCargoProvider?.call() ?? CargoProvider();
              provider.load(ownerId);
              return provider;
            },
            child: HomeShell(navigationShell: navigationShell),
          );
        },
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/user',
              name: 'home',
              builder: (_, state) => HomeScreen(username: auth.name),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/cargo',
              name: 'cargo',
              builder: (_, state) {
                final id = auth.userId;
                return id == null
                    ? const SizedBox.shrink()
                    : CargoScreen(ownerId: id);
              },
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/profile',
              name: 'profile',
              builder: (_, state) => const ProfileScreen(),
            ),
          ]),
        ],
      ),
      GoRoute(
        path: '/admin',
        builder: (_, state) => ChangeNotifierProvider(
          key: ValueKey(auth.userId),
          create: (_) => AdminProvider(auth.userId!)..load(),
          child: const AdminScreen(),
        ),
      ),
    ],
  );
}
