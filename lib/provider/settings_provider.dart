import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Аппын тохиргоо. [prefs] өгөгдсөн бол харанхуй горимыг shared_preferences-д
/// хадгалж, дахин нээхэд сэргээнэ.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider([this._prefs]) {
    final savedMode = _prefs?.getString(themeKey);
    _themeMode = ThemeMode.values.asNameMap()[savedMode] ?? ThemeMode.light;
  }

  static const themeKey = 'theme_mode';

  final SharedPreferences? _prefs;
  late ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  void setDarkMode(bool value) {
    final mode = value ? ThemeMode.dark : ThemeMode.light;
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    _prefs?.setString(themeKey, mode.name);
  }

  Future<void> reset() async {
    _themeMode = ThemeMode.light;
    notifyListeners();
    await _prefs?.remove(themeKey);
  }
}
