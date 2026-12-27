# Cargo — Flutter / SQLite

## Run
```sh
flutter pub get
flutter run --dart-define=STUDENT_CODE=22b1num0045
```
Use Android / iOS or a supported desktop target, not Chrome or Edge.
Linux desktop secure storage also requires the system libsecret development/runtime libraries.
The default student-code assumption is 22b1num0045; replace it with your own code if different. Default tariff: 3000 ₮/kg.

## Classroom admin (local test data only)
- Phone: 99990000
- Password: Admin123!

Register a normal user using name, unique Mongolian phone and a password of 6+ characters. Sign in, add a tracking code and description. Sign out, sign in as admin, find the cargo by code or phone, mark it arrived, enter weight, then advance status. Users cannot weigh cargo or choose their own role.

## Code
- core: validators, tariff, password hashing (salted PBKDF2-SHA256)
- local: SQLite database, v1→v2 migration, DAOs, secure token storage
- provider: auth, user cargo and admin state
- screens: login/register, protected user shell and admin
- app.dart: go_router role redirects

The session token is random and stored with Flutter Secure Storage; its SHA-256 digest is stored in SQLite. Logout revokes the session. This is local educational account separation, not server-side security. The admin credential above is deliberately public for testing.

Old demo users and cargos are preserved but demo accounts are not authenticatable or automatically assigned to new users. Previous user-entered weights on registered cargos are removed during migration so an admin can weigh them properly. Earlier transition times were not stored and cannot be reconstructed.

## Tests
```sh
flutter analyze
flutter test
```
The accompanying rule, widget, and database tests are provided; Flutter was unavailable in the editing environment, so run them on your machine.

## Assignment scope
Implemented local login/registration, role routing, persistent session, local CRUD, admin filters/counts/search, weighing and status history. No Firebase or Security Rules yet; no release APK, screenshots, video or Git commits. These remain for the full assignment. AI assistance: code generation for local authentication, database/DAO, Provider state, route guards, screens and tests.

## Navigation
The bottom NavigationBar uses GoRouter's StatefulShellRoute.indexedStack.
- /user (name: home) — Home
- /cargo (name: cargo) — Cargo list
- /profile (name: profile) — Profile
- /admin — admin home
- /login, /register — public account screens

The three user tabs share one CargoProvider and preserve their tab state.
Use `context.go('/cargo')` or `context.goNamed('cargo')` from a screen,
or `navigationShell.goBranch(index)` from the bottom navigation.
The auth redirect blocks all three user routes when signed out or signed in as admin.
