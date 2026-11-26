import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retroquiz/main.dart';
import 'package:retroquiz/screens/forgot_password_screen.dart';
import 'package:retroquiz/screens/login_screen.dart';
import 'package:retroquiz/screens/reset_password_screen.dart';
import 'package:retroquiz/screens/world_map_screen.dart';
import 'package:retroquiz/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_screen_test.dart'
    show FakeAuthService, fillLogin, openLogin, tapText;

class FakeRecoveryAuth extends FakeAuthService {
  int requests = 0;
  int updates = 0;
  int cancellations = 0;
  String? requestedEmail;
  String? newPassword;
  Object? requestError;
  Object? updateError;
  Object? linkError;
  Completer<void>? pendingRequest;
  bool validSession = false;

  @override
  bool get passwordRecoveryAvailable => true;
  @override
  bool get hasPasswordRecoverySession => validSession;

  @override
  Future<void> requestPasswordRecovery(String email) async {
    requests++;
    requestedEmail = email;
    if (requestError case final error?) throw error;
    await pendingRequest?.future;
  }

  @override
  Future<bool> openPasswordRecoveryLink(Uri link) async {
    if (!link.toString().startsWith(passwordRecoveryRedirect)) return false;
    if (linkError case final error?) throw error;
    switch (link.queryParameters['code']) {
      case 'valid':
        validSession = true;
        return true;
      case 'invalid-session':
        validSession = false;
        return true;
      default:
        throw const InvalidPasswordRecovery();
    }
  }

  @override
  Future<void> updatePassword(String password) async {
    updates++;
    if (updateError case final error?) throw error;
    newPassword = password;
    validSession = false;
  }

  @override
  Future<void> endPasswordRecovery() async {
    cancellations++;
    validSession = false;
  }
}

Future<void> openRequest(WidgetTester tester, FakeRecoveryAuth auth) async {
  await openLogin(tester, auth);
  await tapText(tester, '¿Olvidaste tu contraseña?');
}

Future<StreamController<Uri>> mountApp(
  WidgetTester tester,
  FakeRecoveryAuth auth,
) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final links = StreamController<Uri>();
  await tester.pumpWidget(
    RetroQuizApp(authService: auth, passwordRecoveryLinks: links.stream),
  );
  addTearDown(links.close);
  return links;
}

