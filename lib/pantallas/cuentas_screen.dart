import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/formato.dart';
import '../modelos/cuenta.dart';
import '../widgets/cargador.dart';
import '../widgets/comunes.dart';
import 'cuenta_form.dart';

class CuentasScreen extends StatelessWidget {
  const CuentasScreen({super.key, required this.api});

  final ApiClient api;

  Future<List<Cuenta>> _pedir() async => [
        for (final c in await api.get('/cuentas') as List<dynamic>) Cuenta.fromJson(c as Map<String, dynamic>),
      ];

  void _abrir(BuildContext context, [Cuenta? cuenta]) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => CuentaForm(api: api, cuenta: cuenta)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        // Varias pantallas tienen botón flotante y están cargadas a la vez: cada uno necesita su propia etiqueta
        heroTag: 'cuentas',
        onPressed: () => _abrir(context),
        icon: const Icon(Icons.add),
        label: const Text('Nueva cuenta'),
      ),
      body: Cargador<List<Cuenta>>(
        api: api,
        pedir: _pedir,
        construir: (context, cuentas, _) {
          final activas = cuentas.where((c) => !c.archivada).toList();
          final archivadas = cuentas.where((c) => c.archivada).toList();
          if (cuentas.isEmpty) {
            return ListView(children: const [
              SizedBox(height: 120),
              VistaVacia(icono: Icons.account_balance_outlined, texto: 'Aún no tienes cuentas.\nCrea la primera con el botón de abajo.'),
            ]);
          }
          return AnchoMaximo(
            maximo: 720,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 96), children: [
              _Total(sumarImportes(activas.map((c) => c.saldo))),
              const SizedBox(height: 16),
              for (final c in activas) _FilaCuenta(cuenta: c, alTocar: () => _abrir(context, c)),
              if (archivadas.isNotEmpty)
                ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                  title: Text('Archivadas (${archivadas.length})'),
                  subtitle: const Text('No suman en el total'),
                  children: [for (final c in archivadas) _FilaCuenta(cuenta: c, alTocar: () => _abrir(context, c))],
                ),
            ]),
          );
        },
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.total);

  final String total;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Total en cuentas', style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(euros(total), style: tema.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
    );
  }
}

class _FilaCuenta extends StatelessWidget {
  const _FilaCuenta({required this.cuenta, required this.alTocar});

  final Cuenta cuenta;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final negativo = cuenta.saldo.startsWith('-');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: alTocar,
          leading: CircleAvatar(
            backgroundColor: tema.colorScheme.primaryContainer,
            foregroundColor: tema.colorScheme.onPrimaryContainer,
            child: Icon(Cuenta.iconoTipo(cuenta.tipo)),
          ),
          title: Text(cuenta.nombre),
          subtitle: Text(Cuenta.nombreTipo(cuenta.tipo)),
          trailing: Text(
            euros(cuenta.saldo),
            style: tema.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: negativo ? tema.colorScheme.error : null,
            ),
          ),
        ),
      ),
    );
  }
}
