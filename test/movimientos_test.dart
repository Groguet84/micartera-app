import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:micartera/pantallas/movimiento_form.dart';
import 'package:micartera/pantallas/movimientos_screen.dart';

import 'api_falsa.dart';

final _hoy = DateTime(2026, 11, 26);

Map<String, dynamic> _mov(int id, String fecha, {String tipo = 'gasto', String importe = '10.00', String? categoria = 'Comida › Súper', String? destino}) => {
      'id': id, 'fecha': fecha, 'tipo': tipo, 'importe': importe,
      'cuentaId': 1, 'cuenta': 'Banco',
      'cuentaDestinoId': destino == null ? null : 2, 'cuentaDestino': destino,
      'categoriaId': categoria == null ? null : 11, 'categoria': categoria, 'nota': null,
    };

const _cuentas = [
  {'id': 1, 'nombre': 'Banco', 'tipo': 'banco', 'saldoInicial': '0.00', 'saldo': '100.00', 'archivada': false, 'nota': null},
  {'id': 2, 'nombre': 'Cartera', 'tipo': 'efectivo', 'saldoInicial': '0.00', 'saldo': '20.00', 'archivada': false, 'nota': null},
  {'id': 3, 'nombre': 'Vieja', 'tipo': 'banco', 'saldoInicial': '0.00', 'saldo': '0.00', 'archivada': true, 'nota': null},
];

const _categorias = [
  {'id': 10, 'nombre': 'Comida', 'etiqueta': 'Comida', 'tipo': 'gasto', 'padreId': null, 'subcategorias': [
    {'id': 11, 'nombre': 'Súper', 'etiqueta': 'Comida › Súper', 'tipo': 'gasto', 'padreId': 10},
  ]},
  {'id': 20, 'nombre': 'Nómina', 'etiqueta': 'Nómina', 'tipo': 'ingreso', 'padreId': null, 'subcategorias': <Object>[]},
];

Widget _app(Widget pantalla) => MaterialApp(
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: pantalla,
    );

