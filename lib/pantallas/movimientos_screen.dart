import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/formato.dart';
import '../modelos/cuenta.dart';
import '../modelos/movimiento.dart';
import '../widgets/comunes.dart';
import '../widgets/selector_mes.dart';
import 'movimiento_form.dart';

/// Movimientos de un mes, agrupados por día. Se piden por páginas al bajar.
class MovimientosScreen extends StatefulWidget {
  const MovimientosScreen({super.key, required this.api, this.hoy});

  final ApiClient api;

  /// Solo para los tests: qué día es «hoy».
  final DateTime? hoy;

  @override
  State<MovimientosScreen> createState() => _MovimientosScreenState();
}

class _MovimientosScreenState extends State<MovimientosScreen> {
  static const _porPagina = 50;

  late final DateTime _hoy = widget.hoy ?? DateTime.now();
  late DateTime _mes = DateTime(_hoy.year, _hoy.month);
  String? _tipo;
  int? _cuenta;

  List<Cuenta> _cuentas = [];
  final _movimientos = <Movimiento>[];
  int _paginas = 0;
  int _total = 0;
  bool _cargando = false;
  bool _primeraCarga = true;
  String? _error;

  /// Cambia con cada recarga, para descartar páginas que lleguen de una búsqueda anterior.
  int _busqueda = 0;

  @override
  void initState() {
    super.initState();
    widget.api.cambios.addListener(_recargar);
    _recargar();
  }

  @override
  void dispose() {
    widget.api.cambios.removeListener(_recargar);
    super.dispose();
  }

  bool get _hayMas => _movimientos.length < _total;

  Future<void> _recargar() async {
    _busqueda++;
    _paginas = 0;
    await Future.wait([_cargarPagina(), _cargarCuentas()]);
  }

  Future<void> _cargarCuentas() async {
    try {
      final datos = await widget.api.get('/cuentas') as List<dynamic>;
      if (mounted) setState(() => _cuentas = [for (final c in datos) Cuenta.fromJson(c as Map<String, dynamic>)]);
    } catch (_) {
      // Solo sirven para el filtro: si fallan, la lista se ve igual
    }
  }

