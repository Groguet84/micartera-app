class Categoria {
  const Categoria({
    required this.id,
    required this.nombre,
    required this.etiqueta,
    required this.tipo,
    this.padreId,
    this.subcategorias = const [],
  });

  static const tipos = ['gasto', 'ingreso'];

  final int id;
  final String nombre;

  /// «Comida › Súper» para las subcategorías.
  final String etiqueta;
  final String tipo;
  final int? padreId;
  final List<Categoria> subcategorias;

  factory Categoria.fromJson(Map<String, dynamic> json) => Categoria(
        id: json['id'] as int,
        nombre: json['nombre'] as String,
        etiqueta: json['etiqueta'] as String,
        tipo: json['tipo'] as String,
        padreId: json['padreId'] as int?,
        subcategorias: [
          for (final s in (json['subcategorias'] as List<dynamic>? ?? const [])) Categoria.fromJson(s as Map<String, dynamic>),
        ],
      );
}
