import 'package:flutter/material.dart';

import '../core/ajustes.dart';
import '../widgets/comunes.dart';

class AjustesScreen extends StatelessWidget {
  const AjustesScreen({super.key, required this.ajustes});

  final Ajustes ajustes;

  @override
  Widget build(BuildContext context) {
    return AnchoMaximo(
      maximo: 560,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Tema', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ListenableBuilder(
          listenable: ajustes,
          builder: (context, _) => SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
              ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
            ],
            selected: {ajustes.tema},
            onSelectionChanged: (s) => ajustes.cambiarTema(s.first),
          ),
        ),
      ]),
    );
  }
}
