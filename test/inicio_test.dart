import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:micartera/core/ajustes.dart';
import 'package:micartera/core/sesion.dart';
import 'package:micartera/pantallas/inicio_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_falsa.dart';

void main() {
  testWidgets('cada sección pide sus datos la primera vez que se abre', (t) async {
    // Sin rutas registradas: todas las pantallas muestran error, pero aquí
    // solo interesa qué se pide y cuándo.
    final api = ApiFalsa();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final sesion = Sesion(api.cliente(), prefs);

    await t.pumpWidget(MaterialApp(home: InicioScreen(ajustes: Ajustes(prefs), sesion: sesion)));
    await t.pumpAndSettle();
    expect(api.peticiones, contains('GET /resumen'));
    expect(api.peticiones.where((p) => p.startsWith('GET /movimientos') || p.startsWith('GET /criptos')), isEmpty);

    await t.tap(find.text('Criptos'));
    await t.pumpAndSettle();
    expect(api.peticiones, contains('GET /criptos'));
    expect(api.peticiones.where((p) => p.startsWith('GET /movimientos')), isEmpty);

    // Volver a una sección ya abierta no la vuelve a cargar
    final antes = api.peticiones.length;
    await t.tap(find.text('Resumen'));
    await t.pumpAndSettle();
    expect(api.peticiones.length, antes);
  });
}
