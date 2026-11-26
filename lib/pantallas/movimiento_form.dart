import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/formato.dart';
import '../modelos/categoria.dart';
import '../modelos/cuenta.dart';
import '../modelos/movimiento.dart';
import '../widgets/comunes.dart';

/// Apuntar un gasto, un ingreso o una transferencia. Con [movimiento], lo edita o lo borra.
class MovimientoForm extends StatefulWidget {
  const MovimientoForm({super.key, required this.api, this.movimiento, this.cuentaInicial, this.hoy});

  final ApiClient api;
  final Movimiento? movimiento;
  final int? cuentaInicial;

  /// Solo para los tests: qué día es «hoy».
  final DateTime? hoy;

  @override
  State<MovimientoForm> createState() => _MovimientoFormState();
}

class _MovimientoFormState extends State<MovimientoForm> {
  final _formulario = GlobalKey<FormState>();
  late final _importe = TextEditingController(text: _m == null ? '' : numero(_m!.importe).replaceAll('.', ''));
  late final _nota = TextEditingController(text: _m?.nota);
  late String _tipo = _m?.tipo ?? 'gasto';
  late DateTime _fecha = _m?.fecha ?? _hoy;
  late int? _cuenta = _m?.cuentaId ?? widget.cuentaInicial;
  late int? _destino = _m?.cuentaDestinoId;
  late int? _categoria = _m?.categoriaId;

  List<Cuenta>? _cuentas;
  List<Categoria> _categorias = [];
  bool _guardando = false;
  String? _error;

