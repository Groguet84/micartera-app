import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Error de la API ({"estado": "error", "mensaje": "..."}) o de conexión.
class ApiException implements Exception {
  const ApiException(this.mensaje, [this.codigo]);

  final String mensaje;
  final int? codigo;

  @override
  String toString() => mensaje;
}

/// Mensaje para cuando la respuesta no tiene la forma esperada.
const respuestaInesperada = 'El servidor ha enviado una respuesta que la app no entiende. Inténtalo de nuevo más tarde.';

/// Hace las peticiones a la API y traduce sus errores.
class ApiClient {
  ApiClient({required String url, http.Client? cliente})
      : _url = url.replaceAll(RegExp(r'/+$'), ''),
        _cliente = cliente ?? http.Client();

  static const _espera = Duration(seconds: 20);

  final String _url;
  final http.Client _cliente;

  /// Token de la sesión, o null si no se ha entrado.
  String? token;

  /// Se llama cuando la API rechaza el token (por ejemplo, porque ha caducado).
  VoidCallback? alCaducar;

  /// Aumenta cada vez que se crea, cambia o borra algo, para que las pantallas
  /// que muestran esos datos vuelvan a pedirlos.
  final cambios = ValueNotifier<int>(0);

  Future<dynamic> get(String ruta, [Map<String, String>? filtros]) => _pedir('GET', ruta, filtros: filtros);

  Future<dynamic> post(String ruta, [Map<String, dynamic>? datos]) => _pedir('POST', ruta, datos: datos);

  Future<dynamic> put(String ruta, Map<String, dynamic> datos) => _pedir('PUT', ruta, datos: datos);

  Future<dynamic> delete(String ruta) => _pedir('DELETE', ruta);

  Future<dynamic> _pedir(
    String metodo,
    String ruta, {
    Map<String, String>? filtros,
    Map<String, dynamic>? datos,
  }) async {
    final tokenUsado = token;
    var uri = Uri.parse('$_url/api/v1$ruta');
    if (filtros != null && filtros.isNotEmpty) uri = uri.replace(queryParameters: filtros);

    final peticion = http.Request(metodo, uri)..headers['Accept'] = 'application/json';
    if (tokenUsado != null) peticion.headers['Authorization'] = 'Bearer $tokenUsado';
    if (datos != null) {
      peticion.headers['Content-Type'] = 'application/json';
      peticion.body = jsonEncode(datos);
    }

    final http.Response respuesta;
    try {
      respuesta = await _cliente.send(peticion).then(http.Response.fromStream).timeout(_espera);
    } on Exception {
      throw const ApiException('No se puede conectar con el servidor. Comprueba tu conexión e inténtalo de nuevo.');
    }

    final cuerpo = _leer(respuesta);
    if (respuesta.statusCode >= 200 && respuesta.statusCode < 300) {
      if (metodo != 'GET' && tokenUsado != null) cambios.value++;
      return cuerpo;
    }
    // Solo si sigue siendo la misma sesión: una respuesta tardía no debe cerrar una nueva
    if (respuesta.statusCode == 401 && tokenUsado != null && tokenUsado == token) alCaducar?.call();

    final mensaje = cuerpo is Map ? cuerpo['mensaje'] : null;
    throw ApiException(
      mensaje is String ? mensaje : 'El servidor ha respondido con un error (${respuesta.statusCode})',
      respuesta.statusCode,
    );
  }

  dynamic _leer(http.Response r) {
    try {
      return r.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      throw ApiException('El servidor no ha devuelto una respuesta válida (${r.statusCode})', r.statusCode);
    }
  }
}
