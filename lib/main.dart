import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/login_screen.dart';
import 'screens/reset_password_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/auth_service.dart';
import 'services/avatar_service.dart';
import 'services/progress_service.dart';
import 'services/question_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  const url = 'https://gnpsqairefmqaudvkovv.supabase.co';
  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  AuthService authService = const UnavailableAuthService();
  ProgressService progressService = const UnavailableProgressService();
  QuestionService? questionService;
  AvatarService? avatarService;
  Stream<Uri>? passwordRecoveryLinks;
  if (key.isNotEmpty && key.startsWith('sb_publishable_')) {
    try {
      await Supabase.initialize(
        url: url,
        publishableKey: key,
        debug: false,
        authOptions: FlutterAuthClientOptions(detectSessionInUri: !isAndroid),
      );
      final client = Supabase.instance.client;
      final recoveryStorage = isAndroid ? PasswordRecoveryPkceStorage() : null;
      authService = SupabaseAuthService(
        client,
        recoveryStorage: recoveryStorage,
        recoveryAuth: isAndroid
            ? GoTrueClient(
                url: '$url/auth/v1',
                headers: {'apikey': key},
                flowType: AuthFlowType.pkce,
                autoRefreshToken: false,
                asyncStorage: recoveryStorage,
              )
            : null,
      );
      if (isAndroid) passwordRecoveryLinks = AppLinks().uriLinkStream;
      progressService = SupabaseProgressService(Supabase.instance.client);
      avatarService = SupabaseAvatarService(client);
      questionService = QuestionService(client);
    } catch (_) {
      authService = const UnavailableAuthService(
        'No se pudo inicializar Supabase. Revisa la configuración y reinicia la aplicación. '
        'La vista previa sigue disponible.',
      );
    }
  } else if (key.isNotEmpty) {
    authService = const UnavailableAuthService(
      'Configura SUPABASE_PUBLISHABLE_KEY con una Publishable key (sb_publishable_). '
      'No uses claves secretas ni contraseñas de base de datos.',
    );
  }
  runApp(
    RetroQuizApp(
      authService: authService,
      progressService: progressService,
      questionService: questionService,
      avatarService: avatarService,
      passwordRecoveryLinks: passwordRecoveryLinks,
    ),
  );
}

class RetroQuizApp extends StatefulWidget {
  const RetroQuizApp({
    super.key,
    this.authService = const UnavailableAuthService(),
    this.progressService = const UnavailableProgressService(),
    this.questionService,
    this.avatarService,
    this.passwordRecoveryLinks,
  });

  final AuthService authService;
  final ProgressService progressService;
  final QuestionService? questionService;
  final AvatarService? avatarService;
  final Stream<Uri>? passwordRecoveryLinks;

  @override
  State<RetroQuizApp> createState() => _RetroQuizAppState();
}

class _RetroQuizAppState extends State<RetroQuizApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<Uri>? _links;
  bool _showingRecovery = false;

  @override
  void initState() {
    super.initState();
    // En Android app_links también entrega el enlace que abrió el proceso.
    _links = widget.passwordRecoveryLinks?.listen(
      _openRecoveryLink,
      onError: (Object _) => _showMessage(invalidRecoveryLinkMessage),
    );
  }

  void _showMessage(String message, {SnackBarAction? action}) {
    final messenger = _messengerKey.currentState;
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _openRecoveryLink(Uri link) async {
    if (_showingRecovery) return;
    final auth = widget.authService;
    try {
      if (!await auth.openPasswordRecoveryLink(link) || !mounted) return;
    } catch (error) {
      if (!mounted) return;
      final invalidLink =
          error is InvalidPasswordRecovery ||
          error is FormatException ||
          error is AuthException &&
              error is! AuthRetryableFetchException &&
              error.statusCode != '429' &&
              !(error.statusCode?.startsWith('5') ?? false);
      _showMessage(
        invalidLink
            ? invalidRecoveryLinkMessage
            : passwordRecoveryErrorMessage(error),
        action: error is AuthRetryableFetchException
            ? SnackBarAction(
                label: 'Reintentar',
                onPressed: () => _openRecoveryLink(link),
              )
            : null,
      );
      return;
    }
    final navigator = _navigatorKey.currentState!;
    _messengerKey.currentState?.hideCurrentSnackBar();
    _showingRecovery = true;
    await navigator.pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(
        builder: (_) => ResetPasswordScreen(
          authService: auth,
          onFinished: (updated) {
            navigator.pushReplacement<void, void>(
              MaterialPageRoute<void>(
                builder: (_) => LoginScreen(
                  authService: auth,
                  progressService: widget.progressService,
                  questionService: widget.questionService,
                  avatarService: widget.avatarService,
                ),
              ),
            );
            if (updated) {
              _showMessage(
                'Contraseña actualizada. Inicia sesión con tu nueva contraseña.',
              );
            }
          },
        ),
      ),
      (route) => route.isFirst,
    );
    _showingRecovery = false;
  }

  @override
  void dispose() {
    unawaited(_links?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      title: 'RetroQuiz: Aventura Multiverso',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.deepPurple,
        scaffoldBackgroundColor: const Color(0xFF101329),
        useMaterial3: true,
      ),
      home: WelcomeScreen(
        authService: widget.authService,
        progressService: widget.progressService,
        questionService: widget.questionService,
        avatarService: widget.avatarService,
      ),
    );
  }
}