Future<void> openLink(
  WidgetTester tester,
  StreamController<Uri> links,
  String code,
) async {
  links.add(Uri.parse('$passwordRecoveryRedirect?code=$code'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

void main() {
  testWidgets('Recuperación reutiliza el correo y vuelve al login', (
    tester,
  ) async {
    final auth = FakeRecoveryAuth();
    await openLogin(tester, auth);
    await tester.enterText(
      find.byType(TextFormField).first,
      ' jugador@example.com ',
    );
    await tapText(tester, '¿Olvidaste tu contraseña?');
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    expect(find.text('jugador@example.com'), findsOneWidget);
    await tapText(tester, 'Volver al inicio de sesión');
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(' jugador@example.com '), findsOneWidget);
  });

  testWidgets('Valida correo y evita duplicados durante y después del envío', (
    tester,
  ) async {
    final pending = Completer<void>();
    final auth = FakeRecoveryAuth()..pendingRequest = pending;
    await openRequest(tester, auth);
    await tapText(tester, 'Solicitar enlace');
    expect(find.text('Ingresa tu correo electrónico.'), findsOneWidget);
    final field = find.byType(TextFormField);
    await tester.enterText(field, 'correo-invalido');
    await tapText(tester, 'Solicitar enlace');
    expect(find.text('Ingresa un correo electrónico válido.'), findsOneWidget);
    expect(auth.requests, 0);

    await tester.enterText(field, ' jugador@example.com ');
    final send = tester
        .widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Solicitar enlace'),
        )
        .onPressed!;
    send();
    send();
    await tester.pump();
    expect(find.bySemanticsLabel('Solicitando enlace'), findsOneWidget);
    expect(auth.requests, 1);
    expect(auth.requestedEmail, 'jugador@example.com');
    pending.complete();
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Si existe una cuenta'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });

  testWidgets('Muestra red, límite y servicio, con reintento', (tester) async {
    final auth = FakeRecoveryAuth()
      ..requestError = AuthRetryableFetchException(message: 'detalle privado');
    await openRequest(tester, auth);
    await tester.enterText(find.byType(TextFormField), 'jugador@example.com');
    await tapText(tester, 'Solicitar enlace');
    expect(find.textContaining('Revisa tu conexión'), findsOneWidget);
    auth.requestError = const AuthException(
      'detalle privado',
      statusCode: '429',
    );
    await tapText(tester, 'Solicitar enlace');
    expect(find.textContaining('Demasiados intentos'), findsOneWidget);
    auth.requestError = AuthRetryableFetchException(
      message: 'fallo',
      statusCode: '500',
    );
    await tapText(tester, 'Solicitar enlace');
    expect(find.textContaining('Supabase no pudo completar'), findsOneWidget);
    auth.requestError = const AuthException(
      'detalle privado',
      code: 'user_not_found',
    );
    await tapText(tester, 'Solicitar enlace');
    expect(find.textContaining('Si existe una cuenta'), findsOneWidget);
    expect(find.text('detalle privado'), findsNothing);
    expect(auth.requests, 4);
  });

  testWidgets('Enlace al arrancar valida las contraseñas y vuelve al login', (
    tester,
  ) async {
    final auth = FakeRecoveryAuth();
    final links = await mountApp(tester, auth);
    await openLink(tester, links, 'valid');
    expect(find.byType(ResetPasswordScreen), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'debil');
    await tester.enterText(fields.at(1), 'diferente');
    await tapText(tester, 'Actualizar contraseña');
    expect(find.textContaining('Usa al menos 8 caracteres'), findsOneWidget);
    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    expect(auth.updates, 0);
    await tester.tap(find.byTooltip('Mostrar nueva contraseña'));
    await tester.tap(find.byTooltip('Mostrar confirmar nueva contraseña'));
    await tester.pump();
    expect(
      tester
          .widgetList<EditableText>(find.byType(EditableText))
          .every((field) => !field.obscureText),
      isTrue,
    );

    await tester.enterText(fields.at(0), 'Renovada4!');
    await tester.enterText(fields.at(1), 'Renovada4!');
    await tapText(tester, 'Actualizar contraseña');
    expect(auth.updates, 1);
    expect(auth.newPassword, 'Renovada4!');
    expect(auth.validSession, isFalse);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.textContaining('Contraseña actualizada'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'jugador@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Renovada4!');
    await tapText(tester, 'Iniciar sesión');
    expect(auth.lastPassword, 'Renovada4!');
    expect(find.byType(WorldMapScreen), findsOneWidget);
  });

  testWidgets('Enlace con la app abierta y sesión inválida bloquea el cambio', (
    tester,
  ) async {
    final auth = FakeRecoveryAuth();
    final links = await mountApp(tester, auth);
    await tapText(tester, 'Comenzar aventura');
    await fillLogin(tester);
    await tapText(tester, '¿Olvidaste tu contraseña?');
    await openLink(tester, links, 'invalid-session');
    expect(find.text(invalidRecoverySessionMessage), findsOneWidget);
    expect(find.text('Actualizar contraseña'), findsNothing);
    await tapText(tester, 'Volver al inicio de sesión');
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(ForgotPasswordScreen), findsNothing);
    expect(auth.cancellations, 1);
    expect(auth.updates, 0);
  });

  testWidgets('Enlace vencido o usado muestra aviso sin abrir el formulario', (
    tester,
  ) async {
    final links = await mountApp(tester, FakeRecoveryAuth());
    await openLink(tester, links, 'used');
    expect(find.text(invalidRecoveryLinkMessage), findsOneWidget);
    expect(find.byType(ResetPasswordScreen), findsNothing);
  });

  testWidgets('Un canje sin conexión puede reintentarse con el mismo enlace', (
    tester,
  ) async {
    final auth = FakeRecoveryAuth()
      ..linkError = AuthRetryableFetchException(message: 'offline');
    final links = await mountApp(tester, auth);
    await openLink(tester, links, 'valid');
    expect(find.textContaining('Revisa tu conexión'), findsOneWidget);
    expect(find.byType(ResetPasswordScreen), findsNothing);
    auth.linkError = null;
    await tapText(tester, 'Reintentar');
    expect(find.byType(ResetPasswordScreen), findsOneWidget);
  });

  testWidgets(
    'Reintento tras error de conexión y expiración durante el cambio',
    (tester) async {
      final auth = FakeRecoveryAuth()
        ..updateError = AuthRetryableFetchException(message: 'offline');
      final links = await mountApp(tester, auth);
      await openLink(tester, links, 'valid');
      await tester.enterText(find.byType(TextFormField).at(0), 'Renovada4!');
      await tester.enterText(find.byType(TextFormField).at(1), 'Renovada4!');
      await tapText(tester, 'Actualizar contraseña');
      expect(find.textContaining('Revisa tu conexión'), findsOneWidget);

      auth.updateError = const AuthException(
        'sesión vencida',
        code: 'session_expired',
      );
      await tapText(tester, 'Actualizar contraseña');
      expect(find.text(invalidRecoverySessionMessage), findsOneWidget);
      expect(find.text('Actualizar contraseña'), findsNothing);
      expect(auth.updates, 2);
      expect(auth.newPassword, isNull);
    },
  );
}
