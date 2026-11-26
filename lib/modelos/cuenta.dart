import 'package:flutter/material.dart';

class Cuenta {
  const Cuenta({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.saldoInicial,
    required this.saldo,
    required this.archivada,
    this.nota,
  });

  static const tipos = ['banco', 'efectivo', 'ahorro', 'otro'];

  final int id;
  final String nombre;
  final String tipo;
  final String saldoInicial;
  final String saldo;
  final bool archivada;
  final String? nota;

  factory Cuenta.fromJson(Map<String, dynamic> json) => Cuenta(
        id: json['id'] as int,
        nombre: json['nombre'] as String,
        tipo: json['tipo'] as String,
        saldoInicial: json['saldoInicial'] as String,
        saldo: json['saldo'] as String,
        archivada: json['archivada'] as bool,
        nota: json['nota'] as String?,
      );

  static String nombreTipo(String tipo) => switch (tipo) {
        'banco' => 'Banco',
        'efectivo' => 'Efectivo',
        'ahorro' => 'Ahorro',
        _ => 'Otra',
      };

  static IconData iconoTipo(String tipo) => switch (tipo) {
        'banco' => Icons.account_balance_outlined,
        'efectivo' => Icons.payments_outlined,
        'ahorro' => Icons.savings_outlined,
        _ => Icons.wallet_outlined,
      };
}
