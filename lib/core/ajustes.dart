import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias guardadas en el dispositivo.
class Ajustes extends ChangeNotifier {
  Ajustes(this._prefs)
      : _tema = ThemeMode.values.asNameMap()[_prefs.getString(_claveTema)] ?? ThemeMode.system;

  static const _claveTema = 'tema';

  final SharedPreferences _prefs;
  ThemeMode _tema;

  ThemeMode get tema => _tema;

  Future<void> cambiarTema(ThemeMode tema) async {
    _tema = tema;
    notifyListeners();
    await _prefs.setString(_claveTema, tema.name);
  }
}
