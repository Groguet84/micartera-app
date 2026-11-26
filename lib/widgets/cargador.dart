import 'package:flutter/material.dart';

import '../core/api_client.dart';
import 'comunes.dart';

/// Pide unos datos a la API y los muestra. Se encarga de la carga, de los errores
/// y de volver a pedirlos cuando algo cambia en la app.
class Cargador<T> extends StatefulWidget {
  const Cargador({super.key, required this.api, required this.pedir, required this.construir});

  final ApiClient api;
  final Future<T> Function() pedir;
  final Widget Function(BuildContext context, T datos, Future<void> Function() recargar) construir;

  @override
  State<Cargador<T>> createState() => _CargadorState<T>();
}

class _CargadorState<T> extends State<Cargador<T>> {
  T? _datos;
  bool _hayDatos = false;
  String? _error;
  int _peticion = 0;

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
    try {
      final datos = await widget.pedir();
      if (!mounted || peticion != _peticion) return;
      setState(() {
        _datos = datos;
        _hayDatos = true;
        _error = null;
      });
    } catch (e) {
      if (!mounted || peticion != _peticion) return;
      setState(() => _error = e is ApiException ? e.mensaje : respuestaInesperada);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hayDatos) {
      return _error != null ? VistaError(_error!, alReintentar: _cargar) : const Center(child: CircularProgressIndicator());
    }
    return Column(children: [
      if (_error != null) Padding(padding: const EdgeInsets.all(8), child: MensajeError(_error!)),
      Expanded(child: RefreshIndicator(onRefresh: _cargar, child: widget.construir(context, _datos as T, _cargar))),
    ]);
  }
}
