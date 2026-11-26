import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:micartera/pantallas/categorias_screen.dart';

import 'api_falsa.dart';

void main() {
  testWidgets('crea subcategorías, renombra y muestra los errores de la API', (t) async {
    final api = ApiFalsa();
    final gastos = <Map<String, dynamic>>[
      {'id': 1, 'nombre': 'Comida', 'etiqueta': 'Comida', 'tipo': 'gasto', 'padreId': null, 'subcategorias': <Object>[]},
    ];
    api.cuando('GET /categorias', (_, f) => f['tipo'] == 'gasto' ? gastos : <Object>[]);
    api.cuando('POST /categorias', (d, _) {
      (gastos[0]['subcategorias'] as List).add({'id': 2, 'nombre': d!['nombre'], 'etiqueta': 'Comida › ${d['nombre']}', 'tipo': 'gasto', 'padreId': 1});
      return {};
    });
    api.cuando('DELETE /categorias/1', (_, _) => const Error('Esta categoría tiene subcategorías: bórralas o muévelas primero', 409));

    await t.pumpWidget(MaterialApp(home: CategoriasScreen(api: api.cliente())));
    await t.pumpAndSettle();

    await t.tap(find.byTooltip('Añadir subcategoría a Comida'));
    await t.pumpAndSettle();
    expect(find.text('Nueva subcategoría de Comida'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Súper');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(api.peticiones, contains('POST /categorias {"nombre":"Súper","tipo":"gasto","padre":1}'));
    expect(find.text('Súper'), findsOneWidget);

    await t.tap(find.text('Comida'));
    await t.pumpAndSettle();
    await t.tap(find.text('Borrar'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Borrar'));
    await t.pumpAndSettle();
    expect(find.textContaining('tiene subcategorías'), findsOneWidget);

    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ingresos'));
    await t.pumpAndSettle();
    expect(find.text('No hay categorías de ingresos.'), findsOneWidget);
  });
}
