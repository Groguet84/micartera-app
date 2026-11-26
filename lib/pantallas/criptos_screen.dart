import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/formato.dart';
import '../modelos/cripto.dart';
import '../widgets/cargador.dart';
import '../widgets/comunes.dart';
import '../widgets/cripto_comunes.dart';
import 'moneda_screen.dart';
import 'operacion_form.dart';

/// Las criptomonedas: lo que vale cada una con el precio de CoinGecko y lo ganado.
class CriptosScreen extends StatelessWidget {
  const CriptosScreen({super.key, required this.api});

  final ApiClient api;

  Future<CarteraCripto> _pedir() async => CarteraCripto.fromJson(await api.get('/criptos') as Map<String, dynamic>);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'criptos',
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OperacionForm(api: api))),
        icon: const Icon(Icons.add),
        label: const Text('Operación'),
      ),
      body: Cargador<CarteraCripto>(
        api: api,
        pedir: _pedir,
        construir: (context, cartera, _) {
          if (cartera.monedas.isEmpty) {
            return ListView(children: const [
              SizedBox(height: 120),
              VistaVacia(icono: Icons.currency_bitcoin, texto: 'Aún no has apuntado ninguna compra.\nAñade la primera con el botón de abajo.'),
            ]);
          }
          final abiertas = cartera.monedas.where((m) => m.abierta).toList();
          final vendidas = cartera.monedas.where((m) => !m.abierta).toList();
          void abrir(MonedaCripto m) =>
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MonedaScreen(api: api, moneda: m.id, simbolo: m.simbolo, nombre: m.nombre)));

          return AnchoMaximo(
            maximo: 720,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 96), children: [
              _Totales(cartera),
              const SizedBox(height: 16),
              for (final m in abiertas) _FilaMoneda(moneda: m, alTocar: () => abrir(m)),
              if (vendidas.isNotEmpty)
                ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                  title: Text('Vendidas del todo (${vendidas.length})'),
                  children: [for (final m in vendidas) _FilaMoneda(moneda: m, alTocar: () => abrir(m))],
                ),
              const SizedBox(height: 8),
              Text('Precios de CoinGecko', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
            ]),
          );
        },
      ),
    );
  }
}

class _Totales extends StatelessWidget {
  const _Totales(this.cartera);

  final CarteraCripto cartera;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final secundario = tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant);
    Widget linea(String texto, Widget valor) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [Expanded(child: Text(texto, style: secundario)), valor]),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Valor actual', style: secundario),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(euros(cartera.valor), style: tema.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 4),
          Ganancia(ganancia: cartera.ganancia, porcentaje: cartera.porcentaje, estilo: tema.textTheme.titleSmall),
          const SizedBox(height: 8),
          linea('Invertido en lo que tienes', Text(euros(cartera.invertido))),
          linea('Ganado o perdido al vender', Text(euros(cartera.realizado, signo: true))),
          if (!cartera.preciosAlDia) ...[
            const SizedBox(height: 12),
            Row(children: [
              Icon(Icons.info_outline, size: 16, color: tema.colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text('CoinGecko no responde: se muestran los últimos precios conocidos.', style: tema.textTheme.bodySmall),
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _FilaMoneda extends StatelessWidget {
  const _FilaMoneda({required this.moneda, required this.alTocar});

  final MonedaCripto moneda;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final m = moneda;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: alTocar,
          leading: AvatarMoneda(m.simbolo),
          title: Text(m.nombre),
          subtitle: Text(m.abierta ? '${numero(m.cantidad, decimales: null)} ${m.simbolo}' : 'Resultado: ${euros(m.realizado, signo: true)}'),
          trailing: m.abierta
              ? Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(m.valor == null ? '—' : euros(m.valor!), style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  Ganancia(ganancia: m.ganancia, porcentaje: m.porcentaje),
                ])
              : const Icon(Icons.chevron_right),
        ),
      ),
    );
  }
}
