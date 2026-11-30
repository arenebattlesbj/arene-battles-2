import 'package:flutter/material.dart';

import '../design/arene_colors.dart';
import '../design/tokens.dart';

class AreneTextField extends StatefulWidget {
  const AreneTextField({
    super.key,
    required this.label,
    required this.icon,
    this.controller,
    this.obscureText = false,
    this.keyboardType,
  });

  final String label;
  final IconData icon;
  final TextEditingController? controller;
  final bool obscureText;
  final TextInputType? keyboardType;

  @override
  State<AreneTextField> createState() => _AreneTextFieldState();
}

class _AreneTextFieldState extends State<AreneTextField> {
  late bool _obscureText = widget.obscureText;

  @override
  void didUpdateWidget(covariant AreneTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText) {
      _obscureText = widget.obscureText;
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _obscureText,
      keyboardType: widget.keyboardType,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: Icon(widget.icon, size: AreneTokens.iconSize),
        suffixIcon: widget.obscureText
            ? IconButton(
                tooltip: _obscureText
                    ? 'Afficher le mot de passe'
                    : 'Masquer le mot de passe',
                onPressed: () => setState(() => _obscureText = !_obscureText),
                icon: Icon(
                  _obscureText
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: AreneTokens.iconSize,
                ),
              )
            : null,
        prefixIconColor: AreneColors.muted,
      ),
    );
  }
}