  Movimiento? get _m => widget.movimiento;
  bool get _editando => _m != null;
  DateTime get _hoy {
    final h = widget.hoy ?? DateTime.now();
    return DateTime(h.year, h.month, h.day);
  }

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _importe.dispose();
    _nota.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() => _error = null);
    try {
      final respuestas = await Future.wait([widget.api.get('/cuentas'), widget.api.get('/categorias')]);
      final cuentas = [for (final c in respuestas[0] as List<dynamic>) Cuenta.fromJson(c as Map<String, dynamic>)];
      final categorias = [for (final c in respuestas[1] as List<dynamic>) Categoria.fromJson(c as Map<String, dynamic>)];
      if (!mounted) return;
      setState(() {
        // Las archivadas solo aparecen si este movimiento ya las usa
        _cuentas = cuentas.where((c) => !c.archivada || c.id == _cuenta || c.id == _destino).toList();
        _categorias = categorias;
        // Si no viene ninguna, se propone la primera de banco, que es con la que más se paga
        if (!_cuentas!.any((c) => c.id == _cuenta)) {
          _cuenta = (_cuentas!.where((c) => c.tipo == 'banco').firstOrNull ?? _cuentas!.firstOrNull)?.id;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.mensaje : respuestaInesperada);
    }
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
    if (_guardando || !_formulario.currentState!.validate()) return;
    final transferencia = _tipo == 'transferencia';
    final datos = {
      'tipo': _tipo,
      'importe': leerImporte(_importe.text),
      'fecha': fechaApi(_fecha),
      'cuenta': _cuenta,
      'cuentaDestino': transferencia ? _destino : null,
      'categoria': transferencia ? null : _categoria,
      'nota': _nota.text.trim().isEmpty ? null : _nota.text.trim(),
    };
    _hacer(
      () => _editando ? widget.api.put('/movimientos/${_m!.id}', datos) : widget.api.post('/movimientos', datos),
      _editando ? 'Movimiento guardado' : '${Movimiento.nombreTipo(_tipo)} apuntado',
    );
  }

  Future<void> _borrar() async {
    if (await confirmar(context, '¿Borrar este movimiento?')) {
      _hacer(() => widget.api.delete('/movimientos/${_m!.id}'), 'Movimiento borrado');
    }
  }

  Future<void> _elegirFecha() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2000),
      lastDate: DateTime(_hoy.year + 1, 12, 31),
    );
    if (fecha != null) setState(() => _fecha = fecha);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar movimiento' : 'Nuevo movimiento'),
        actions: [
          if (_editando) IconButton(onPressed: _guardando ? null : _borrar, icon: const Icon(Icons.delete_outline), tooltip: 'Borrar'),
        ],
      ),
      body: switch (_cuentas) {
        null when _error != null => VistaError(_error!, alReintentar: _cargar),
        null => const Center(child: CircularProgressIndicator()),
        [] => const VistaVacia(icono: Icons.account_balance_outlined, texto: 'Primero crea una cuenta en la pestaña Cuentas.'),
        final cuentas => AnchoMaximo(maximo: 560, child: _formularioCon(cuentas)),
      },
    );
  }

  Widget _formularioCon(List<Cuenta> cuentas) {
    final transferencia = _tipo == 'transferencia';
    final categoriasTipo = _categorias.where((c) => c.tipo == _tipo).toList();
    final idsCategoria = {for (final c in categoriasTipo) ...[c.id, for (final s in c.subcategorias) s.id]};
    if (!idsCategoria.contains(_categoria)) _categoria = null;
    if (_destino == _cuenta) _destino = null;

    return Form(
      key: _formulario,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        SegmentedButton<String>(
          segments: [
            for (final tipo in Movimiento.tipos)
              ButtonSegment(value: tipo, label: Text(tipo == 'transferencia' ? 'Transferir' : Movimiento.nombreTipo(tipo)), icon: Icon(Movimiento.iconoTipo(tipo))),
          ],
          selected: {_tipo},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _tipo = s.first),
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _importe,
          autofocus: !_editando,
          decoration: const InputDecoration(labelText: 'Importe', suffixText: '€'),
          style: Theme.of(context).textTheme.headlineSmall,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: soloImporte(),
          validator: (v) {
            final importe = leerImporte(v ?? '');
            if (importe == null || importe.startsWith('-')) return 'Escribe un importe, como 12,50';
            if (!RegExp(r'[1-9]').hasMatch(importe)) return 'El importe debe ser mayor que 0';
            return null;
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          initialValue: _cuenta,
          decoration: InputDecoration(labelText: transferencia ? 'Desde la cuenta' : 'Cuenta'),
          items: [for (final c in cuentas) DropdownMenuItem(value: c.id, child: Text(c.nombre))],
          onChanged: (v) => setState(() => _cuenta = v),
          validator: (v) => v == null ? 'Elige una cuenta' : null,
        ),
        const SizedBox(height: 16),
        if (transferencia)
          DropdownButtonFormField<int>(
            key: ValueKey('destino-$_cuenta'),
            initialValue: _destino,
            decoration: const InputDecoration(labelText: 'A la cuenta'),
            items: [for (final c in cuentas) if (c.id != _cuenta) DropdownMenuItem(value: c.id, child: Text(c.nombre))],
            onChanged: (v) => setState(() => _destino = v),
            validator: (v) => v == null ? 'Elige a qué cuenta va el dinero' : null,
          )
        else
          DropdownButtonFormField<int?>(
            key: ValueKey('categoria-$_tipo'),
            initialValue: _categoria,
            decoration: const InputDecoration(labelText: 'Categoría'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Sin categoría')),
              for (final c in categoriasTipo) ...[
                DropdownMenuItem(value: c.id, child: Text(c.nombre, style: const TextStyle(fontWeight: FontWeight.w600))),
                for (final s in c.subcategorias)
                  DropdownMenuItem(value: s.id, child: Padding(padding: const EdgeInsets.only(left: 16), child: Text(s.nombre))),
              ],
            ],
            selectedItemBuilder: (_) => [
              const Text('Sin categoría'),
              for (final c in categoriasTipo) ...[Text(c.nombre), for (final s in c.subcategorias) Text(s.etiqueta)],
            ],
            onChanged: (v) => setState(() => _categoria = v),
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
        TextFormField(
          controller: _nota,
          decoration: const InputDecoration(labelText: 'Nota (opcional)'),
          maxLength: 255,
          textCapitalization: TextCapitalization.sentences,
        ),
        if (_error != null) ...[MensajeError(_error!), const SizedBox(height: 16)],
        BotonGuardar(guardando: _guardando, alPulsar: _guardar),
      ]),
    );
  }
}
