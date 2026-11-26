import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../modelos/categoria.dart';
import '../widgets/cargador.dart';
import '../widgets/comunes.dart';

/// Categorías de gasto y de ingreso, con sus subcategorías.
class CategoriasScreen extends StatelessWidget {
  const CategoriasScreen({super.key, required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Categorías'),
          bottom: const TabBar(tabs: [Tab(text: 'Gastos'), Tab(text: 'Ingresos')]),
        ),
        body: TabBarView(children: [
          for (final tipo in Categoria.tipos) _ListaCategorias(api: api, tipo: tipo),
        ]),
      ),
    );
  }
}

class _ListaCategorias extends StatelessWidget {
  const _ListaCategorias({required this.api, required this.tipo});

  final ApiClient api;
  final String tipo;

  Future<List<Categoria>> _pedir() async => [
        for (final c in await api.get('/categorias', {'tipo': tipo}) as List<dynamic>)
          Categoria.fromJson(c as Map<String, dynamic>),
      ];

  void _editar(BuildContext context, {Categoria? categoria, Categoria? padre}) => showDialog<void>(
        context: context,
        builder: (_) => _CategoriaDialogo(api: api, tipo: tipo, categoria: categoria, padre: padre),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: tipo,
        onPressed: () => _editar(context),
        icon: const Icon(Icons.add),
        label: const Text('Nueva categoría'),
      ),
      body: Cargador<List<Categoria>>(
        api: api,
        pedir: _pedir,
        construir: (context, categorias, _) {
          if (categorias.isEmpty) {
            return ListView(children: [
              const SizedBox(height: 120),
              VistaVacia(icono: Icons.label_outline, texto: 'No hay categorías de ${tipo == 'gasto' ? 'gastos' : 'ingresos'}.'),
            ]);
          }
          return AnchoMaximo(
            maximo: 720,
            child: ListView(padding: const EdgeInsets.fromLTRB(8, 8, 8, 96), children: [
              for (final c in categorias) ...[
                ListTile(
                  title: Text(c.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () => _editar(context, categoria: c),
                  trailing: IconButton(
                    onPressed: () => _editar(context, padre: c),
                    icon: const Icon(Icons.add),
                    tooltip: 'Añadir subcategoría a ${c.nombre}',
                  ),
                ),
                for (final s in c.subcategorias)
                  ListTile(
                    contentPadding: const EdgeInsets.only(left: 40, right: 16),
                    leading: const Icon(Icons.subdirectory_arrow_right, size: 18),
                    title: Text(s.nombre),
                    onTap: () => _editar(context, categoria: s),
                  ),
                const Divider(height: 1),
              ],
            ]),
          );
        },
      ),
    );
  }
}

/// Crear o renombrar una categoría. Con [padre], crea una subcategoría suya.
class _CategoriaDialogo extends StatefulWidget {
  const _CategoriaDialogo({required this.api, required this.tipo, this.categoria, this.padre});

  final ApiClient api;
  final String tipo;
  final Categoria? categoria;
  final Categoria? padre;

  @override
  State<_CategoriaDialogo> createState() => _CategoriaDialogoState();
}

class _CategoriaDialogoState extends State<_CategoriaDialogo> {
  late final _nombre = TextEditingController(text: widget.categoria?.nombre);
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _hacer(Future<void> Function() accion) async {
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await accion();
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _guardar() {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty) return setState(() => _error = 'Ponle un nombre');
    final categoria = widget.categoria;
    _hacer(() => categoria == null
        ? widget.api.post('/categorias', {'nombre': nombre, 'tipo': widget.tipo, 'padre': widget.padre?.id})
        : widget.api.put('/categorias/${categoria.id}', {'nombre': nombre}));
  }

  Future<void> _borrar() async {
    final categoria = widget.categoria!;
    final seguro = await confirmar(context, '¿Borrar «${categoria.nombre}»?',
        detalle: 'Sus movimientos se conservan, pero quedarán sin categoría.');
    if (seguro) _hacer(() => widget.api.delete('/categorias/${categoria.id}'));
  }

  @override
  Widget build(BuildContext context) {
    final titulo = widget.categoria != null
        ? 'Editar categoría'
        : widget.padre != null
            ? 'Nueva subcategoría de ${widget.padre!.nombre}'
            : 'Nueva categoría';
    return AlertDialog(
      title: Text(titulo),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: _nombre,
          autofocus: true,
          maxLength: 100,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Nombre'),
          onSubmitted: (_) => _guardar(),
        ),
        if (_error != null) MensajeError(_error!),
      ]),
      actions: [
        if (widget.categoria != null)
          TextButton(onPressed: _guardando ? null : _borrar, child: const Text('Borrar')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _guardando ? null : _guardar, child: const Text('Guardar')),
      ],
    );
  }
}
