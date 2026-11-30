import 'package:flutter/material.dart';

import '../design/arene_colors.dart';
import '../design/tokens.dart';

class AreneCard extends StatelessWidget {
  const AreneCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AreneTokens.space16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AreneColors.surface,
        border: Border.all(color: AreneColors.line),
        borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
      ),
      child: child,
    );
  }
}
