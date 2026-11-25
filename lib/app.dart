import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/ajustes.dart';
import 'core/tema.dart';
import 'pantallas/inicio_screen.dart';

class MiCarteraApp extends StatelessWidget {
  const MiCarteraApp({super.key, required this.ajustes});

  final Ajustes ajustes;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ajustes,
      builder: (context, _) => MaterialApp(
        title: 'MiCartera',
        debugShowCheckedModeBanner: false,
        theme: crearTema(Brightness.light),
        darkTheme: crearTema(Brightness.dark),
        themeMode: ajustes.tema,
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: InicioScreen(ajustes: ajustes),
      ),
    );
  }
}
