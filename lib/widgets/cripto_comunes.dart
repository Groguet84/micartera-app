import 'package:flutter/material.dart';

import '../core/formato.dart';
import 'comunes.dart';

/// Círculo con el símbolo de la moneda ("BTC").
class AvatarMoneda extends StatelessWidget {
  const AvatarMoneda(this.simbolo, {super.key});

  final String simbolo;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return CircleAvatar(
      backgroundColor: colores.secondaryContainer,
      foregroundColor: colores.onSecondaryContainer,
      child: FittedBox(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Text(simbolo.length > 4 ? simbolo.substring(0, 4) : simbolo, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

/// "+12,90 € (+1,07 %)" con flecha. Si no hay dato, «Sin precio».
class Ganancia extends StatelessWidget {
  const Ganancia({super.key, required this.ganancia, this.porcentaje, this.estilo});

  final String? ganancia;
  final String? porcentaje;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    final g = ganancia;
    if (g == null) return Text('Sin precio', style: estilo ?? Theme.of(context).textTheme.bodySmall);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      FlechaSigno(g, tamano: (estilo?.fontSize ?? 12) + 2),
      Text(
        ' ${euros(g, signo: true)}${porcentaje == null ? '' : ' (${numero(porcentaje!, signo: true)} %)'}',
        style: estilo ?? Theme.of(context).textTheme.bodySmall,
      ),
    ]);
  }
}
