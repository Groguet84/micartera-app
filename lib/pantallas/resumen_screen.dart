import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/formato.dart';
import '../modelos/resumen.dart';
import '../widgets/barras_categorias.dart';
import '../widgets/comunes.dart';

/// Patrimonio de hoy y gastos e ingresos del mes elegido.
class ResumenScreen extends StatefulWidget {
  const ResumenScreen({super.key, required this.api, this.hoy});

  final ApiClient api;

  /// Solo para los tests: qué día es «hoy».
  final DateTime? hoy;

  @override
  State<ResumenScreen> createState() => _ResumenScreenState();
}

class _ResumenScreenState extends State<ResumenScreen> {
  late final DateTime _mesActual = _primerDia(widget.hoy ?? DateTime.now());
  late DateTime _mes = _mesActual;
  Resumen? _resumen;
  String? _error;
  bool _cargando = false;
  int _peticion = 0;

  static DateTime _primerDia(DateTime f) => DateTime(f.year, f.month);

  @override
  void initState() {
    super.initState();
    widget.api.cambios.addListener(_cargar);
    _cargar();
  }

  @override
  void dispose() {
    widget.api.cambios.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    final peticion = ++_peticion;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final datos = await widget.api.get('/resumen', {'mes': mesApi(_mes)});
      // Si mientras tanto se ha pedido otro mes, esta respuesta ya no sirve
      if (!mounted || peticion != _peticion) return;
      setState(() => _resumen = Resumen.fromJson(datos as Map<String, dynamic>));
    } on ApiException catch (e) {
      if (mounted && peticion == _peticion) setState(() => _error = e.mensaje);
    } catch (_) {
      // Respuesta con otra forma (por ejemplo, una versión distinta de la API)
      if (mounted && peticion == _peticion) setState(() => _error = respuestaInesperada);
    } finally {
      if (mounted && peticion == _peticion) setState(() => _cargando = false);
    }
  }

  void _cambiarMes(int meses) {
    _mes = DateTime(_mes.year, _mes.month + meses);
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final resumen = _resumen;
    if (resumen == null) {
      return _error != null
          ? VistaError(_error!, alReintentar: _cargar)
          : const Center(child: CircularProgressIndicator());
    }

    final ancho = MediaQuery.sizeOf(context).width >= 1000;
    final cabecera = [
      _Patrimonio(resumen),
      const SizedBox(height: 16),
      _SelectorMes(
        mes: _mes,
        alAnterior: () => _cambiarMes(-1),
        alSiguiente: _mes.isBefore(_mesActual) ? () => _cambiarMes(1) : null,
      ),
      const SizedBox(height: 8),
      _CifrasMes(resumen),
      if (_error != null) ...[const SizedBox(height: 16), MensajeError(_error!)],
    ];
    final listas = [
      _Seccion(titulo: 'Gastos por categoría', totales: resumen.gastos, vacio: 'No hay gastos este mes'),
      const SizedBox(height: 16),
      _Seccion(titulo: 'Ingresos por categoría', totales: resumen.ingresos, vacio: 'No hay ingresos este mes'),
    ];

    return Column(children: [
      // Al cambiar de mes se siguen viendo los datos anteriores mientras llegan los nuevos
      SizedBox(height: 4, child: _cargando ? const LinearProgressIndicator() : null),
      Expanded(
        child: RefreshIndicator(
          onRefresh: _cargar,
          child: AnchoMaximo(
            maximo: 1200,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: ancho
                  ? [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Column(children: cabecera)),
                        const SizedBox(width: 24),
                        Expanded(child: Column(children: listas)),
                      ]),
                    ]
                  : [...cabecera, const SizedBox(height: 16), ...listas],
            ),
          ),
        ),
      ),
    ]);
  }
}

class _Patrimonio extends StatelessWidget {
  const _Patrimonio(this.resumen);

  final Resumen resumen;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final criptos = resumen.criptos;
    final secundario = tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Patrimonio hoy', style: secundario),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(euros(resumen.patrimonio), style: tema.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 16),
          _Linea(icono: Icons.account_balance_outlined, texto: 'Cuentas', importe: euros(resumen.totalCuentas)),
          const SizedBox(height: 8),
          _Linea(
            icono: Icons.currency_bitcoin,
            texto: 'Criptomonedas',
            importe: euros(criptos.valor),
            detalle: criptos.ganancia == null
                ? null
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    FlechaSigno(criptos.ganancia!, tamano: 14),
                    Text(
                      ' ${euros(criptos.ganancia!, signo: true)}'
                      '${criptos.porcentaje == null ? '' : ' (${numero(criptos.porcentaje!, signo: true)} %)'}',
                      style: tema.textTheme.bodySmall,
                    ),
                  ]),
          ),
          if (!criptos.preciosAlDia) ...[
            const SizedBox(height: 12),
            Row(children: [
              Icon(Icons.info_outline, size: 16, color: tema.colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(child: Text('Algunos precios de cripto pueden no estar al día.', style: tema.textTheme.bodySmall)),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea({required this.icono, required this.texto, required this.importe, this.detalle});

  final IconData icono;
  final String texto;
  final String importe;
  final Widget? detalle;

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icono, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(texto)),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(importe, style: const TextStyle(fontWeight: FontWeight.w600)),
          ?detalle,
        ]),
      ]);
}

class _SelectorMes extends StatelessWidget {
  const _SelectorMes({required this.mes, required this.alAnterior, required this.alSiguiente});

  final DateTime mes;
  final VoidCallback alAnterior;
  final VoidCallback? alSiguiente;

  @override
  Widget build(BuildContext context) {
    final texto = nombreMes(mes);
    return Row(children: [
      IconButton(onPressed: alAnterior, icon: const Icon(Icons.chevron_left), tooltip: 'Mes anterior'),
      Expanded(
        child: Text(
          '${texto[0].toUpperCase()}${texto.substring(1)}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      IconButton(onPressed: alSiguiente, icon: const Icon(Icons.chevron_right), tooltip: 'Mes siguiente'),
    ]);
  }
}

/// Ingresos, gastos y balance del mes.
class _CifrasMes extends StatelessWidget {
  const _CifrasMes(this.resumen);

  final Resumen resumen;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: _Cifra(titulo: 'Ingresos', importe: euros(resumen.ingresos.total))),
        const SizedBox(width: 8),
        Expanded(child: _Cifra(titulo: 'Gastos', importe: euros(resumen.gastos.total))),
        const SizedBox(width: 8),
        Expanded(
          child: _Cifra(
            titulo: 'Balance',
            importe: euros(resumen.balance, signo: true),
            icono: FlechaSigno(resumen.balance, tamano: 16),
          ),
        ),
      ]);
}

class _Cifra extends StatelessWidget {
  const _Cifra({required this.titulo, required this.importe, this.icono});

  final String titulo;
  final String importe;
  final Widget? icono;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Row(children: [
            if (icono != null) ...[icono!, const SizedBox(width: 2)],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(importe, style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.totales, required this.vacio});

  final String titulo;
  final TotalesMes totales;
  final String vacio;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (totales.categorias.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(vacio))
            else
              BarrasCategorias(totales: totales),
          ]),
        ),
      );
}
