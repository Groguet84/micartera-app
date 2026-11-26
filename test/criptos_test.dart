import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:micartera/core/formato.dart';
import 'package:micartera/modelos/cripto.dart';
import 'package:micartera/pantallas/criptos_screen.dart';
import 'package:micartera/pantallas/operacion_form.dart';

import 'api_falsa.dart';

final _hoy = DateTime(2026, 11, 26);

Map<String, dynamic> _cartera({bool alDia = true}) => {
      'monedas': [
        {
          'moneda': 'bitcoin', 'simbolo': 'BTC', 'nombre': 'Bitcoin', 'abierta': true, 'cantidad': '0.015', 'invertido': '900.00',
          'precioMedio': '60000.00000000', 'precio': alDia ? '70000.5' : null, 'cambio24h': '-2.10', 'precioFecha': null,
          'valor': alDia ? '1050.01' : null, 'ganancia': alDia ? '150.01' : null, 'porcentaje': alDia ? '16.67' : null,
          'realizado': '0.00', 'operaciones': 1,
        },
        {
          'moneda': 'solana', 'simbolo': 'SOL', 'nombre': 'Solana', 'abierta': false, 'cantidad': '0', 'invertido': '0.00',
          'precioMedio': null, 'precio': null, 'cambio24h': null, 'precioFecha': null, 'valor': '0.00', 'ganancia': '-20.00',
          'porcentaje': null, 'realizado': '-20.00', 'operaciones': 2,
        },
      ],
      'totales': {
        'invertido': '900.00', 'valor': alDia ? '1050.01' : '0.00', 'ganancia': alDia ? '150.01' : null,
        'porcentaje': alDia ? '16.67' : null, 'realizado': '-20.00', 'total': alDia ? '130.01' : null,
      },
      'preciosAlDia': alDia,
    };

Widget _app(Widget pantalla) => MaterialApp(
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: pantalla,
    );

void main() {
  late ApiFalsa api;

  setUp(() => api = ApiFalsa());

  void pantallaAlta(WidgetTester t) {
    t.view.physicalSize = const Size(420, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  testWidgets('muestra el valor, la ganancia y las monedas vendidas aparte', (t) async {
    pantallaAlta(t);
    api.cuando('GET /criptos', (_, _) => _cartera());
    await t.pumpWidget(_app(CriptosScreen(api: api.cliente())));
    await t.pumpAndSettle();

    expect(find.text('1.050,01 €'), findsNWidgets(2));
    expect(find.textContaining('+150,01 € (+16,67 %)'), findsNWidgets(2));
    expect(find.text('0,015 BTC'), findsOneWidget);
    expect(find.text('Solana'), findsNothing);
    expect(find.text('Vendidas del todo (1)'), findsOneWidget);
    expect(find.textContaining('CoinGecko no responde'), findsNothing);
  });

  testWidgets('avisa si los precios no están al día', (t) async {
    pantallaAlta(t);
    api.cuando('GET /criptos', (_, _) => _cartera(alDia: false));
    await t.pumpWidget(_app(CriptosScreen(api: api.cliente())));
    await t.pumpAndSettle();
    expect(find.textContaining('CoinGecko no responde'), findsOneWidget);
    expect(find.text('Sin precio'), findsNWidgets(2));
  });

  testWidgets('busca la moneda y apunta una compra', (t) async {
    pantallaAlta(t);
    api
      ..cuando('GET /criptos/buscar', (_, f) => f['q'] == 'bit' ? [{'id': 'bitcoin', 'simbolo': 'BTC', 'nombre': 'Bitcoin'}] : <Object>[])
      ..cuando('POST /criptos/operaciones', (d, _) => d);
    await t.pumpWidget(_app(OperacionForm(api: api.cliente(), hoy: _hoy)));
    await t.pumpAndSettle();

    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('Elige la moneda'), findsNWidgets(2));

    await t.tap(find.text('Elige la moneda').first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'b');
    await t.enterText(find.byType(TextField), 'bi');
    await t.enterText(find.byType(TextField), 'bit');
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    expect(api.peticiones.where((p) => p.startsWith('GET /criptos/buscar')), hasLength(1), reason: 'Una sola búsqueda al dejar de escribir');
    await t.tap(find.text('Bitcoin'));
    await t.pumpAndSettle();

    await t.enterText(find.widgetWithText(TextFormField, 'Cantidad comprada'), '0,015');
    await t.enterText(find.widgetWithText(TextFormField, 'Euros pagados'), '900');
    await t.pump();
    expect(find.text('A unos 60.000,00 € por BTC'), findsOneWidget);

    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(api.peticiones.last,
        'POST /criptos/operaciones {"moneda":"bitcoin","simbolo":"BTC","nombre":"Bitcoin","tipo":"compra","fecha":"2026-11-26","cantidad":"0.015","total":"900","nota":null}');
  });

  testWidgets('muestra el error de la API al vender de más', (t) async {
    pantallaAlta(t);
    api.cuando('POST /criptos/operaciones', (_, _) => const Error('El 26/11/2026 se venderían más BTC de los que había (faltarían 1)'));
    await t.pumpWidget(_app(OperacionForm(
      api: api.cliente(),
      hoy: _hoy,
      tipo: 'venta',
      moneda: const MonedaElegida(id: 'bitcoin', simbolo: 'BTC', nombre: 'Bitcoin'),
    )));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Cantidad vendida'), '1');
    await t.enterText(find.widgetWithText(TextFormField, 'Euros recibidos'), '100');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.textContaining('se venderían más BTC'), findsOneWidget);
  });

  test('precio de una moneda', () {
    expect(precioCripto('70000.5'), '70.000,50 €');
    expect(precioCripto('0.000012'), '0,000012 €');
  });
}
