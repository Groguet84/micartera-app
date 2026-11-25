import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ajustes.dart';
import 'core/api_client.dart';
import 'core/config.dart';
import 'core/sesion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(MiCarteraApp(
    ajustes: Ajustes(prefs),
    sesion: Sesion(ApiClient(url: urlApi), prefs),
  ));
}
