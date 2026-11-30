import 'dart:io';

import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/core/design/tokens.dart';
import 'package:arene_mobile/core/widgets/arene_bottom_bar.dart';
import 'package:arene_mobile/core/widgets/arene_card.dart';
import 'package:arene_mobile/core/widgets/arene_logo.dart';
import 'package:arene_mobile/core/widgets/arene_text_field.dart';
import 'package:arene_mobile/core/widgets/camp_button.dart';
import 'package:arene_mobile/core/widgets/creator_emblem.dart';
import 'package:arene_mobile/core/widgets/neon_button.dart';
import 'package:arene_mobile/core/widgets/vs_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadFonts() async {
  final loader = FontLoader('Poppins')
    ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-Medium.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-Bold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Poppins-ExtraBold.ttf'));
  await loader.load();

  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final iconFont = File(
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  final bytes = iconFont.readAsBytesSync();
  final iconData = ByteData.view(
    bytes.buffer,
    bytes.offsetInBytes,
    bytes.lengthInBytes,
  );
  await (FontLoader('MaterialIcons')..addFont(Future.value(iconData))).load();
}

void main() {
  testWidgets('planche des composants partagés à 390 × 844', (tester) async {
    await _loadFonts();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final passwordController = TextEditingController();
    addTearDown(passwordController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: areneTheme(),
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AreneTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AreneLogo()),
                  const SizedBox(height: AreneTokens.space12),
                  AreneCard(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const CreatorEmblem(rank: CreatorRank.creator),
                        const Text('Créateur'),
                        const VsBadge(),
                        const CreatorEmblem(rank: CreatorRank.champion),
                      ],
                    ),
                  ),
                  const SizedBox(height: AreneTokens.space12),
                  NeonButton(label: 'Commencer', onPressed: () {}),
                  const SizedBox(height: AreneTokens.space8),
                  OutlineNeonButton(
                    label: 'Choisis ton favori',
                    onPressed: () {},
                  ),
                  const SizedBox(height: AreneTokens.space8),
                  const CampButton(
                    creatorName: 'Nova',
                    camp: AreneCamp.b,
                    onPressed: _noop,
                  ),
                  const SizedBox(height: AreneTokens.space8),
                  AreneTextField(
                    label: 'Mot de passe',
                    icon: Icons.lock_outline,
                    controller: passwordController,
                    obscureText: true,
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: AreneBottomBar(
            currentIndex: 0,
            onDestinationSelected: _ignoreIndex,
            onPublish: _noop,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/composants.png'),
    );
  });
}

void _noop() {}

void _ignoreIndex(int _) {}
