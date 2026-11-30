import 'package:flutter/material.dart';

import '../design/arene_colors.dart';

class EmptyFeaturePage extends StatelessWidget {
  const EmptyFeaturePage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          title,
          key: const ValueKey('feature-page-title'),
          style: Theme.of(context).textTheme.displayMedium
              ?.copyWith(color: AreneColors.ivory),
        ),
      ),
    );
  }
}
