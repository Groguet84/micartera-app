import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/ajustes.dart';
import 'core/sesion.dart';
import 'core/tema.dart';
import 'pantallas/bienvenida_screen.dart';
import 'pantallas/inicio_screen.dart';

class MiCarteraApp extends StatefulWidget {
  const MiCarteraApp({super.key, required this.ajustes, required this.sesion});

  final Ajustes ajustes;
  final Sesion sesion;

  @override
  State<MiCarteraApp> createState() => _MiCarteraAppState();
}

class _MiCarteraAppState extends State<MiCarteraApp> {
  final _navegador = GlobalKey<NavigatorState>();
  late bool _conectado = widget.sesion.conectado;

  @override
  void initState() {
    super.initState();
    widget.sesion.addListener(_alCambiarSesion);
  }

  @override
  void dispose() {
    widget.sesion.removeListener(_alCambiarSesion);
    super.dispose();
  }

  /// Al entrar o salir, cierra lo que hubiera abierto encima y cambia la pantalla principal.
  void _alCambiarSesion() {
    if (_conectado == widget.sesion.conectado) return;
    _navegador.currentState?.popUntil((ruta) => ruta.isFirst);
    setState(() => _conectado = widget.sesion.conectado);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.ajustes,
      builder: (context, _) => MaterialApp(
        title: 'MiCartera',
        navigatorKey: _navegador,
        debugShowCheckedModeBanner: false,
        theme: crearTema(Brightness.light),
        darkTheme: crearTema(Brightness.dark),
        themeMode: widget.ajustes.tema,
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: _conectado
            ? InicioScreen(ajustes: widget.ajustes, sesion: widget.sesion)
            : BienvenidaScreen(sesion: widget.sesion),
      ),
    );
  }
}
