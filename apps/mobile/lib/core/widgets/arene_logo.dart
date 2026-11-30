import 'package:flutter/material.dart';

import '../design/arene_colors.dart';
import '../design/arene_images.dart';
import '../design/tokens.dart';

class AreneLogo extends StatelessWidget {
  const AreneLogo({
    super.key,
    this.size = AreneTokens.logoSize,
    this.glow = false,
  });

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final crownHeight = size * .45;
    return Semantics(
      label: 'Arène',
      child: ExcludeSemantics(
        child: SizedBox(
          height: size + crownHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (glow)
                Positioned(
                  left: size * .4,
                  top: size * .04,
                  width: size * .8,
                  height: size * .8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          AreneColors.action.withValues(alpha: .32),
                          AreneColors.action.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              Image.asset(
                AreneImages.logo,
                height: size + crownHeight,
                fit: BoxFit.contain,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