  Future<void> _cargarPagina() async {
    final busqueda = _busqueda;
    final pagina = _paginas + 1;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final datos = await widget.api.get('/movimientos', {
        'mes': mesApi(_mes),
        'pagina': '$pagina',
        'porPagina': '$_porPagina',
        'tipo': ?_tipo,
        if (_cuenta != null) 'cuenta': '$_cuenta',
      }) as Map<String, dynamic>;
      if (!mounted || busqueda != _busqueda) return;
      setState(() {
        if (pagina == 1) _movimientos.clear();
        _movimientos.addAll([for (final m in datos['datos'] as List<dynamic>) Movimiento.fromJson(m as Map<String, dynamic>)]);
        _paginas = pagina;
        _total = datos['total'] as int;
        _primeraCarga = false;
      });
    } catch (e) {
      if (mounted && busqueda == _busqueda) setState(() => _error = e is ApiException ? e.mensaje : respuestaInesperada);
    } finally {
      if (mounted && busqueda == _busqueda) setState(() => _cargando = false);
    }
  }

  void _filtrar(void Function() cambio) {
    setState(cambio);
    _recargar();
  }

  void _abrir([Movimiento? movimiento]) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => MovimientoForm(api: widget.api, movimiento: movimiento, cuentaInicial: _cuenta)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        // Varias pantallas tienen botón flotante y están cargadas a la vez: cada uno necesita su propia etiqueta
        heroTag: 'movimientos',
        onPressed: _abrir,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: Column(children: [
        SizedBox(height: 4, child: _cargando && !_primeraCarga ? const LinearProgressIndicator() : null),
        AnchoMaximo(maximo: 720, child: _filtros()),
        const Divider(height: 1),
        Expanded(child: _lista()),
      ]),
    );
  }

  Widget _filtros() {
    final cuentaElegida = _cuentas.where((c) => c.id == _cuenta).firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Column(children: [
        SelectorMes(mes: _mes, ultimo: _hoy, alCambiar: (mes) => _filtrar(() => _mes = mes)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (tipo, texto) in [(null, 'Todos'), ('gasto', 'Gastos'), ('ingreso', 'Ingresos'), ('transferencia', 'Transferencias')])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(texto),
                  selected: _tipo == tipo,
                  onSelected: (_) => _filtrar(() => _tipo = tipo),
                ),
              ),
            PopupMenuButton<int?>(
              tooltip: 'Filtrar por cuenta',
              onSelected: (id) => _filtrar(() => _cuenta = id == -1 ? null : id),
              itemBuilder: (_) => [
                const PopupMenuItem(value: -1, child: Text('Todas las cuentas')),
                for (final c in _cuentas) PopupMenuItem(value: c.id, child: Text(c.nombre)),
              ],
              child: Chip(
                avatar: const Icon(Icons.account_balance_outlined, size: 18),
                label: Text(cuentaElegida?.nombre ?? 'Todas las cuentas'),
                deleteIcon: const Icon(Icons.arrow_drop_down),
                onDeleted: null,
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _lista() {
    if (_primeraCarga) {
      return _error != null ? VistaError(_error!, alReintentar: _recargar) : const Center(child: CircularProgressIndicator());
    }
    if (_movimientos.isEmpty) {
      return RefreshIndicator(
        onRefresh: _recargar,
        child: ListView(children: [
          const SizedBox(height: 80),
          VistaVacia(icono: Icons.receipt_long_outlined, texto: 'No hay movimientos ${_tipo == null && _cuenta == null ? 'este mes' : 'con estos filtros'}.'),
          if (_error != null) Padding(padding: const EdgeInsets.all(16), child: MensajeError(_error!)),
        ]),
      );
    }

    // Una fila por día (la cabecera) y una por movimiento
    final filas = <Object>[];
    for (final m in _movimientos) {
      if (filas.isEmpty || (filas.last is Movimiento && (filas.last as Movimiento).fecha != m.fecha)) filas.add(m.fecha);
      filas.add(m);
    }

    return RefreshIndicator(
      onRefresh: _recargar,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: filas.length + 1,
        itemBuilder: (context, i) {
          if (i == filas.length) return _pie();
          final fila = filas[i];
          return AnchoMaximo(
            maximo: 720,
            child: fila is DateTime ? _CabeceraDia(fila, hoy: _hoy) : _FilaMovimiento(movimiento: fila as Movimiento, alTocar: () => _abrir(fila)),
          );
        },
      ),
    );
  }

  /// Al final: pide la página siguiente, o dice cuántos hay.
  Widget _pie() {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          MensajeError(_error!),
          TextButton(onPressed: _cargarPagina, child: const Text('Reintentar')),
        ]),
      );
    }
    if (_hayMas) {
      if (!_cargando) WidgetsBinding.instance.addPostFrameCallback((_) => _cargarPagina());
      return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        _total == 1 ? '1 movimiento' : '$_total movimientos',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _CabeceraDia extends StatelessWidget {
  const _CabeceraDia(this.dia, {required this.hoy});

  final DateTime dia;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          nombreDia(dia, hoy: hoy),
          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary),
        ),
      );
}

class _FilaMovimiento extends StatelessWidget {
  const _FilaMovimiento({required this.movimiento, required this.alTocar});

  final Movimiento movimiento;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final m = movimiento;
    final cuentas = m.esTransferencia ? '${m.cuenta} → ${m.cuentaDestino}' : m.cuenta;
    final importe = m.esTransferencia ? euros(m.importe) : euros(m.importeConSigno, signo: true);

    return ListTile(
      onTap: alTocar,
      leading: CircleAvatar(
        backgroundColor: m.tipo == 'ingreso' ? tema.colorScheme.primaryContainer : tema.colorScheme.surfaceContainerHighest,
        foregroundColor: m.tipo == 'ingreso' ? tema.colorScheme.onPrimaryContainer : tema.colorScheme.onSurfaceVariant,
        child: Icon(Movimiento.iconoTipo(m.tipo), size: 20, semanticLabel: Movimiento.nombreTipo(m.tipo)),
      ),
      title: Text(m.titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(m.nota == null ? cuentas : '$cuentas · ${m.nota}', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(
        importe,
        style: tema.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: m.tipo == 'ingreso' ? colorPositivo(context) : null,
        ),
      ),
    );
  }
}
