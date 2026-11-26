import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Para los campos de importes y cantidades: solo deja escribir cifras, coma y
/// punto (y el signo menos si [signo] es true).
List<TextInputFormatter> soloImporte({bool signo = false}) =>
    [FilteringTextInputFormatter.allow(RegExp(signo ? r'[0-9.,\-]' : r'[0-9.,]'))];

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

/// Error que ocupa la pantalla, con botón para reintentar.
class VistaError extends StatelessWidget {
  const VistaError(this.mensaje, {super.key, required this.alReintentar});

  final String mensaje;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off_outlined, size: 56, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(mensaje, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(onPressed: alReintentar, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
          ]),
        ),
      );
}

/// Indica si un importe es positivo o negativo con una flecha, además del signo del texto
/// (así no depende solo del color).
class FlechaSigno extends StatelessWidget {
  const FlechaSigno(this.importe, {super.key, this.tamano = 18});

  final String importe;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final valor = double.tryParse(importe) ?? 0;
    if (valor == 0) return SizedBox(width: tamano);
    final colores = Theme.of(context).colorScheme;
    return Icon(
      valor > 0 ? Icons.arrow_upward : Icons.arrow_downward,
      size: tamano,
      color: valor > 0 ? colorPositivo(context) : colores.error,
    );
  }
}

/// Verde para lo positivo, legible en claro y en oscuro.
Color colorPositivo(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0CA30C) : const Color(0xFF006300);

/// Pregunta antes de hacer algo que no se puede deshacer.
Future<bool> confirmar(BuildContext context, String pregunta, {String? detalle, String boton = 'Borrar'}) async {
  final respuesta = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(pregunta),
      content: detalle == null ? null : Text(detalle),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(boton)),
      ],
    ),
  );
  return respuesta ?? false;
}

/// Mensaje breve abajo de la pantalla. Sustituye al anterior en vez de esperar a que se vaya.
void mostrarMensaje(BuildContext context, String texto) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(texto)));

/// Botón principal de un formulario, con rueda mientras guarda.
class BotonGuardar extends StatelessWidget {
  const BotonGuardar({super.key, required this.guardando, required this.alPulsar, this.texto = 'Guardar'});

  final bool guardando;
  final VoidCallback alPulsar;
  final String texto;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: guardando ? null : alPulsar,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        child: guardando ? const IndicadorPequeno() : Text(texto),
      );
}
