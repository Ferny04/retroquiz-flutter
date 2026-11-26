import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../utils/auth_validators.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.authService,
    required this.onFinished,
  });

  final AuthService authService;
  final ValueChanged<bool> onFinished;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmation = true;
  bool _loading = false;
  late bool _invalidSession = !widget.authService.hasPasswordRecoverySession;
  String? _error;

  Future<void> _updatePassword() async {
    if (_loading || _invalidSession) return;
    if (!widget.authService.hasPasswordRecoverySession) {
      setState(() => _invalidSession = true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.authService.updatePassword(_password.text);
      if (!mounted) return;
      _password.clear();
      _confirmation.clear();
      widget.onFinished(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _invalidSession = isInvalidPasswordRecoverySession(error);
        _error = passwordRecoveryErrorMessage(error);
      });
    }
  }

  Future<void> _cancel() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await widget.authService.endPasswordRecovery();
      if (mounted) widget.onFinished(false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = passwordRecoveryErrorMessage(error);
        });
      }
    }
  }

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required bool hidden,
    required VoidCallback toggleVisibility,
    required FormFieldValidator<String> validator,
    required TextInputAction action,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      enabled: !_loading,
      obscureText: hidden,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: action,
      onFieldSubmitted: action == TextInputAction.done
          ? (_) => _updatePassword()
          : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          tooltip: '${hidden ? 'Mostrar' : 'Ocultar'} ${label.toLowerCase()}',
          onPressed: _loading ? null : toggleVisibility,
          icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Nueva contraseña')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.lock_reset,
                        size: 64,
                        color: Colors.deepPurpleAccent,
                      ),
                      const SizedBox(height: 24),
                      if (!_invalidSession) ...[
                        _passwordField(
                          controller: _password,
                          label: 'Nueva contraseña',
                          hidden: _hidePassword,
                          toggleVisibility: () =>
                              setState(() => _hidePassword = !_hidePassword),
                          validator: validateRegistrationPassword,
                          action: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),
                        _passwordField(
                          controller: _confirmation,
                          label: 'Confirmar nueva contraseña',
                          hidden: _hideConfirmation,
                          toggleVisibility: () => setState(
                            () => _hideConfirmation = !_hideConfirmation,
                          ),
                          validator: (value) => validatePasswordConfirmation(
                            value,
                            _password.text,
                          ),
                          action: TextInputAction.done,
                        ),
                      ],
                      if (_invalidSession || _error != null) ...[
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _invalidSession
                                ? invalidRecoverySessionMessage
                                : _error!,
                            style: const TextStyle(color: Colors.amberAccent),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (!_invalidSession)
                        FilledButton(
                          onPressed: _loading ? null : _updatePassword,
                          child: _loading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    semanticsLabel: 'Procesando recuperación',
                                  ),
                                )
                              : const Text('Actualizar contraseña'),
                        ),
                      TextButton(
                        onPressed: _loading ? null : _cancel,
                        child: const Text('Volver al inicio de sesión'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
