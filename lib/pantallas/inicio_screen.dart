import 'package:flutter/material.dart';

import '../core/ajustes.dart';
import '../core/sesion.dart';
import 'ajustes_screen.dart';
import 'criptos_screen.dart';
import 'cuentas_screen.dart';
import 'movimientos_screen.dart';
import 'resumen_screen.dart';

/// Las secciones de la app: barra inferior en el móvil y lateral en pantallas anchas.
class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key, required this.ajustes, required this.sesion});

  final Ajustes ajustes;
  final Sesion sesion;

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  static const _anchoEscritorio = 720.0;

  int _actual = 0;

  // Secciones ya abiertas. Las demás no se construyen (ni piden datos) hasta que se visitan.
  final _visitadas = <int>{0};

  late final _secciones = <({String nombre, IconData icono, Widget pantalla})>[
    (nombre: 'Resumen', icono: Icons.pie_chart_outline, pantalla: ResumenScreen(api: widget.sesion.api)),
    (nombre: 'Movimientos', icono: Icons.swap_vert, pantalla: MovimientosScreen(api: widget.sesion.api)),
    (nombre: 'Cuentas', icono: Icons.account_balance_outlined, pantalla: CuentasScreen(api: widget.sesion.api)),
    (nombre: 'Criptos', icono: Icons.currency_bitcoin, pantalla: CriptosScreen(api: widget.sesion.api)),
    (nombre: 'Ajustes', icono: Icons.settings_outlined, pantalla: AjustesScreen(ajustes: widget.ajustes, sesion: widget.sesion)),
  ];

  void _ir(int i) => setState(() {
        _actual = i;
        _visitadas.add(i);
      });

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final escritorio = ancho >= _anchoEscritorio;
    // IndexedStack conserva cada sección (su posición, sus filtros...) al cambiar de una a otra
    final contenido = IndexedStack(index: _actual, children: [
      for (var i = 0; i < _secciones.length; i++)
        _visitadas.contains(i) ? _secciones[i].pantalla : const SizedBox.shrink(),
    ]);

    return Scaffold(
      appBar: AppBar(title: Text(_secciones[_actual].nombre)),
      body: !escritorio
          ? contenido
          : Row(children: [
              NavigationRail(
                selectedIndex: _actual,
                onDestinationSelected: _ir,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final s in _secciones)
                    NavigationRailDestination(icon: Icon(s.icono), label: Text(s.nombre)),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: contenido),
            ]),
      bottomNavigationBar: escritorio
          ? null
          : NavigationBar(
              selectedIndex: _actual,
              onDestinationSelected: _ir,
              destinations: [
                for (final s in _secciones) NavigationDestination(icon: Icon(s.icono), label: s.nombre),
              ],
            ),
    );
  }
}