void main() {
  late ApiFalsa api;

  setUp(() {
    api = ApiFalsa()
      ..cuando('GET /cuentas', (_, _) => _cuentas)
      ..cuando('GET /categorias', (_, _) => _categorias);
  });

  void pantallaAlta(WidgetTester t) {
    t.view.physicalSize = const Size(420, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  testWidgets('agrupa por días y pide más páginas al bajar', (t) async {
    pantallaAlta(t);
    // 60 movimientos del mes: la primera página trae 50
    final todos = [for (var i = 0; i < 60; i++) _mov(i, '2026-11-${(25 - i ~/ 3).toString().padLeft(2, '0')}')];
    api.cuando('GET /movimientos', (_, f) {
      final pagina = int.parse(f['pagina']!);
      return {'datos': todos.skip((pagina - 1) * 50).take(50).toList(), 'total': 60, 'pagina': pagina, 'porPagina': 50, 'paginas': 2};
    });
    await t.pumpWidget(_app(MovimientosScreen(api: api.cliente(), hoy: _hoy)));
    await t.pumpAndSettle();

    expect(find.text('Miércoles, 25 de noviembre'), findsOneWidget);
    expect(find.text('-10,00 €'), findsWidgets);
    expect(api.peticiones.where((p) => p.startsWith('GET /movimientos')), hasLength(1));

    await t.scrollUntilVisible(
      find.text('60 movimientos'),
      500,
      scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down),
    );
    expect(api.peticiones.where((p) => p.startsWith('GET /movimientos')), hasLength(2));
  });

  testWidgets('filtra por tipo y por mes', (t) async {
    final filtros = <Map<String, String>>[];
    api.cuando('GET /movimientos', (_, f) {
      filtros.add(f);
      return {'datos': <Object>[], 'total': 0, 'pagina': 1, 'porPagina': 50, 'paginas': 0};
    });
    await t.pumpWidget(_app(MovimientosScreen(api: api.cliente(), hoy: _hoy)));
    await t.pumpAndSettle();
    expect(find.text('No hay movimientos este mes.'), findsOneWidget);

    await t.tap(find.text('Ingresos'));
    await t.pumpAndSettle();
    expect(filtros.last['tipo'], 'ingreso');
    expect(find.text('No hay movimientos con estos filtros.'), findsOneWidget);

    await t.tap(find.byTooltip('Mes anterior'));
    await t.pumpAndSettle();
    expect(filtros.last['mes'], '2026-10');
    expect(filtros.last['tipo'], 'ingreso');
  });

  testWidgets('apunta un gasto con categoría', (t) async {
    pantallaAlta(t);
    api.cuando('POST /movimientos', (d, _) => d);
    await t.pumpWidget(_app(MovimientoForm(api: api.cliente(), hoy: _hoy)));
    await t.pumpAndSettle();

    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.textContaining('Escribe un importe'), findsOneWidget);

    await t.enterText(find.widgetWithText(TextFormField, 'Importe'), '0');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('El importe debe ser mayor que 0'), findsOneWidget);

    await t.enterText(find.widgetWithText(TextFormField, 'Importe'), '12,5');
    await t.tap(find.text('Sin categoría'));
    await t.pumpAndSettle();
    expect(find.text('Nómina'), findsNothing, reason: 'Solo se ofrecen categorías de gasto');
    await t.tap(find.text('Súper').last);
    await t.pumpAndSettle();
    expect(find.text('Comida › Súper'), findsOneWidget);
    expect(find.text('Hoy, 26/11/2026'), findsOneWidget);

    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(api.peticiones.last,
        'POST /movimientos {"tipo":"gasto","importe":"12.5","fecha":"2026-11-26","cuenta":1,"cuentaDestino":null,"categoria":11,"nota":null}');
  });

  testWidgets('una transferencia pide la cuenta de destino y no ofrece las archivadas', (t) async {
    pantallaAlta(t);
    api.cuando('POST /movimientos', (d, _) => d);
    await t.pumpWidget(_app(MovimientoForm(api: api.cliente(), hoy: _hoy)));
    await t.pumpAndSettle();

    await t.tap(find.text('Transferir'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Importe'), '50');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('Elige a qué cuenta va el dinero'), findsOneWidget);

    await t.tap(find.text('A la cuenta'));
    await t.pumpAndSettle();
    expect(find.text('Vieja'), findsNothing);
    await t.tap(find.text('Cartera').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(api.peticiones.last, contains('"tipo":"transferencia","importe":"50"'));
    expect(api.peticiones.last, contains('"cuenta":1,"cuentaDestino":2,"categoria":null'));
  });

  testWidgets('edita y borra un movimiento', (t) async {
    pantallaAlta(t);
    final movimiento = _mov(7, '2026-11-20', importe: '1234.50');
    api
      ..cuando('GET /movimientos', (_, _) => {'datos': [movimiento], 'total': 1, 'pagina': 1, 'porPagina': 50, 'paginas': 1})
      ..cuando('PUT /movimientos/7', (d, _) => d)
      ..cuando('DELETE /movimientos/7', (_, _) => {'estado': 'ok'});
    await t.pumpWidget(_app(MovimientosScreen(api: api.cliente(), hoy: _hoy)));
    await t.pumpAndSettle();

    await t.tap(find.text('Comida › Súper'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '1234,50'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextFormField, 'Importe'), '20');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(api.peticiones.any((p) => p.startsWith('PUT /movimientos/7') && p.contains('"importe":"20"')), isTrue);

    await t.tap(find.text('Comida › Súper'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Borrar'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Borrar'));
    await t.pumpAndSettle();
    expect(api.peticiones, contains('DELETE /movimientos/7'));
    expect(find.text('Movimiento borrado'), findsOneWidget);
  });
}
