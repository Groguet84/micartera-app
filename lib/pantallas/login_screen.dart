import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/sesion.dart';
import '../widgets/comunes.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.sesion});

  final Sesion sesion;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formulario = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _password = TextEditingController();
  bool _cargando = false;
  bool _oculta = true;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_cargando || !_formulario.currentState!.validate()) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await widget.sesion.entrar(_correo.text.trim(), _password.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  String? _obligatorio(String? valor) => (valor ?? '').trim().isEmpty ? 'Rellena este campo' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Entrar')),
      body: AnchoMaximo(
        maximo: 440,
        child: Form(
          key: _formulario,
          child: AutofillGroup(
            child: ListView(padding: const EdgeInsets.all(24), children: [
              TextFormField(
                controller: _correo,
                decoration: const InputDecoration(labelText: 'Correo', prefixIcon: Icon(Icons.email_outlined)),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: _obligatorio,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _oculta = !_oculta),
                    icon: Icon(_oculta ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    tooltip: _oculta ? 'Mostrar contraseña' : 'Ocultar contraseña',
                  ),
                ),
                obscureText: _oculta,
                autofillHints: const [AutofillHints.password],
                validator: _obligatorio,
                onFieldSubmitted: (_) => _entrar(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                MensajeError(_error!),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _cargando ? null : _entrar,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: _cargando ? const IndicadorPequeno() : const Text('Entrar'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
