import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/formato.dart';
import '../modelos/cuenta.dart';
import '../widgets/comunes.dart';

/// Crear una cuenta, o editarla, archivarla y borrarla si se recibe [cuenta].
class CuentaForm extends StatefulWidget {
  const CuentaForm({super.key, required this.api, this.cuenta});

  final ApiClient api;
  final Cuenta? cuenta;

  @override
  State<CuentaForm> createState() => _CuentaFormState();
}

class _CuentaFormState extends State<CuentaForm> {
  final _formulario = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.cuenta?.nombre);
  late final _saldoInicial = TextEditingController(
    text: widget.cuenta == null ? '' : numero(widget.cuenta!.saldoInicial).replaceAll('.', ''),
  );
  late final _nota = TextEditingController(text: widget.cuenta?.nota);
  late String _tipo = widget.cuenta?.tipo ?? 'banco';
  late bool _archivada = widget.cuenta?.archivada ?? false;
  bool _guardando = false;
  String? _error;

  bool get _editando => widget.cuenta != null;

  @override
  void dispose() {
    _nombre.dispose();
    _saldoInicial.dispose();
    _nota.dispose();
    super.dispose();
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
    final datos = {
      'nombre': _nombre.text.trim(),
      'tipo': _tipo,
      'saldoInicial': leerImporte(_saldoInicial.text) ?? '0',
      'nota': _nota.text.trim().isEmpty ? null : _nota.text.trim(),
      'archivada': _archivada,
    };
    _hacer(
      () => _editando ? widget.api.put('/cuentas/${widget.cuenta!.id}', datos) : widget.api.post('/cuentas', datos),
      _editando ? 'Cuenta guardada' : 'Cuenta creada',
    );
  }

  Future<void> _borrar() async {
    final seguro = await confirmar(context, '¿Borrar «${widget.cuenta!.nombre}»?',
        detalle: 'Solo se pueden borrar las cuentas sin movimientos. Si ya no la usas, también puedes archivarla.');
    if (seguro) _hacer(() => widget.api.delete('/cuentas/${widget.cuenta!.id}'), 'Cuenta borrada');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar cuenta' : 'Nueva cuenta'),
        actions: [
          if (_editando) IconButton(onPressed: _guardando ? null : _borrar, icon: const Icon(Icons.delete_outline), tooltip: 'Borrar'),
        ],
      ),
      body: AnchoMaximo(
        maximo: 560,
        child: Form(
          key: _formulario,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            TextFormField(
              controller: _nombre,
              decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Por ejemplo, Banco o Cartera'),
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => (v ?? '').trim().isEmpty ? 'Ponle un nombre' : null,
            ),
            const SizedBox(height: 8),
            Text('Tipo', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final tipo in Cuenta.tipos)
                ChoiceChip(
                  showCheckmark: false,
                  avatar: Icon(Cuenta.iconoTipo(tipo), size: 18),
                  label: Text(Cuenta.nombreTipo(tipo)),
                  selected: _tipo == tipo,
                  onSelected: (_) => setState(() => _tipo = tipo),
                ),
            ]),
            const SizedBox(height: 20),
            TextFormField(
              controller: _saldoInicial,
              decoration: const InputDecoration(
                labelText: 'Saldo inicial',
                suffixText: '€',
                helperText: 'Lo que había antes del primer movimiento que apuntes',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              inputFormatters: soloImporte(signo: true),
              validator: (v) => (v ?? '').trim().isEmpty || leerImporte(v!) != null ? null : 'Escribe un importe, como 1250,50',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nota,
              decoration: const InputDecoration(labelText: 'Nota (opcional)'),
              maxLength: 255,
            ),
            if (_editando)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Archivada'),
                subtitle: const Text('No suma en el total, pero conserva sus movimientos'),
                value: _archivada,
                onChanged: (v) => setState(() => _archivada = v),
              ),
            if (_error != null) ...[const SizedBox(height: 8), MensajeError(_error!)],
            const SizedBox(height: 16),
            BotonGuardar(guardando: _guardando, alPulsar: _guardar),
          ]),
        ),
      ),
    );
  }
}
