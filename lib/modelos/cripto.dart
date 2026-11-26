/// Lo que se tiene de una moneda y lo que vale (GET /criptos).
class MonedaCripto {
  const MonedaCripto({
    required this.id,
    required this.simbolo,
    required this.nombre,
    required this.abierta,
    required this.cantidad,
    required this.invertido,
    required this.realizado,
    required this.operaciones,
    this.precioMedio,
    this.precio,
    this.cambio24h,
    this.valor,
    this.ganancia,
    this.porcentaje,
  });

  /// Id de CoinGecko ("bitcoin").
  final String id;
  final String simbolo;
  final String nombre;

  /// false si ya se vendió todo.
  final bool abierta;
  final String cantidad;
  final String invertido;

  /// Lo ganado o perdido en las ventas.
  final String realizado;
  final int operaciones;
  final String? precioMedio;

  /// null si CoinGecko no ha dado precio.
  final String? precio;
  final String? cambio24h;
  final String? valor;
  final String? ganancia;
  final String? porcentaje;

  factory MonedaCripto.fromJson(Map<String, dynamic> json) => MonedaCripto(
        id: json['moneda'] as String,
        simbolo: json['simbolo'] as String,
        nombre: json['nombre'] as String,
        abierta: json['abierta'] as bool,
        cantidad: json['cantidad'] as String,
        invertido: json['invertido'] as String,
        realizado: json['realizado'] as String,
        operaciones: json['operaciones'] as int,
        precioMedio: json['precioMedio'] as String?,
        precio: json['precio'] as String?,
        cambio24h: json['cambio24h'] as String?,
        valor: json['valor'] as String?,
        ganancia: json['ganancia'] as String?,
        porcentaje: json['porcentaje'] as String?,
      );
}

/// Todas las monedas y los totales.
class CarteraCripto {
  const CarteraCripto({
    required this.monedas,
    required this.invertido,
    required this.valor,
    required this.realizado,
    required this.preciosAlDia,
    this.ganancia,
    this.porcentaje,
  });

  final List<MonedaCripto> monedas;
  final String invertido;
  final String valor;
  final String realizado;
  final bool preciosAlDia;

  /// null si falta el precio de alguna moneda.
  final String? ganancia;
  final String? porcentaje;

  factory CarteraCripto.fromJson(Map<String, dynamic> json) {
    final totales = json['totales'] as Map<String, dynamic>;
    return CarteraCripto(
      monedas: [for (final m in json['monedas'] as List<dynamic>) MonedaCripto.fromJson(m as Map<String, dynamic>)],
      invertido: totales['invertido'] as String,
      valor: totales['valor'] as String,
      realizado: totales['realizado'] as String,
      ganancia: totales['ganancia'] as String?,
      porcentaje: totales['porcentaje'] as String?,
      preciosAlDia: json['preciosAlDia'] as bool,
    );
  }
}

/// Una compra o una venta.
class OperacionCripto {
  const OperacionCripto({
    required this.id,
    required this.moneda,
    required this.simbolo,
    required this.nombre,
    required this.tipo,
    required this.fecha,
    required this.cantidad,
    required this.total,
    required this.precio,
    this.nota,
  });

  final int id;
  final String moneda;
  final String simbolo;
  final String nombre;
  final String tipo;
  final DateTime fecha;
  final String cantidad;

  /// Euros pagados o recibidos.
  final String total;

  /// Euros por moneda.
  final String precio;
  final String? nota;

  bool get esVenta => tipo == 'venta';

  factory OperacionCripto.fromJson(Map<String, dynamic> json) => OperacionCripto(
        id: json['id'] as int,
        moneda: json['moneda'] as String,
        simbolo: json['simbolo'] as String,
        nombre: json['nombre'] as String,
        tipo: json['tipo'] as String,
        fecha: DateTime.parse(json['fecha'] as String),
        cantidad: json['cantidad'] as String,
        total: json['total'] as String,
        precio: json['precio'] as String,
        nota: json['nota'] as String?,
      );
}

/// Una moneda que se puede elegir: la que devuelve el buscador.
class MonedaElegida {
  const MonedaElegida({required this.id, required this.simbolo, required this.nombre});

  final String id;
  final String simbolo;
  final String nombre;

  factory MonedaElegida.fromJson(Map<String, dynamic> json) =>
      MonedaElegida(id: json['id'] as String, simbolo: json['simbolo'] as String, nombre: json['nombre'] as String);
}
