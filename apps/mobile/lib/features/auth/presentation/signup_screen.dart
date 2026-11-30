import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_text_field.dart';
import '../../../core/widgets/neon_button.dart';
import 'auth_widgets.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  String? _nameError;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _signup() {
    setState(() {
      _nameError = _nameController.text.trim().isEmpty
          ? 'Saisis ton pseudo.'
          : null;
      _emailError = _isValidEmail(_emailController.text.trim())
          ? null
          : 'Saisis une adresse e-mail valide.';
      _passwordError = _passwordController.text.length >= 8
          ? null
          : 'Le mot de passe doit contenir au moins 8 caractères.';
    });

    if (_nameError == null && _emailError == null && _passwordError == null) {
      context.go('/accueil');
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
              const AuthLogoHeader(title: 'Créer un compte'),
              const SizedBox(height: AreneTokens.space16),
              AreneTextField(
                label: 'Pseudo',
                icon: Icons.person_outline,
                controller: _nameController,
              ),
              _FieldError(message: _nameError),
              const SizedBox(height: AreneTokens.space8),
              AreneTextField(
                label: 'E-mail',
                icon: Icons.mail_outline,
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
              ),
              _FieldError(message: _emailError),
              const SizedBox(height: AreneTokens.space8),
              AreneTextField(
                label: 'Mot de passe',
                icon: Icons.lock_outline,
                controller: _passwordController,
                obscureText: true,
              ),
              _FieldError(message: _passwordError),
              const SizedBox(height: AreneTokens.space8),
              AreneTextField(
                label: 'Téléphone (facultatif)',
                icon: Icons.phone_outlined,
                controller: _phoneController,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: AreneTokens.space16),
              NeonButton(label: 'Créer mon compte', onPressed: _signup),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AreneTokens.space8),
                child: AuthDivider(),
              ),
              BrandSignInButton(
                brand: SignInBrand.google,
                onPressed: () => context.go('/accueil'),
              ),
              const SizedBox(height: AreneTokens.space8),
              BrandSignInButton(
                brand: SignInBrand.facebook,
                onPressed: () => context.go('/accueil'),
              ),
              const SizedBox(height: AreneTokens.space12),
              const AuthFooterLink(
                prefix: 'Déjà un compte ? ',
                label: 'Se connecter',
                location: '/connexion',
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
