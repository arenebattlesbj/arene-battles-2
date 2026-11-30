import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/design/arene_theme.dart';
import 'router.dart';

class AreneApp extends StatefulWidget {
  const AreneApp({super.key, this.router});

  final GoRouter? router;

  @override
  State<AreneApp> createState() => _AreneAppState();
}

class _AreneAppState extends State<AreneApp> {
  late final GoRouter _router = widget.router ?? createAreneRouter();
  late final bool _ownsRouter = widget.router == null;

  @override
  void dispose() {
    if (_ownsRouter) _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Arène',
      debugShowCheckedModeBanner: false,
      theme: areneTheme(),
      routerConfig: _router,
    );
  }
}
