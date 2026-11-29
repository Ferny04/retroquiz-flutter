import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

const passwordRecoveryRedirect =
    'com.retroquiz.aventuramultiverso://auth/recuperar';
const invalidRecoveryLinkMessage =
    'El enlace es inválido, venció o ya fue utilizado. Solicita uno nuevo.';
const invalidRecoverySessionMessage =
    'La sesión de recuperación ya no es válida. Solicita un enlace nuevo.';

class InvalidPasswordRecovery implements Exception {
  const InvalidPasswordRecovery();
}

/// El SDK conserva el verificador PKCE entre arranques. Usamos una clave
/// separada para que, por ejemplo, un registro no sustituya el verificador.
class PasswordRecoveryPkceStorage implements GotrueAsyncStorage {
  PasswordRecoveryPkceStorage([GotrueAsyncStorage? storage])
    : _storage = storage ?? SharedPreferencesGotrueAsyncStorage();

  final GotrueAsyncStorage _storage;
  Future<void> Function()? _restoreVerifier;

  Future<void> preserveOnFailure(Future<void> Function() request) async {
    try {
      await request();
    } catch (_) {
      // GoTrue guarda el nuevo verificador antes de llamar al servidor.
      // Un rechazo (por ejemplo 429) no debe invalidar el correo anterior.
      await _restoreVerifier?.call();
      rethrow;
    } finally {
      _restoreVerifier = null;
    }
  }

  @override
  Future<String?> getItem({required String key}) =>
      _storage.getItem(key: 'retroquiz-recovery-$key');

  @override
  Future<void> setItem({required String key, required String value}) async {
    final storageKey = 'retroquiz-recovery-$key';
    final previous = await _storage.getItem(key: storageKey);
    _restoreVerifier = previous == null
        ? () => _storage.removeItem(key: storageKey)
        : () => _storage.setItem(key: storageKey, value: previous);
    await _storage.setItem(key: storageKey, value: value);
  }

  @override
  Future<void> removeItem({required String key}) =>
      _storage.removeItem(key: 'retroquiz-recovery-$key');
}

const missingAuthConfiguration =
    'Falta configurar Supabase. Ejecuta Flutter con '
    '--dart-define=SUPABASE_PUBLISHABLE_KEY=TU_PUBLISHABLE_KEY. '
    'La vista previa sigue disponible.';

/// Permite comprobar los formularios sin acceder a una cuenta real.
abstract class AuthService {
  const AuthService();

  String? get configurationMessage => null;
  Future<bool> resumeSession() async => false;
  Future<void> signOut();
  Future<bool> signIn({required String email, required String password});
  Future<bool> signUp({required String email, required String password});

  bool get passwordRecoveryAvailable => false;
  bool get hasPasswordRecoverySession => false;
  Future<void> requestPasswordRecovery(String email) async =>
      throw const InvalidPasswordRecovery();
  Future<bool> openPasswordRecoveryLink(Uri link) async => false;
  Future<void> updatePassword(String password) async =>
      throw const InvalidPasswordRecovery();
  Future<void> endPasswordRecovery() async {}
}

class UnavailableAuthService extends AuthService {
  const UnavailableAuthService([this.message = missingAuthConfiguration]);

  final String message;

  @override
  String get configurationMessage => message;

  @override
  Future<void> signOut() async => throw StateError(message);

  @override
  Future<bool> signIn({
    required String email,
    required String password,
  }) async => throw StateError(message);

  @override
  Future<bool> signUp({
    required String email,
    required String password,
  }) async => throw StateError(message);
}

class SupabaseAuthService extends AuthService {
  SupabaseAuthService(this.client, {this._recoveryAuth, this._recoveryStorage});

  final SupabaseClient client;
  final GoTrueClient? _recoveryAuth;
  final PasswordRecoveryPkceStorage? _recoveryStorage;
  Session? _recoverySession;
  Future<void>? _pendingRecoveryRequest;
  bool _openingRecoveryLink = false;
  bool _updatingPassword = false;

  @override
  Future<bool> resumeSession() async {
    final auth = client.auth;
    final session = auth.currentSession;
    if (session == null) return false;
    if (!session.isExpired) return true;

    try {
      await auth.refreshSession().timeout(const Duration(seconds: 15));
    } catch (_) {
      // Una renovación automática también puede haber actualizado la sesión.
    }
    return auth.currentSession?.isExpired == false;
  }

  @override
  Future<void> signOut() async {
    final auth = client.auth;
    try {
      await auth.signOut(scope: SignOutScope.local);
    } on AuthException {
      // GoTrue ya eliminó la sesión local si solo falló la revocación remota.
      if (auth.currentSession != null) rethrow;
    }
  }

  @override
  bool get passwordRecoveryAvailable => _recoveryAuth != null;

  @override
  bool get hasPasswordRecoverySession {
    final session = _recoverySession;
    return session != null &&
        identical(session, _recoveryAuth?.currentSession) &&
        !session.isExpired;
  }

  @override
  Future<void> requestPasswordRecovery(String email) async {
    final auth = _recoveryAuth;
    if (auth == null) throw const InvalidPasswordRecovery();
    if (_openingRecoveryLink || hasPasswordRecoverySession) {
      throw const InvalidPasswordRecovery();
    }
    final pending = _pendingRecoveryRequest;
    if (pending != null) return pending;

    Future<void> send() =>
        auth.resetPasswordForEmail(email, redirectTo: passwordRecoveryRedirect);
    final request = _recoveryStorage?.preserveOnFailure(send) ?? send();
    _pendingRecoveryRequest = request;
    try {
      await request;
    } finally {
      _pendingRecoveryRequest = null;
    }
  }

