import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:micartera/core/api_client.dart';

/// API en memoria para los tests: responde según las rutas registradas y apunta
/// cada petición («POST /cuentas {...}») para poder comprobarla.
class ApiFalsa {
  final peticiones = <String>[];
  final _rutas = <String, Object? Function(Map<String, dynamic>? datos, Map<String, String> filtros)>{};

  /// [ruta] es «MÉTODO /ruta». La respuesta puede ser datos o un [Error].
  void cuando(String ruta, Object? Function(Map<String, dynamic>? datos, Map<String, String> filtros) responder) =>
      _rutas[ruta] = responder;

  ApiClient cliente() => ApiClient(
        url: 'http://prueba',
        cliente: MockClient((p) async {
          final ruta = '${p.method} ${p.url.path.replaceFirst('/api/v1', '')}';
          final datos = p.body.isEmpty ? null : jsonDecode(p.body) as Map<String, dynamic>;
          peticiones.add(datos == null ? ruta : '$ruta ${jsonEncode(datos)}');
          final responder = _rutas[ruta];
          if (responder == null) return _json({'estado': 'error', 'mensaje': 'Ruta no prevista: $ruta'}, 404);
          final respuesta = responder(datos, p.url.queryParameters);
          if (respuesta is Error) return _json({'estado': 'error', 'mensaje': respuesta.mensaje}, respuesta.codigo);
          return _json(respuesta, p.method == 'POST' ? 201 : 200);
        }),
      )..token = 'token';

  static http.Response _json(Object? datos, int codigo) =>
      http.Response(jsonEncode(datos), codigo, headers: {'content-type': 'application/json; charset=utf-8'});
}

class Error {
  const Error(this.mensaje, [this.codigo = 400]);

  final String mensaje;
  final int codigo;
}
