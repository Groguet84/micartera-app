import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/sesion.dart';
import '../widgets/comunes.dart';
import 'login_screen.dart';

class BienvenidaScreen extends StatefulWidget {
  const BienvenidaScreen({super.key, required this.sesion});

  final Sesion sesion;

  @override
  State<BienvenidaScreen> createState() => _BienvenidaScreenState();
}

class _BienvenidaScreenState extends State<BienvenidaScreen> {
  bool _cargando = false;
  String? _error;

  Future<void> _probarDemo() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await widget.sesion.empezarDemo(); // al conectar, la app muestra el inicio
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _irALogin() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => LoginScreen(sesion: widget.sesion)),
      );

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final aviso = widget.sesion.aviso;

    return Scaffold(
      body: SafeArea(
        child: AnchoMaximo(
          maximo: 440,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Icon(Icons.account_balance_wallet_outlined, size: 72, color: tema.colorScheme.primary),
                const SizedBox(height: 16),
                Text('MiCartera', textAlign: TextAlign.center, style: tema.textTheme.displaySmall),
                const SizedBox(height: 8),
                Text(
                  'Tus cuentas, tus gastos y tus criptomonedas, en un solo sitio.',
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodyLarge,
                ),
                const SizedBox(height: 32),
                if (aviso != null) ...[
                  MensajeError(aviso),
                  const SizedBox(height: 16),
                ],
                if (_error != null) ...[
                  MensajeError(_error!),
                  const SizedBox(height: 16),
                ],
                FilledButton.icon(
                  onPressed: _cargando ? null : _probarDemo,
                  icon: _cargando ? const IndicadorPequeno() : const Icon(Icons.play_arrow),
                  label: Text(_cargando ? 'Preparando la demo...' : 'Probar la demo'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _cargando ? null : _irALogin,
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  child: const Text('Ya tengo cuenta'),
                ),
                const SizedBox(height: 24),
                Text(
                  'La demo es solo tuya: crea datos inventados que se borran a las 24 horas. No pide ningún dato personal.',
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodySmall,
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
