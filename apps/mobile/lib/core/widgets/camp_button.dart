import 'package:flutter/material.dart';

import '../design/arene_colors.dart';
import '../design/tokens.dart';

enum AreneCamp { a, b }

class CampButton extends StatelessWidget {
  const CampButton({
    super.key,
    required this.creatorName,
    required this.camp,
    required this.onPressed,
  });

  final String creatorName;
  final AreneCamp camp;
  final VoidCallback? onPressed;

  Color get _campColor =>
      camp == AreneCamp.a ? AreneColors.campA : AreneColors.campB;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AreneTokens.buttonHeight,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _campColor,
          foregroundColor: AreneColors.ivory,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space16),
          textStyle: Theme.of(context).textTheme.labelLarge,
        ),
        child: Text('Voter pour $creatorName', textAlign: TextAlign.center),
      ),
    );
  }
}
