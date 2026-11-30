import 'package:flutter/material.dart';

import '../design/arene_colors.dart';
import '../design/tokens.dart';

class NeonButton extends StatelessWidget {
  const NeonButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
        boxShadow: [
          BoxShadow(
            color: AreneColors.action.withValues(alpha: .3),
            blurRadius: AreneTokens.buttonGlowBlur,
          ),
          BoxShadow(
            color: AreneColors.action.withValues(alpha: .14),
            blurRadius: AreneTokens.buttonGlowBlur * 1.5,
          ),
        ],
      ),
      child: SizedBox(
        height: AreneTokens.buttonHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
            gradient: const LinearGradient(
              colors: [
                AreneColors.actionLight,
                AreneColors.action,
                AreneColors.actionDeep,
              ],
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AreneTokens.space16,
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: AreneColors.ivory),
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

class OutlineNeonButton extends StatelessWidget {
  const OutlineNeonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.borderColor = AreneColors.line,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AreneTokens.buttonHeight,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AreneColors.ivory,
          side: BorderSide(color: borderColor),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space16),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ),
    );
  }
}
