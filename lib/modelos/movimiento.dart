import 'package:flutter/material.dart';

class Movimiento {
  const Movimiento({
    required this.id,
    required this.fecha,
    required this.tipo,
    required this.importe,
    required this.cuentaId,
    required this.cuenta,
    this.cuentaDestinoId,
    this.cuentaDestino,
    this.categoriaId,
    this.categoria,
    this.nota,
  });

  static const tipos = ['gasto', 'ingreso', 'transferencia'];

  final int id;
  final DateTime fecha;
  final String tipo;

  /// Siempre positivo; el tipo dice si entra o sale.
  final String importe;
  final int cuentaId;
  final String cuenta;
  final int? cuentaDestinoId;
  final String? cuentaDestino;
  final int? categoriaId;

  /// «Comida › Súper».
  final String? categoria;
  final String? nota;

  bool get esTransferencia => tipo == 'transferencia';

  /// Con signo, como se muestra: los gastos restan y los ingresos suman.
  String get importeConSigno => switch (tipo) {
        'gasto' => '-$importe',
        'ingreso' => importe,
        _ => importe,
      };

  String get titulo => esTransferencia ? 'Transferencia' : categoria ?? 'Sin categoría';

  factory Movimiento.fromJson(Map<String, dynamic> json) => Movimiento(
        id: json['id'] as int,
        fecha: DateTime.parse(json['fecha'] as String),
        tipo: json['tipo'] as String,
        importe: json['importe'] as String,
        cuentaId: json['cuentaId'] as int,
        cuenta: json['cuenta'] as String,
        cuentaDestinoId: json['cuentaDestinoId'] as int?,
        cuentaDestino: json['cuentaDestino'] as String?,
        categoriaId: json['categoriaId'] as int?,
        categoria: json['categoria'] as String?,
        nota: json['nota'] as String?,
      );

  static String nombreTipo(String tipo) => switch (tipo) {
        'gasto' => 'Gasto',
        'ingreso' => 'Ingreso',
        _ => 'Transferencia',
      };

  static IconData iconoTipo(String tipo) => switch (tipo) {
        'gasto' => Icons.north_east,
        'ingreso' => Icons.south_west,
        _ => Icons.swap_horiz,
      };
}
