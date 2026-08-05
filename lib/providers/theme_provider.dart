import 'package:flutter/material.dart';
import 'package:movcheck/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;
  AccentPalette _accent = AppAccents.slate;

  ThemeMode get themeMode => _themeMode;
  AccentPalette get accent => _accent;

  ThemeProvider() {
    _loadPreferences();
  }

  void toggleTheme(bool isDark) {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    _savePreferences();
    notifyListeners();
  }

  void setAccent(AccentPalette palette) {
    _accent = palette;
    _savePreferences();
    notifyListeners();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDarkMode') ?? false;
    final accentValue = prefs.getInt('accentValue') ?? AppAccents.slate.value;
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    _accent = AppAccents.fromValue(accentValue);
    notifyListeners();
  }

  Future<void> _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool('isDarkMode', _themeMode == ThemeMode.dark);
    prefs.setInt('accentValue', _accent.value);
  }
}
