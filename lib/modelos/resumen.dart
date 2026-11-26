/// Lo que devuelve GET /resumen. Los importes son texto exacto ("12.50").
class Resumen {
  const Resumen({
    required this.mes,
    required this.patrimonio,
    required this.totalCuentas,
    required this.criptos,
    required this.gastos,
    required this.ingresos,
    required this.balance,
  });

  final DateTime mes;
  final String patrimonio;
  final String totalCuentas;
  final ResumenCriptos criptos;
  final TotalesMes gastos;
  final TotalesMes ingresos;
  final String balance;

  factory Resumen.fromJson(Map<String, dynamic> json) => Resumen(
        mes: DateTime.parse('${json['mes']}-01'),
        patrimonio: json['patrimonio'] as String,
        totalCuentas: (json['cuentas'] as Map<String, dynamic>)['total'] as String,
        criptos: ResumenCriptos.fromJson(json['criptos'] as Map<String, dynamic>),
        gastos: TotalesMes.fromJson(json['gastos'] as Map<String, dynamic>),
        ingresos: TotalesMes.fromJson(json['ingresos'] as Map<String, dynamic>),
        balance: json['balance'] as String,
      );
}

class ResumenCriptos {
  const ResumenCriptos({required this.valor, required this.ganancia, required this.porcentaje, required this.preciosAlDia});

  final String valor;

  /// null si falta el precio de alguna moneda.
  final String? ganancia;
  final String? porcentaje;
  final bool preciosAlDia;

  factory ResumenCriptos.fromJson(Map<String, dynamic> json) => ResumenCriptos(
        valor: json['valor'] as String,
        ganancia: json['ganancia'] as String?,
        porcentaje: json['porcentaje'] as String?,
        preciosAlDia: json['preciosAlDia'] as bool,
      );
}

/// Gastos o ingresos del mes, por categoría principal (de más a menos).
class TotalesMes {
  const TotalesMes({required this.total, required this.categorias});

  final String total;
  final List<TotalCategoria> categorias;

  factory TotalesMes.fromJson(Map<String, dynamic> json) => TotalesMes(
        total: json['total'] as String,
        categorias: [
          for (final c in json['categorias'] as List<dynamic>) TotalCategoria.fromJson(c as Map<String, dynamic>),
        ],
      );
}

class TotalCategoria {
  const TotalCategoria({required this.id, required this.nombre, required this.total, this.subcategorias = const []});

  /// null para «Sin categoría».
  final int? id;
  final String nombre;
  final String total;
  final List<TotalCategoria> subcategorias;

  factory TotalCategoria.fromJson(Map<String, dynamic> json) => TotalCategoria(
        id: json['categoriaId'] as int?,
        nombre: json['categoria'] as String,
        total: json['total'] as String,
        subcategorias: [
          for (final s in (json['subcategorias'] as List<dynamic>? ?? const []))
            TotalCategoria.fromJson(s as Map<String, dynamic>),
        ],
      );
}
