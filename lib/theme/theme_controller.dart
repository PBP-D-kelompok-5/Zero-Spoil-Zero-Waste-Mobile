import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pilihan tema Siang/Malam dari tombol di kop, padanan `data-theme` di situs.
/// Bawaannya Malam seperti situs; pilihan pengguna disimpan di perangkat.
class ThemeController {
  ThemeController._();

  static const _storageKey = 'pn-theme';

  static final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(ThemeMode.dark);

  static bool get isDark => mode.value != ThemeMode.light;

  /// Baca pilihan tersimpan. Dipanggil sekali sebelum `runApp`.
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      switch (prefs.getString(_storageKey)) {
        case 'light':
          mode.value = ThemeMode.light;
        case 'dark':
          mode.value = ThemeMode.dark;
      }
    } catch (_) {
      // Penyimpanan tidak tersedia (mis. di widget test): pakai bawaan.
    }
  }

  static Future<void> toggle() async {
    mode.value = isDark ? ThemeMode.light : ThemeMode.dark;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, isDark ? 'dark' : 'light');
    } catch (_) {
      // Tetap berganti untuk sesi ini walau tidak bisa disimpan.
    }
  }
}
