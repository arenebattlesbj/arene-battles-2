import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/arene_bottom_bar.dart';

class AreneShell extends StatelessWidget {
  const AreneShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AreneBottomBar(
        currentIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(index),
      ),
    );
  }
}
