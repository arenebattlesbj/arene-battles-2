import 'package:flutter/material.dart';

import '../design/arene_colors.dart';
import '../design/tokens.dart';

class VsBadge extends StatelessWidget {
  const VsBadge({super.key, this.size = AreneTokens.vsBadgeSize});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AreneColors.abyss,
        border: Border.all(color: AreneColors.ivory, width: AreneTokens.space2),
        boxShadow: [
          BoxShadow(
            color: AreneColors.ivory.withValues(alpha: .3),
            blurRadius: AreneTokens.space12,
          ),
        ],
      ),
      child: Text(
        'VS',
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: AreneColors.ivory),
      ),
    );
  }
}
