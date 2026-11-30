import 'package:flutter/material.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../domain/duel.dart';

class DuelMedia extends StatelessWidget {
  const DuelMedia({
    super.key,
    required this.initial,
    required this.camp,
    this.height = 112,
    this.expand = false,
  });

  final String initial;
  final DuelCamp camp;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final campColor = camp == DuelCamp.a
        ? AreneColors.campA
        : AreneColors.campB;
    return Container(
      height: expand ? null : height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            campColor.withValues(alpha: .64),
            AreneColors.abyss,
            campColor.withValues(alpha: .24),
          ],
        ),
      ),
      child: Text(
        initial,
        style: Theme.of(context).textTheme.displayLarge?.copyWith(
          color: AreneColors.ivory,
          shadows: [
            Shadow(
              color: campColor.withValues(alpha: .9),
              blurRadius: AreneTokens.space12,
            ),
          ],
        ),
      ),
    );
  }
}
