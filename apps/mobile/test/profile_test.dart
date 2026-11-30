import 'dart:io';

import 'package:arene_mobile/core/design/arene_images.dart';
import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/core/widgets/arene_card.dart';
import 'package:arene_mobile/core/widgets/badge_earned_overlay.dart';
import 'package:arene_mobile/core/widgets/glow_image.dart';
import 'package:arene_mobile/features/profile/data/fake_profile_repository.dart';
import 'package:arene_mobile/features/profile/domain/profile.dart';
import 'package:arene_mobile/features/profile/presentation/creator_profile_page.dart';
import 'package:arene_mobile/features/profile/presentation/profile_page.dart';
import 'package:arene_mobile/features/profile/presentation/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  testWidgets('les cinq écrans du profil à 390 × 844', (tester) async {
    _setViewport(tester);
    final repository = FakeProfileRepository();
    await _pumpProfile(tester, repository);
    await _precacheProfileImages(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/profil-vitrine.png'),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/mon-profil.png'),
    );

    await tester.tap(find.text('Mes badges'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Retour au profil'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/profil-badges.png'),
    );

    await tester.tap(find.text('Voix décisive'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final overlayContext = tester.element(find.byType(BadgeEarnedOverlay));
    final imageSize = (220 * MediaQuery.devicePixelRatioOf(overlayContext))
        .round();
    await tester.runAsync(
      () => precacheImage(
        ResizeImage(
          AssetImage(AreneImages.badges.votantVoixDecisive),
          width: imageSize,
          height: imageSize,
        ),
        overlayContext,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(BadgeEarnedOverlay), findsOneWidget);
    _expectOverlayFontSize(tester, '+1 badge', 40);
    _expectOverlayFontSize(tester, 'Voix décisive', 26);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/badge-gagne.png'),
    );
    await tester.tap(find.byType(BadgeEarnedOverlay));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Retour au profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mes votes'));
    await tester.pumpAndSettle();
    _expectFontSize(tester, 'MayaStyle', 22);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/profil-votes.png'),
    );

    await _pumpCreator(tester);
    await tester.pumpAndSettle();
    await _precacheCreatorTrophies(tester);
    _expectFontSize(tester, 'MayaStyle', 22);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/profil-createur.png'),
    );
  });

  testWidgets('un badge verrouillé affiche sa condition', (tester) async {
    await _pumpProfile(tester, FakeProfileRepository());
    await tester.tap(find.text('Mes badges'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Invaincu'));
    await tester.pumpAndSettle();

    expect(find.text('Comment gagner « Invaincu »'), findsOneWidget);
    expect(find.text('Gagne cinq duels consécutifs.'), findsOneWidget);
  });

  testWidgets('le sélecteur ne propose que les titres gagnés', (tester) async {
    await _pumpProfile(tester, FakeProfileRepository());
    await tester.tap(find.text('Oracle des batailles'));
    await tester.pumpAndSettle();

    final titlePicker = find.byType(BottomSheet);
    expect(
      find.descendant(
        of: titlePicker,
        matching: find.text('Oracle des batailles'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: titlePicker, matching: find.text('Voix du peuple')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: titlePicker,
        matching: find.text('Champion de saison'),
      ),
      findsNothing,
    );
  });

  test('le dépôt refuse un titre non gagné', () async {
    final repository = FakeProfileRepository();
    await expectLater(
      repository.chooseTitle(
        const EarnedTitle(name: 'Champion de saison', isSeasonChampion: true),
      ),
      throwsArgumentError,
    );
  });

  testWidgets('un vote en attente ne montre aucun pourcentage', (tester) async {
    await _pumpProfile(tester, FakeProfileRepository());
    await tester.tap(find.text('Mes votes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('En attente · verdict à 21 h'),
      120,
      scrollable: find.byType(Scrollable).last,
    );

    final pendingVote = find.ancestor(
      of: find.text('En attente · verdict à 21 h'),
      matching: find.byType(AreneCard),
    );
    expect(pendingVote, findsOneWidget);
    final visibleText = tester
        .widgetList<Text>(
          find.descendant(of: pendingVote, matching: find.byType(Text)),
        )
        .map((text) => text.data ?? '')
        .join(' ');
    expect(visibleText, isNot(contains('%')));
  });

  testWidgets('GlowImage ne s’anime pas si disableAnimations est actif', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: GlowImage(
              image: AreneImages.badges.votantSerie,
              size: 96,
              animations: {
                GlowImageAnimation.respire,
                GlowImageAnimation.reflet,
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.binding.transientCallbackCount, 0);
    await tester.pump(const Duration(seconds: 4));
    expect(tester.binding.transientCallbackCount, 0);
  });
}

void _expectFontSize(WidgetTester tester, String text, double size) {
  final finder = find.text(text);
  expect(finder, findsOneWidget);
  expect(tester.widget<Text>(finder).style?.fontSize, size);
}

void _expectOverlayFontSize(WidgetTester tester, String text, double size) {
  final finder = find.descendant(
    of: find.byType(BadgeEarnedOverlay),
    matching: find.text(text),
  );
  expect(finder, findsOneWidget);
  expect(tester.widget<Text>(finder).style?.fontSize, size);
}

Future<void> _pumpProfile(
  WidgetTester tester,
  FakeProfileRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [profileRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: areneTheme(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const ProfilePage(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpCreator(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: areneTheme(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const CreatorProfilePage(creatorId: 'maya'),
          ),
        ),
      ),
    ),
  );
}

void _setViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> _precacheProfileImages(WidgetTester tester) async {
  final images = {
    AreneImages.coupes.vainqueurBataille: 132,
    AreneImages.coupes.coupeSupporters: 132,
    AreneImages.coupes.championSaison: 132,
    AreneImages.badges.createurPremiereVictoire: 70,
    AreneImages.badges.createurRemontee: 70,
    AreneImages.badges.createurInvaincu: 70,
    AreneImages.badges.votantVoixDecisive: 70,
    AreneImages.badges.votantSerie: 70,
    AreneImages.badges.votantOracle: 70,
    AreneImages.badges.tribuPlusGrandCri: 70,
    AreneImages.badges.tribuChampionne: 70,
    AreneImages.badges.tribuFidele: 70,
  };
  for (final entry in images.entries) {
    await tester.runAsync(
      () => precacheImage(
        ResizeImage(
          AssetImage(entry.key),
          width: entry.value,
          height: entry.value,
        ),
        tester.element(find.byType(ProfilePage)),
      ),
    );
  }
  await tester.pump();
}

Future<void> _precacheCreatorTrophies(WidgetTester tester) async {
  final context = tester.element(find.byType(CreatorProfilePage));
  for (final image in [
    AreneImages.coupes.vainqueurBataille,
    AreneImages.coupes.coupeSupporters,
  ]) {
    await tester.runAsync(
      () => precacheImage(
        ResizeImage(AssetImage(image), width: 68, height: 68),
        context,
      ),
    );
  }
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
