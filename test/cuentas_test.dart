import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:micartera/pantallas/cuentas_screen.dart';

import 'api_falsa.dart';

Map<String, dynamic> _cuenta(int id, String nombre, String saldo, {String tipo = 'banco', bool archivada = false}) =>
    {'id': id, 'nombre': nombre, 'tipo': tipo, 'saldoInicial': '1000.00', 'saldo': saldo, 'archivada': archivada, 'nota': null};

void main() {
  late ApiFalsa api;
  late List<Map<String, dynamic>> cuentas;

  Future<void> abrir(WidgetTester t) async {
    // Una pantalla de móvil alta, para que el formulario quepa entero
    t.view.physicalSize = const Size(420, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    api = ApiFalsa();
    cuentas = [
      _cuenta(1, 'Banco', '1500.10'),
      _cuenta(2, 'Cartera', '-0.20', tipo: 'efectivo'),
      _cuenta(3, 'Antigua', '999.00', archivada: true),
    ];
    api.cuando('GET /cuentas', (_, _) => cuentas);
    api.cuando('POST /cuentas', (d, _) {
      cuentas.add(_cuenta(4, d!['nombre'] as String, d['saldoInicial'] as String, tipo: d['tipo'] as String));
      return cuentas.last;
    });
    api.cuando('PUT /cuentas/1', (d, _) => cuentas[0] = _cuenta(1, d!['nombre'] as String, '1500.10', archivada: d['archivada'] as bool));
    api.cuando('DELETE /cuentas/1', (_, _) => const Error('La cuenta tiene movimientos (3): si ya no la usas, archívala', 409));
    await t.pumpWidget(MaterialApp(home: CuentasScreen(api: api.cliente())));
    await t.pumpAndSettle();
  }

  testWidgets('lista las cuentas y suma solo las activas', (t) async {
    await abrir(t);
    expect(find.text('1.499,90 €'), findsOneWidget);
    expect(find.text('-0,20 €'), findsOneWidget);
    expect(find.text('Antigua'), findsNothing);
    await t.tap(find.text('Archivadas (1)'));
    await t.pumpAndSettle();
    expect(find.text('Antigua'), findsOneWidget);
  });

  testWidgets('crea una cuenta y la lista se actualiza', (t) async {
    await abrir(t);
    await t.tap(find.text('Nueva cuenta'));
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('Ponle un nombre'), findsOneWidget);

    await t.enterText(find.widgetWithText(TextFormField, 'Nombre'), 'Hucha');
    await t.tap(find.text('Ahorro'));
    // Las letras no se pueden escribir; un número mal escrito da aviso
    await t.enterText(find.widgetWithText(TextFormField, 'Saldo inicial'), 'doce');
    expect(find.widgetWithText(TextFormField, 'doce'), findsNothing);
    await t.enterText(find.widgetWithText(TextFormField, 'Saldo inicial'), '12,3,4');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.textContaining('Escribe un importe'), findsOneWidget);

    await t.enterText(find.widgetWithText(TextFormField, 'Saldo inicial'), '1.250,5');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(api.peticiones, contains('POST /cuentas {"nombre":"Hucha","tipo":"ahorro","saldoInicial":"1250.5","nota":null,"archivada":false}'));
    expect(find.text('Hucha'), findsOneWidget);
    expect(find.text('2.750,40 €'), findsOneWidget);
  });

  testWidgets('archiva una cuenta y muestra por qué no se puede borrar', (t) async {
    await abrir(t);
    await t.tap(find.text('Banco').first);
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '1000,00'), findsOneWidget);

    await t.tap(find.byTooltip('Borrar'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Borrar'));
    await t.pumpAndSettle();
    expect(find.textContaining('tiene movimientos (3)'), findsOneWidget);

    await t.tap(find.text('Archivada'));
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(api.peticiones.where((p) => p.startsWith('PUT /cuentas/1') && p.contains('"archivada":true')), hasLength(1));
    expect(find.text('Archivadas (2)'), findsOneWidget);
  });
}
