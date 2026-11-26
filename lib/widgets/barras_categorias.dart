import 'package:flutter/material.dart';

import '../core/formato.dart';
import '../modelos/resumen.dart';

/// Lista de categorías ordenadas de más a menos: nombre, barra con su parte del
/// total e importe. Las que tienen subcategorías se despliegan al tocarlas.
/// Todas las barras miden lo mismo, para poder compararlas.
class BarrasCategorias extends StatelessWidget {
  const BarrasCategorias({super.key, required this.totales});

  final TotalesMes totales;

  @override
  Widget build(BuildContext context) {
    final total = aDouble(totales.total);
    return Column(children: [
      for (final c in totales.categorias) _Categoria(categoria: c, total: total),
    ]);
  }
}

class _Categoria extends StatefulWidget {
  const _Categoria({required this.categoria, required this.total});

  final TotalCategoria categoria;
  final double total;

  @override
  State<_Categoria> createState() => _CategoriaState();
}

class _CategoriaState extends State<_Categoria> {
  bool _abierta = false;

  @override
  Widget build(BuildContext context) {
    final subcategorias = widget.categoria.subcategorias;
    final fila = _Fila(categoria: widget.categoria, total: widget.total, abierta: subcategorias.isEmpty ? null : _abierta);
    if (subcategorias.isEmpty) return fila;

    return Column(children: [
      InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _abierta = !_abierta),
        child: fila,
      ),
      if (_abierta)
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 4),
          child: Column(children: [
            for (final s in subcategorias) _Fila(categoria: s, total: widget.total, pequena: true),
          ]),
        ),
    ]);
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.categoria, required this.total, this.pequena = false, this.abierta});

  final TotalCategoria categoria;
  final double total;
  final bool pequena;

  /// null si no tiene subcategorías que desplegar.
  final bool? abierta;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final parte = total <= 0 ? 0.0 : (aDouble(categoria.total) / total).clamp(0.0, 1.0);
    final porcentaje = (parte * 100).round();
    final texto = pequena ? tema.textTheme.bodySmall : tema.textTheme.bodyMedium;
    final desplegable = abierta == null ? '' : (abierta! ? ', desplegada' : ', toca para ver el detalle');

    return Semantics(
      label: '${categoria.nombre}: ${euros(categoria.total)}, $porcentaje por ciento$desplegable',
      button: abierta != null,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(categoria.nombre, style: texto, overflow: TextOverflow.ellipsis)),
            if (abierta != null)
              Icon(abierta! ? Icons.expand_less : Icons.expand_more, size: 20, color: tema.colorScheme.onSurfaceVariant),
            const Spacer(),
            Text('$porcentaje %', style: texto?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
            const SizedBox(width: 12),
            SizedBox(
              width: 100,
              child: Text(euros(categoria.total), textAlign: TextAlign.right, style: texto?.copyWith(fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: parte,
              minHeight: pequena ? 6 : 8,
              color: pequena ? tema.colorScheme.primary.withValues(alpha: 0.6) : tema.colorScheme.primary,
              backgroundColor: tema.colorScheme.surfaceContainerHighest,
            ),
          ),
        ]),
      ),
    );
  }
}
