import 'package:flutter/material.dart';

import '../core/ajustes.dart';
import '../core/api_client.dart';
import '../core/sesion.dart';
import '../widgets/comunes.dart';
import 'categorias_screen.dart';

class AjustesScreen extends StatefulWidget {
  const AjustesScreen({super.key, required this.ajustes, required this.sesion});

  final Ajustes ajustes;
  final Sesion sesion;

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      await widget.sesion.cargarUsuario();
      if (mounted) setState(() => _error = null);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    }
  }

  Future<void> _salir() async {
    final esDemo = widget.sesion.usuario?.esDemo ?? false;
    final seguro = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Salir?'),
        content: Text(esDemo
            ? 'No podrás volver a entrar en esta demo, pero puedes crear otra.'
            : 'Tendrás que volver a escribir tu correo y tu contraseña.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Salir')),
        ],
      ),
    );
    if (seguro == true) await widget.sesion.cerrar();
  }

  @override
  Widget build(BuildContext context) {
    final titulo = Theme.of(context).textTheme.titleMedium;
    return AnchoMaximo(
      maximo: 560,
      child: ListenableBuilder(
        listenable: Listenable.merge([widget.ajustes, widget.sesion]),
        builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
          Text('Tu cuenta', style: titulo),
          const SizedBox(height: 8),
          _cuenta(),
          const SizedBox(height: 24),
          Text('Datos', style: titulo),
          const SizedBox(height: 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.label_outline),
              title: const Text('Categorías'),
              subtitle: const Text('De gastos y de ingresos, con subcategorías'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => CategoriasScreen(api: widget.sesion.api)),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Tema', style: titulo),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
              ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
            ],
            selected: {widget.ajustes.tema},
            onSelectionChanged: (s) => widget.ajustes.cambiarTema(s.first),
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(onPressed: _salir, icon: const Icon(Icons.logout), label: const Text('Salir')),
        ]),
      ),
    );
  }

  Widget _cuenta() {
    final usuario = widget.sesion.usuario;
    if (usuario == null) {
      return _error == null ? const LinearProgressIndicator() : MensajeError(_error!);
    }
    return Card(
      child: ListTile(
        leading: Icon(usuario.esDemo ? Icons.hourglass_bottom : Icons.person_outline),
        title: Text(usuario.nombre),
        subtitle: Text(usuario.esDemo ? tiempoDeDemo(usuario.demoHasta!, DateTime.now()) : usuario.correo ?? ''),
      ),
    );
  }
}

/// «Esta demo se borrará en 3 h 20 min».
String tiempoDeDemo(DateTime hasta, DateTime ahora) {
  final queda = hasta.difference(ahora);
  if (queda.inMinutes < 1) return 'Esta demo está a punto de borrarse';
  final horas = queda.inHours;
  final minutos = queda.inMinutes % 60;
  return 'Esta demo se borrará en ${horas > 0 ? '$horas h ' : ''}$minutos min';
}
