import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:micartera/app.dart';
import 'package:micartera/core/ajustes.dart';
import 'package:micartera/core/api_client.dart';
import 'package:micartera/core/sesion.dart';
import 'package:micartera/pantallas/ajustes_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object datos, [int codigo = 200]) =>
    http.Response(jsonEncode(datos), codigo, headers: {'content-type': 'application/json; charset=utf-8'});

/// API simulada que conoce un único token, «bueno».
Future<http.Response> _api(http.Request p) async {
  if (p.url.path == '/api/v1/acceso/demo') return _json({'estado': 'ok', 'token': 'bueno'}, 201);
  if (p.url.path == '/api/v1/acceso/login') {
    final datos = jsonDecode(p.body) as Map;
    return datos['password'] == 'correcta'
        ? _json({'estado': 'ok', 'token': 'bueno'})
        : _json({'estado': 'error', 'mensaje': 'El correo o la contraseña no son correctos'}, 401);
  }
  if (p.headers['Authorization'] != 'Bearer bueno') return _json({'estado': 'error', 'mensaje': 'Token no válido'}, 401);
  final hasta = DateTime.now().add(const Duration(hours: 5, minutes: 30, seconds: 30));
  return _json({'nombre': 'Invitado', 'correo': null, 'demo': true, 'demoHasta': hasta.toUtc().toIso8601String()});
}

void main() {
  late SharedPreferences prefs;
  late Sesion sesion;

  Future<void> abrir(WidgetTester t, {String? token, Future<http.Response> Function(http.Request) api = _api}) async {
    SharedPreferences.setMockInitialValues({'token': ?token});
    prefs = await SharedPreferences.getInstance();
    sesion = Sesion(ApiClient(url: 'http://prueba/', cliente: MockClient(api)), prefs);
    await t.pumpWidget(MiCarteraApp(ajustes: Ajustes(prefs), sesion: sesion));
    await t.pumpAndSettle();
  }

  testWidgets('la demo entra en la app y se puede salir', (t) async {
    await abrir(t);
    await t.tap(find.text('Probar la demo'));
    await t.pumpAndSettle();
    expect(prefs.getString('token'), 'bueno');

    await t.tap(find.text('Ajustes').last);
    await t.pumpAndSettle();
    expect(find.text('Esta demo se borrará en 5 h 30 min'), findsOneWidget);

    await t.tap(find.text('Salir'));
    await t.pumpAndSettle();
    await t.tap(find.text('Salir').last);
    await t.pumpAndSettle();
    expect(find.text('Probar la demo'), findsOneWidget);
    expect(prefs.getString('token'), isNull);
  });

  testWidgets('el login muestra el error y, si es correcto, entra', (t) async {
    await abrir(t);
    await t.tap(find.text('Ya tengo cuenta'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await t.pumpAndSettle();
    expect(find.text('Rellena este campo'), findsNWidgets(2));

    await t.enterText(find.byType(EditableText).first, 'ana@example.com');
    await t.enterText(find.byType(EditableText).last, 'mala');
    await t.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await t.pumpAndSettle();
    expect(find.text('El correo o la contraseña no son correctos'), findsOneWidget);

    await t.enterText(find.byType(EditableText).last, 'correcta');
    await t.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await t.pumpAndSettle();
    expect(sesion.conectado, isTrue);
    expect(find.text('Movimientos'), findsWidgets);
  });

  testWidgets('si el token guardado ya no vale, vuelve a la bienvenida con un aviso', (t) async {
    await abrir(t, token: 'viejo');
    expect(find.textContaining('Tu sesión ha caducado'), findsOneWidget);
    expect(prefs.getString('token'), isNull);
  });

  testWidgets('sin conexión avisa y deja reintentar', (t) async {
    await abrir(t, api: (_) async => throw http.ClientException('sin red'));
    await t.tap(find.text('Probar la demo'));
    await t.pumpAndSettle();
    expect(find.textContaining('No se puede conectar'), findsOneWidget);
    expect(find.text('Probar la demo'), findsOneWidget);
  });

  test('tiempo que le queda a la demo', () {
    final ahora = DateTime(2026, 1, 1, 12);
    expect(tiempoDeDemo(DateTime(2026, 1, 1, 12, 45), ahora), 'Esta demo se borrará en 45 min');
    expect(tiempoDeDemo(DateTime(2026, 1, 1, 11), ahora), 'Esta demo está a punto de borrarse');
  });
}
