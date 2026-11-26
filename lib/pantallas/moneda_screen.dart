import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/formato.dart';
import '../modelos/cripto.dart';
import '../widgets/cargador.dart';
import '../widgets/comunes.dart';
import '../widgets/cripto_comunes.dart';
import 'operacion_form.dart';

/// Una moneda: sus cifras y sus compras y ventas.
class MonedaScreen extends StatelessWidget {
  const MonedaScreen({super.key, required this.api, required this.moneda, required this.simbolo, required this.nombre});

  final ApiClient api;
  final String moneda;
  final String simbolo;
  final String nombre;

  Future<(MonedaCripto?, List<OperacionCripto>)> _pedir() async {
    final respuestas = await Future.wait([api.get('/criptos'), api.get('/criptos/operaciones', {'moneda': moneda})]);
    final cartera = CarteraCripto.fromJson(respuestas[0] as Map<String, dynamic>);
    return (
      cartera.monedas.where((m) => m.id == moneda).firstOrNull,
      [for (final o in respuestas[1] as List<dynamic>) OperacionCripto.fromJson(o as Map<String, dynamic>)],
    );
  }

  void _operar(BuildContext context, {String tipo = 'compra', OperacionCripto? operacion}) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OperacionForm(
            api: api,
            operacion: operacion,
            tipo: tipo,
            moneda: MonedaElegida(id: moneda, simbolo: simbolo, nombre: nombre),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$nombre ($simbolo)')),
      body: Cargador<(MonedaCripto?, List<OperacionCripto>)>(
        api: api,
        pedir: _pedir,
        construir: (context, datos, _) {
          final (m, operaciones) = datos;
          if (m == null) {
            return ListView(children: const [SizedBox(height: 120), VistaVacia(icono: Icons.currency_bitcoin, texto: 'Ya no tienes operaciones de esta moneda.')]);
          }
          return AnchoMaximo(
            maximo: 720,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              _Cifras(m),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: FilledButton.icon(onPressed: () => _operar(context), icon: const Icon(Icons.add), label: const Text('Comprar'))),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: m.abierta ? () => _operar(context, tipo: 'venta') : null,
                    icon: const Icon(Icons.remove),
                    label: const Text('Vender'),
                  ),
                ),
              ]),
              const SizedBox(height: 24),
              Text('Operaciones', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final o in operaciones)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => _operar(context, operacion: o),
                  leading: Icon(o.esVenta ? Icons.remove_circle_outline : Icons.add_circle_outline),
                  title: Text('${o.esVenta ? 'Venta' : 'Compra'} de ${numero(o.cantidad, decimales: null)} ${o.simbolo}'),
                  subtitle: Text('${fechaCorta(o.fecha)} · a ${precioCripto(o.precio)}${o.nota == null ? '' : ' · ${o.nota}'}'),
                  trailing: Text(euros(o.total), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                ),
            ]),
          );
        },
      ),
    );
  }
}

class _Cifras extends StatelessWidget {
  const _Cifras(this.m);

  final MonedaCripto m;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final secundario = tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant);
    Widget fila(String texto, String valor) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [Expanded(child: Text(texto, style: secundario)), Text(valor, style: const TextStyle(fontWeight: FontWeight.w600))]),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            AvatarMoneda(m.simbolo),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.valor == null ? 'Sin precio' : euros(m.valor!), style: tema.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
                if (m.abierta) Ganancia(ganancia: m.ganancia, porcentaje: m.porcentaje),
              ]),
            ),
          ]),
          const Divider(height: 32),
          fila('Tienes', '${numero(m.cantidad, decimales: null)} ${m.simbolo}'),
          if (m.precio != null)
            fila('Precio actual', '${precioCripto(m.precio!)}${m.cambio24h == null ? '' : '  (${numero(m.cambio24h!, signo: true)} % en 24 h)'}'),
          if (m.precioMedio != null) fila('Precio medio de compra', precioCripto(m.precioMedio!)),
          fila('Invertido en lo que tienes', euros(m.invertido)),
          fila('Ganado o perdido al vender', euros(m.realizado, signo: true)),
        ]),
      ),
    );
  }
}
