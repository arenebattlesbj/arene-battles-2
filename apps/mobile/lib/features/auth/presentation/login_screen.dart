import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/network/arene_api_client.dart';
import '../../../core/widgets/arene_text_field.dart';
import '../../../core/widgets/neon_button.dart';
import 'auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identityController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _identityError;
  String? _passwordError;
  var _submitting = false;

  @override
  void dispose() {
    _identityController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_submitting) return;
    final identity = _identityController.text.trim();
    final password = _passwordController.text;
    final isEmail = _isValidEmail(identity);
    final isPhone = RegExp(r'^\+?[0-9][0-9\s()-]{6,}$').hasMatch(identity);

    setState(() {
      _identityError = isEmail || isPhone
          ? null
          : 'Saisis un e-mail ou un numéro valide.';
      _passwordError = password.length >= 8
          ? null
          : 'Le mot de passe doit contenir au moins 8 caractères.';
    });

    if (_identityError != null || _passwordError != null) return;

    if (!AreneApiConfig.isConfigured) {
      context.go('/accueil');
      return;
    }

    setState(() => _submitting = true);
    try {
      final client = ref.read(areneApiClientProvider);
      final session = ref.read(areneSessionProvider);
      final response = await client.dio.post<Map<String, dynamic>>(
        '/auth/connexion',
        data: {
          'identifier': identity,
          'password': password,
          'deviceKey': session.deviceId,
          'platform': 'android',
        },
      );
      final data = response.data ?? const {};
      final token = data['accessToken'] as String?;
      if (token != null && token.isNotEmpty) {
        ref.read(areneSessionProvider.notifier).setSession(
          accessToken: token,
          userId: identity,
        );
      }
      if (mounted) context.go('/accueil');
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _passwordError = AreneApiClient.extractErrorMessage(
            error,
            fallback: 'Identifiants ou mot de passe incorrects.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuthBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AreneTokens.space16,
            AreneTokens.space8,
            AreneTokens.space16,
            AreneTokens.space16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthBackButton(),
              const AuthLogoHeader(title: 'Se connecter', logoGlow: true),
              const SizedBox(height: AreneTokens.space24),
              AreneTextField(
                label: 'E-mail ou numéro de téléphone',
                icon: Icons.mail_outline,
                controller: _identityController,
                keyboardType: TextInputType.emailAddress,
              ),
              _FieldError(message: _identityError),
              const SizedBox(height: AreneTokens.space12),
              AreneTextField(
                label: 'Mot de passe',
                icon: Icons.lock_outline,
                controller: _passwordController,
                obscureText: true,
              ),
              _FieldError(message: _passwordError),
              const SizedBox(height: AreneTokens.space16),
              NeonButton(label: 'Se connecter', onPressed: _login),
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('La récupération sera bientôt disponible.'),
                    ),
                  ),
                  child: const Text('Mot de passe oublié ?'),
                ),
              ),
              const AuthDivider(),
              const SizedBox(height: AreneTokens.space12),
              BrandSignInButton(
                brand: SignInBrand.google,
                onPressed: () => context.go('/accueil'),
              ),
              const SizedBox(height: AreneTokens.space8),
              BrandSignInButton(
                brand: SignInBrand.facebook,
                onPressed: () => context.go('/accueil'),
              ),
              const SizedBox(height: AreneTokens.space16),
              const AuthFooterLink(
                prefix: 'Pas encore de compte ? ',
                label: "S'inscrire",
                location: '/inscription',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(
        top: AreneTokens.space4,
        left: AreneTokens.space12,
      ),
      child: Text(
        message!,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: AreneColors.error),
      ),
    );
  }
}

bool _isValidEmail(String value) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
