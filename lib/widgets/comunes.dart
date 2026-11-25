import 'package:flutter/material.dart';

/// Centra el contenido y limita su ancho, para que no se estire en pantallas grandes.
class AnchoMaximo extends StatelessWidget {
  const AnchoMaximo({super.key, this.maximo = 900, required this.child});

  final double maximo;
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maximo), child: child),
      );
}

/// Icono y texto para pantallas sin contenido.
class VistaVacia extends StatelessWidget {
  const VistaVacia({super.key, required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icono, size: 56, color: tema.colorScheme.outline),
          const SizedBox(height: 12),
          Text(texto, textAlign: TextAlign.center, style: tema.textTheme.bodyLarge),
        ]),
      ),
    );
  }
}

/// Aviso de error dentro de una pantalla o formulario.
class MensajeError extends StatelessWidget {
  const MensajeError(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: colores.errorContainer, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(Icons.error_outline, color: colores.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(child: Text(texto, style: TextStyle(color: colores.onErrorContainer))),
        ]),
      ),
    );
  }
}

/// Rueda de carga del tamaño de un botón.
class IndicadorPequeno extends StatelessWidget {
  const IndicadorPequeno({super.key});

  @override
  Widget build(BuildContext context) =>
      const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2));
}
