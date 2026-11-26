import 'package:flutter/material.dart';

import '../core/formato.dart';

/// «‹ Noviembre de 2026 ›». No deja pasar de [ultimo].
class SelectorMes extends StatelessWidget {
  const SelectorMes({super.key, required this.mes, required this.ultimo, required this.alCambiar});

  final DateTime mes;
  final DateTime ultimo;
  final ValueChanged<DateTime> alCambiar;

  @override
  Widget build(BuildContext context) {
    final texto = nombreMes(mes);
    final haySiguiente = DateTime(mes.year, mes.month).isBefore(DateTime(ultimo.year, ultimo.month));
    return Row(children: [
      IconButton(
        onPressed: () => alCambiar(DateTime(mes.year, mes.month - 1)),
        icon: const Icon(Icons.chevron_left),
        tooltip: 'Mes anterior',
      ),
      Expanded(
        child: Text(
          '${texto[0].toUpperCase()}${texto.substring(1)}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      IconButton(
        onPressed: haySiguiente ? () => alCambiar(DateTime(mes.year, mes.month + 1)) : null,
        icon: const Icon(Icons.chevron_right),
        tooltip: 'Mes siguiente',
      ),
    ]);
  }
}
