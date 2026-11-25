import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../modelos/usuario.dart';
import 'api_client.dart';

/// Quién está usando la app. El token se guarda para no tener que entrar cada vez.
class Sesion extends ChangeNotifier {
  Sesion(this.api, this._prefs) {
    api.token = _prefs.getString(_claveToken);
    api.alCaducar = () => cerrar(aviso: 'Tu sesión ha caducado. Entra de nuevo o crea otra demo.');
  }

  static const _claveToken = 'token';

  final ApiClient api;
  final SharedPreferences _prefs;

  Usuario? _usuario;
  String? _aviso;

  bool get conectado => api.token != null;

  /// null mientras no se han pedido sus datos.
  Usuario? get usuario => _usuario;

  /// Mensaje para la pantalla de bienvenida.
  String? get aviso => _aviso;

  Future<void> empezarDemo() async => _abrir(await api.post('/acceso/demo'));

  Future<void> entrar(String correo, String password) async =>
      _abrir(await api.post('/acceso/login', {'correo': correo, 'password': password}));

  Future<void> cargarUsuario() async {
    final token = api.token;
    final datos = await api.get('/acceso/yo');
    if (token != api.token) return; // se ha salido mientras tanto
    _usuario = Usuario.fromJson(datos as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> cerrar({String? aviso}) async {
    api.token = null;
    _usuario = null;
    _aviso = aviso;
    notifyListeners();
    await _prefs.remove(_claveToken);
  }

  Future<void> _abrir(dynamic datos) async {
    final token = (datos as Map<String, dynamic>)['token'] as String;
    await _prefs.setString(_claveToken, token);
    api.token = token;
    _usuario = null;
    _aviso = null;
    notifyListeners();
  }
}
