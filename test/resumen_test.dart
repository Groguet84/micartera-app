import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:micartera/core/api_client.dart';
import 'package:micartera/pantallas/resumen_screen.dart';

Map<String, dynamic> _resumen(String mes, {String gastos = '100.00'}) => {
      'patrimonio': '15234.56',
      'cuentas': {'total': '14000.00', 'porTipo': {}},
      'criptos': {'invertido': '1000.00', 'valor': '1234.56', 'ganancia': '234.56', 'porcentaje': '23.46', 'realizado': '0.00', 'total': '234.56', 'preciosAlDia': false},
      'mes': mes,
      'gastos': {
        'total': gastos,
        'categorias': gastos == '0.00'
            ? []
            : [
                {'categoriaId': 1, 'categoria': 'Comida', 'total': '75.00', 'subcategorias': [{'categoriaId': 2, 'categoria': 'Súper', 'total': '75.00'}]},
                {'categoriaId': null, 'categoria': 'Sin categoría', 'total': '25.00', 'subcategorias': []},
              ],
      },
      'ingresos': {'total': '0.00', 'categorias': []},
      'balance': '-$gastos',
    };

void main() {
  late List<String> pedidos;

  Future<void> abrir(WidgetTester t, {bool falla = false}) async {
    pedidos = [];
    final api = ApiClient(
      url: 'http://prueba',
      cliente: MockClient((p) async {
        final mes = p.url.queryParameters['mes']!;
        pedidos.add(mes);
        if (falla) return http.Response(jsonEncode({'estado': 'error', 'mensaje': 'Error interno del servidor'}), 500);
        return http.Response(jsonEncode(_resumen(mes, gastos: mes == '2026-10' ? '0.00' : '100.00')), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    )..token = 't';
    await t.pumpWidget(MaterialApp(home: Scaffold(body: ResumenScreen(api: api, hoy: DateTime(2026, 11, 26)))));
    await t.pumpAndSettle();
  }

  testWidgets('muestra el patrimonio, las cifras del mes y las categorías', (t) async {
    await abrir(t);
    expect(pedidos, ['2026-11']);
    expect(find.text('15.234,56 €'), findsOneWidget);
    expect(find.text('-100,00 €'), findsOneWidget);
    expect(find.textContaining('+234,56 € (+23,46 %)'), findsOneWidget);
    expect(find.textContaining('pueden no estar al día'), findsOneWidget);
    expect(find.text('Comida'), findsOneWidget);
    expect(find.text('75 %'), findsOneWidget);
    expect(find.text('Súper'), findsNothing);

    await t.tap(find.text('Comida'));
    await t.pumpAndSettle();
    expect(find.text('Súper'), findsOneWidget);
  });

  testWidgets('cambia de mes y no deja ir al futuro', (t) async {
    await abrir(t);
    final siguiente = find.widgetWithIcon(IconButton, Icons.chevron_right);
    expect(t.widget<IconButton>(siguiente).onPressed, isNull);

    await t.tap(find.byTooltip('Mes anterior'));
    await t.pumpAndSettle();
    expect(pedidos.last, '2026-10');
    expect(find.text('Octubre de 2026'), findsOneWidget);
    expect(find.text('No hay gastos este mes'), findsOneWidget);

    await t.tap(siguiente);
    await t.pumpAndSettle();
    expect(pedidos.last, '2026-11');
  });

  testWidgets('una respuesta con otra forma no deja la pantalla cargando', (t) async {
    final api = ApiClient(url: 'http://prueba', cliente: MockClient((_) async => http.Response('{"otra":"cosa"}', 200)))..token = 't';
    await t.pumpWidget(MaterialApp(home: Scaffold(body: ResumenScreen(api: api))));
    await t.pumpAndSettle();
    expect(find.text(respuestaInesperada), findsOneWidget);
  });

  testWidgets('si falla, avisa y deja reintentar', (t) async {
    await abrir(t, falla: true);
    expect(find.text('Error interno del servidor'), findsOneWidget);
    await t.tap(find.text('Reintentar'));
    await t.pumpAndSettle();
    expect(pedidos, hasLength(2));
  });
}