  @override
  Future<bool> openPasswordRecoveryLink(Uri link) async {
    final auth = _recoveryAuth;
    final redirect = Uri.parse(passwordRecoveryRedirect);
    if (auth == null ||
        link.scheme != redirect.scheme ||
        link.authority != redirect.authority ||
        link.path != redirect.path ||
        _openingRecoveryLink ||
        _updatingPassword ||
        hasPasswordRecoverySession) {
      return false;
    }

    _openingRecoveryLink = true;
    try {
      final codes = link.queryParametersAll['code'];
      if (link.hasFragment ||
          link.queryParameters.containsKey('error') ||
          link.queryParameters.containsKey('error_code') ||
          link.queryParameters.containsKey('error_description') ||
          codes == null ||
          codes.length != 1 ||
          codes.single.isEmpty) {
        throw const InvalidPasswordRecovery();
      }
      // Espera el envío actual para que no compita por el verificador PKCE.
      final pending = _pendingRecoveryRequest;
      if (pending != null) {
        try {
          await pending;
        } catch (_) {
          // Si falló el envío, aún puede existir un verificador anterior.
        }
      }
      final response = await auth.exchangeCodeForSession(codes.single);
      // GoTrue devuelve el tipo del mismo evento que emite al canjear el código.
      if (response.redirectType == AuthChangeEvent.passwordRecovery.name &&
          !response.session.isExpired) {
        _recoverySession = response.session;
        return true;
      }
      await endPasswordRecovery();
      throw const InvalidPasswordRecovery();
    } finally {
      _openingRecoveryLink = false;
    }
  }

  @override
  Future<void> updatePassword(String password) async {
    final auth = _recoveryAuth;
    if (auth == null || !hasPasswordRecoverySession || _updatingPassword) {
      throw const InvalidPasswordRecovery();
    }
    _updatingPassword = true;
    try {
      await auth.updateUser(UserAttributes(password: password));
      await endPasswordRecovery();
    } finally {
      _updatingPassword = false;
    }
  }

  @override
  Future<void> endPasswordRecovery() async {
    _recoverySession = null;
    final auth = _recoveryAuth;
    if (auth == null || auth.currentSession == null) return;
    try {
      await auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // GoTrue borra la sesión local antes de solicitar la revocación remota.
      if (auth.currentSession != null) rethrow;
    }
  }

  @override
  Future<bool> signIn({required String email, required String password}) async {
    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    return response.session != null;
  }

  @override
  Future<bool> signUp({required String email, required String password}) async {
    final response = await client.auth.signUp(email: email, password: password);
    // Un usuario sin sesión debe confirmar su correo antes de entrar al mapa.
    return response.session != null;
  }
}

bool isInvalidPasswordRecoverySession(Object error) =>
    error is InvalidPasswordRecovery ||
    error is AuthSessionMissingException ||
    error is AuthException &&
        (error.statusCode == '401' ||
            const {
              'bad_jwt',
              'session_expired',
              'session_not_found',
            }.contains(error.code));

String passwordRecoveryErrorMessage(Object error) {
  if (error is AuthRetryableFetchException &&
      (error.statusCode?.startsWith('5') ?? false)) {
    return 'Supabase no pudo completar la recuperación. Inténtalo de nuevo.';
  }
  if (error is TimeoutException || error is AuthRetryableFetchException) {
    return 'No se pudo conectar con Supabase. Revisa tu conexión e inténtalo de nuevo.';
  }
  if (error is AuthException) {
    if (error.statusCode == '429' ||
        const {
          'over_email_send_rate_limit',
          'over_request_rate_limit',
          'over_sms_send_rate_limit',
        }.contains(error.code)) {
      return 'Demasiados intentos. Espera y vuelve a intentarlo.';
    }
    if (error.code == 'weak_password') {
      return 'La contraseña no cumple los requisitos de seguridad.';
    }
    if (error.code == 'same_password') {
      return 'Elige una contraseña diferente de la anterior.';
    }
  }
  return 'Supabase no pudo completar la recuperación. Inténtalo de nuevo.';
}

String authErrorMessage(Object error) {
  if (error is AuthException) {
    switch (error.code) {
      case 'invalid_credentials':
        return 'El correo o la contraseña son incorrectos.';
      case 'email_not_confirmed':
        return 'Confirma tu correo electrónico antes de iniciar sesión.';
      case 'user_already_exists':
      case 'email_exists':
        return 'Ya existe una cuenta con ese correo. Intenta iniciar sesión.';
      case 'weak_password':
        return 'La contraseña no cumple los requisitos de seguridad.';
      case 'email_address_invalid':
      case 'validation_failed':
        return 'Revisa el correo y los datos ingresados.';
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return 'Demasiados intentos. Espera unos minutos y vuelve a intentarlo.';
      case 'signup_disabled':
        return 'El registro de cuentas no está disponible en este momento.';
    }
    // Compatibilidad con respuestas que solo incluyen el estado HTTP.
    if (error.statusCode == '429') {
      return 'Demasiados intentos. Espera unos minutos y vuelve a intentarlo.';
    }
    if (error is! AuthRetryableFetchException) {
      return 'No se pudo completar la autenticación. Revisa los datos e inténtalo de nuevo.';
    }
  }
  // No mostrar excepciones crudas que puedan contener datos de la solicitud.
  return 'No se pudo conectar con Supabase. Revisa tu conexión e inténtalo de nuevo.';
}
