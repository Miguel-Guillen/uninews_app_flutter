import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DarkTheme {
  static final ValueNotifier<bool> isDark = ValueNotifier(false);

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    isDark.value = prefs.getBool("darkMode") ?? false;
  }

  static Future<void> setDarkMode(bool value) async {
    isDark.value = value;
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool("darkMode", value);
  }
}
