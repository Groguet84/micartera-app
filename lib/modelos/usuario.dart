class Usuario {
  const Usuario({required this.nombre, this.correo, this.demoHasta});

  final String nombre;
  final String? correo;

  /// Cuándo se borra la cuenta, si es de demostración.
  final DateTime? demoHasta;

  bool get esDemo => demoHasta != null;

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
        nombre: json['nombre'] as String,
        correo: json['correo'] as String?,
        demoHasta: json['demoHasta'] == null ? null : DateTime.parse(json['demoHasta'] as String).toLocal(),
      );
}
