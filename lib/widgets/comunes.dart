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
