import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/formato.dart';
import '../modelos/cripto.dart';
import '../widgets/comunes.dart';
import '../widgets/cripto_comunes.dart';

/// Apuntar una compra o una venta. Con [operacion], la edita o la borra.
class OperacionForm extends StatefulWidget {
  const OperacionForm({super.key, required this.api, this.operacion, this.moneda, this.tipo = 'compra', this.hoy});

  final ApiClient api;
  final OperacionCripto? operacion;

  /// Moneda ya elegida (por ejemplo, desde su pantalla).
  final MonedaElegida? moneda;
  final String tipo;

  /// Solo para los tests: qué día es «hoy».
  final DateTime? hoy;

  @override
  State<OperacionForm> createState() => _OperacionFormState();
}

class _OperacionFormState extends State<OperacionForm> {
  static const _decimalesCantidad = 12;

  final _formulario = GlobalKey<FormState>();
  late final _cantidad = TextEditingController(text: _o == null ? '' : numero(_o!.cantidad, decimales: null).replaceAll('.', ''));
  late final _total = TextEditingController(text: _o == null ? '' : numero(_o!.total).replaceAll('.', ''));
  late final _nota = TextEditingController(text: _o?.nota);
  late MonedaElegida? _moneda = _o == null ? widget.moneda : MonedaElegida(id: _o!.moneda, simbolo: _o!.simbolo, nombre: _o!.nombre);
  late String _tipo = _o?.tipo ?? widget.tipo;
  late DateTime _fecha = _o?.fecha ?? _hoy;
  bool _guardando = false;
  String? _error;

  OperacionCripto? get _o => widget.operacion;
  bool get _editando => _o != null;
  DateTime get _hoy {
    final h = widget.hoy ?? DateTime.now();
    return DateTime(h.year, h.month, h.day);
  }

  @override
  void initState() {
    super.initState();
    // El precio por moneda se recalcula al escribir
    _cantidad.addListener(_actualizar);
    _total.addListener(_actualizar);
  }

  void _actualizar() => setState(() {});

  @override
  void dispose() {
    _cantidad.dispose();
    _total.dispose();
    _nota.dispose();
    super.dispose();
  }

  Future<void> _elegirMoneda() async {
    final moneda = await Navigator.of(context).push<MonedaElegida>(
      MaterialPageRoute(builder: (_) => BuscarMonedaScreen(api: widget.api)),
    );
    if (moneda != null) setState(() => _moneda = moneda);
  }

  Future<void> _elegirFecha() async {
    final fecha = await showDatePicker(context: context, initialDate: _fecha, firstDate: DateTime(2009), lastDate: _hoy);
    if (fecha != null) setState(() => _fecha = fecha);
  }

