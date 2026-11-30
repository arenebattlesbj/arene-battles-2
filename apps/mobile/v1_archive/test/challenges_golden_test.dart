import 'dart:io';

import 'package:arene_mobile/core/design/arene_images.dart';
import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/features/challenges/data/fake_challenge_repository.dart';
import 'package:arene_mobile/features/challenges/presentation/challenge_providers.dart';
import 'package:arene_mobile/features/challenges/presentation/challenges_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('les deux vues de l’onglet Défis à 390 × 844', (tester) async {
    await _loadFonts();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final now = DateTime(2026, 10, 29, 21);
    final repository = FakeChallengeRepository(
      clock: () => now,
      flashEndsAt: now.add(const Duration(minutes: 7)),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [challengeRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: areneTheme(),
          home: ChallengesPage(clock: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _precache(tester, AreneImages.icones.serie);
    await _precache(tester, AreneImages.icones.gelDeSerie);
    expect(find.text('Défi flash · 7 min'), findsOneWidget);
    expect(find.text('Quêtes du jour'), findsOneWidget);
    _expectFontSize(tester, 'Ta meilleure danse sur Gbê', 22);
    _expectFontSize(tester, 'Quêtes du jour', 18);
    _expectFontSize(tester, 'Relever le défi', 17);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/defis.png'),
    );

    final sundayMeetup = find.text('Rendez-vous du dimanche · 18 h');
    await tester.scrollUntilVisible(
      sundayMeetup,
      200,
      scrollable: find.byType(Scrollable),
    );
    await Scrollable.ensureVisible(tester.element(sundayMeetup), alignment: .1);
    await tester.pumpAndSettle();
    expect(find.text('Rendez-vous du dimanche · 18 h'), findsOneWidget);
    expect(find.text('Choisis ton camp'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/defis-suite.png'),
    );
  });
}

void _expectFontSize(WidgetTester tester, String text, double size) {
  final finder = find.text(text);
  expect(finder, findsOneWidget);
  expect(tester.widget<Text>(finder).style?.fontSize, size);
}

Future<void> _precache(WidgetTester tester, String image) async {
  await tester.runAsync(
    () => precacheImage(
      AssetImage(image),
      tester.element(find.byType(ChallengesPage)),
    ),
  );
  await tester.pump();
}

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
