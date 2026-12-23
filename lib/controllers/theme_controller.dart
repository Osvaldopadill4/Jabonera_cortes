import 'package:flutter/material.dart';
import '../services/theme_prefs_service.dart';

/// Controlador del modo claro/oscuro con persistencia local.
class ThemeController extends ChangeNotifier {
  final ThemePrefsService _prefs;
  ThemeMode _mode = ThemeMode.light;

  ThemeController(this._prefs);

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  Future<void> cargar() async {
    _mode = await _prefs.cargarTema();
    notifyListeners();
  }

  Future<void> alternar() async {
    _mode = isDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    await _prefs.guardarTema(_mode);
  }

  Future<void> establecer(ThemeMode nuevo) async {
    if (_mode == nuevo) return;
    _mode = nuevo;
    notifyListeners();
    await _prefs.guardarTema(_mode);
  }
}