  Future<void> _hacer(Future<void> Function() accion, String mensaje) async {
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await accion();
      if (!mounted) return;
      mostrarMensaje(context, mensaje);
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _guardar() {
    if (_guardando) return;
    if (_moneda == null) return setState(() => _error = 'Elige la moneda');
    if (!_formulario.currentState!.validate()) return;
    final m = _moneda!;
    final datos = {
      'moneda': m.id,
      'simbolo': m.simbolo,
      'nombre': m.nombre,
      'tipo': _tipo,
      'fecha': fechaApi(_fecha),
      'cantidad': leerImporte(_cantidad.text, decimales: _decimalesCantidad),
      'total': leerImporte(_total.text),
      'nota': _nota.text.trim().isEmpty ? null : _nota.text.trim(),
    };
    _hacer(
      () => _editando ? widget.api.put('/criptos/operaciones/${_o!.id}', datos) : widget.api.post('/criptos/operaciones', datos),
      _editando ? 'Operación guardada' : (_tipo == 'venta' ? 'Venta apuntada' : 'Compra apuntada'),
    );
  }

  Future<void> _borrar() async {
    if (await confirmar(context, '¿Borrar esta operación?')) {
      _hacer(() => widget.api.delete('/criptos/operaciones/${_o!.id}'), 'Operación borrada');
    }
  }

  /// "A 60.000,00 € por BTC", si cantidad y total son válidos.
  String? get _precio {
    final cantidad = double.tryParse(leerImporte(_cantidad.text, decimales: _decimalesCantidad) ?? '');
    final total = double.tryParse(leerImporte(_total.text) ?? '');
    if (cantidad == null || total == null || cantidad <= 0 || _moneda == null) return null;
    // Solo orientativo: el precio exacto lo calcula la API
    final precio = total / cantidad;
    final texto = precio >= 1 ? precio.toStringAsFixed(2) : precio.toStringAsFixed(10).replaceFirst(RegExp(r'0+$'), '');
    return 'A unos ${precioCripto(texto)} por ${_moneda!.simbolo}';
  }

  String? _validarPositivo(String? v, int decimales, String ejemplo) {
    final valor = leerImporte(v ?? '', decimales: decimales);
    if (valor == null || valor.startsWith('-')) return 'Escribe una cifra, como $ejemplo';
    if (!RegExp(r'[1-9]').hasMatch(valor)) return 'Debe ser mayor que 0';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final m = _moneda;
    final venta = _tipo == 'venta';
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar operación' : 'Nueva operación'),
        actions: [
          if (_editando) IconButton(onPressed: _guardando ? null : _borrar, icon: const Icon(Icons.delete_outline), tooltip: 'Borrar'),
        ],
      ),
      body: AnchoMaximo(
        maximo: 560,
        child: Form(
          key: _formulario,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'compra', label: Text('Compra'), icon: Icon(Icons.add)),
                ButtonSegment(value: 'venta', label: Text('Venta'), icon: Icon(Icons.remove)),
              ],
              selected: {_tipo},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _tipo = s.first),
            ),
            const SizedBox(height: 16),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: _elegirMoneda,
                leading: m == null ? const Icon(Icons.search) : AvatarMoneda(m.simbolo),
                title: Text(m == null ? 'Elige la moneda' : m.nombre),
                subtitle: m == null ? const Text('Bitcoin, Ethereum...') : Text(m.simbolo),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _cantidad,
              decoration: InputDecoration(labelText: venta ? 'Cantidad vendida' : 'Cantidad comprada', suffixText: m?.simbolo),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: soloImporte(),
              validator: (v) => _validarPositivo(v, _decimalesCantidad, '0,015'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _total,
              decoration: InputDecoration(
                labelText: venta ? 'Euros recibidos' : 'Euros pagados',
                suffixText: '€',
                helperText: _precio ?? (venta ? 'Lo que te ingresaron, ya sin comisiones' : 'Lo que pagaste, comisiones incluidas'),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: soloImporte(),
              validator: (v) => _validarPositivo(v, 2, '250,00'),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _elegirFecha,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Fecha', suffixIcon: Icon(Icons.calendar_today_outlined)),
                child: Text(_fecha == _hoy ? 'Hoy, ${fechaCorta(_fecha)}' : fechaCorta(_fecha)),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(controller: _nota, decoration: const InputDecoration(labelText: 'Nota (opcional)'), maxLength: 255),
            if (_error != null) ...[MensajeError(_error!), const SizedBox(height: 16)],
            BotonGuardar(guardando: _guardando, alPulsar: _guardar),
          ]),
        ),
      ),
    );
  }
}

/// Busca monedas en CoinGecko (a través de la API) y devuelve la elegida.
class BuscarMonedaScreen extends StatefulWidget {
  const BuscarMonedaScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<BuscarMonedaScreen> createState() => _BuscarMonedaScreenState();
}

class _BuscarMonedaScreenState extends State<BuscarMonedaScreen> {
  /// Espera a que se deje de escribir, para no hacer una búsqueda por cada letra.
  static const _espera = Duration(milliseconds: 400);

  Timer? _temporizador;
  String _texto = '';
  List<MonedaElegida> _resultados = [];
  bool _buscando = false;
  String? _error;

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  void _alEscribir(String texto) {
    _temporizador?.cancel();
    _texto = texto.trim();
    if (_texto.length < 2) {
      setState(() {
        _resultados = [];
        _error = null;
      });
      return;
    }
    _temporizador = Timer(_espera, _buscar);
  }

  Future<void> _buscar() async {
    final texto = _texto;
    setState(() {
      _buscando = true;
      _error = null;
    });
    try {
      final datos = await widget.api.get('/criptos/buscar', {'q': texto}) as List<dynamic>;
      if (!mounted || texto != _texto) return;
      setState(() => _resultados = [for (final m in datos) MonedaElegida.fromJson(m as Map<String, dynamic>)]);
    } catch (e) {
      if (mounted && texto == _texto) setState(() => _error = e is ApiException ? e.mensaje : respuestaInesperada);
    } finally {
      if (mounted && texto == _texto) setState(() => _buscando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Busca por nombre o símbolo', border: InputBorder.none),
          textInputAction: TextInputAction.search,
          onChanged: _alEscribir,
        ),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4), child: _buscando ? const LinearProgressIndicator() : const SizedBox(height: 4)),
      ),
      body: AnchoMaximo(
        maximo: 720,
        child: ListView(children: [
          if (_error != null) Padding(padding: const EdgeInsets.all(16), child: MensajeError(_error!)),
          if (_resultados.isEmpty && !_buscando && _error == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                _texto.length < 2 ? 'Escribe al menos dos letras: «bit», «eth», «sol»...' : 'No se ha encontrado ninguna moneda.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final m in _resultados)
            ListTile(
              leading: AvatarMoneda(m.simbolo),
              title: Text(m.nombre),
              subtitle: Text(m.simbolo),
              onTap: () => Navigator.of(context).pop(m),
            ),
        ]),
      ),
    );
  }
}
