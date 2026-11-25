import 'package:flutter/material.dart';

/// Verde azulado de la marca. De él salen todos los colores del tema.
const colorMarca = Color(0xFF00796B);

ThemeData crearTema(Brightness brillo) {
  final colores = ColorScheme.fromSeed(seedColor: colorMarca, brightness: brillo);
  return ThemeData(
    colorScheme: colores,
    cardTheme: CardThemeData(
      elevation: 0,
      color: colores.surfaceContainerLow,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colores.outlineVariant),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
  );
}
