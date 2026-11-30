import 'dart:io';

import 'package:arene_mobile/app/app.dart';
import 'package:arene_mobile/app/router.dart';
import 'package:arene_mobile/core/design/arene_colors.dart';
import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/core/design/arene_images.dart';
import 'package:arene_mobile/core/format/nombres.dart';
import 'package:arene_mobile/features/seasons/data/fake_season_repository.dart';
import 'package:arene_mobile/features/seasons/domain/season.dart';
import 'package:arene_mobile/features/seasons/presentation/seasons_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  test('formate les nombres de façon compacte et complète en français', () {
    expect(formatCompact(3200), '3,2 k');
    expect(formatCompact(1200000), '1,2 M');
    expect(formatCompact(999999), '1 M');
    expect(formatCompact(320), '320');
    expect(formatNumber(12418), '12 418');
    expect(formatNumber(-1200000), '-1 200 000');
  });

  test('le tableau forme le tour suivant avec les vainqueurs', () {
    final nextRound = advanceSeasonRound([
      FakeSeasonRepository.quarterFinals[0],
      const SeasonMatch(
        creatorA: SeasonCreator(
          name: 'Nova',
          points: 11940,
          talent: SeasonTalent.music,
        ),
        creatorB: SeasonCreator(
          name: 'Kenza',
          points: 11520,
          talent: SeasonTalent.fashion,
        ),
        winner: SeasonCreator(
          name: 'Nova',
          points: 11940,
          talent: SeasonTalent.music,
        ),
      ),
    ]);

    expect(nextRound, hasLength(1));
    expect(nextRound.single.creatorA.name, 'Zenith');
    expect(nextRound.single.creatorB.name, 'Nova');
    expect(
      advanceSeasonRound([FakeSeasonRepository.quarterFinals[1]]),
      isEmpty,
    );
  });

  test('le classement des tribus privilégie la participation', () {
    final sorted = sortSeasonTribes([
      const SeasonTribe(
        creatorName: 'Nova',
        activeSupporters: 900,
        energy: 100,
      ),
      const SeasonTribe(
        creatorName: 'Zenith',
        activeSupporters: 1200,
        energy: 40,
      ),
      const SeasonTribe(creatorName: 'Afi', activeSupporters: 1200, energy: 80),
    ]);

    expect(sorted.map((tribe) => tribe.creatorName), ['Afi', 'Zenith', 'Nova']);
  });

  testWidgets('les trois écrans ont leurs goldens à 390 × 844', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await _pumpGolden(tester, const SeasonPage());
    await _precacheSeasonAssets(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/saison.png'),
    );

    await _pumpGolden(tester, const RankingPage());
    await _precacheRankingAssets(tester);
    expect(find.text('1 avr. – 30 juin 2025'), findsOneWidget);
    expect(find.text('Cuisine'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/classement.png'),
    );

    await _pumpGolden(tester, const SeasonCreditsPage(seasonId: '1'));
    await _precacheCreditsAssets(tester);
    for (var index = 0; index < 6; index++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('MayaStyle').last);
    await tester.pumpAndSettle();
    final voterName = tester.widget<Text>(find.text('MayaStyle').last);
    expect(voterName.style?.color, isNotNull);
    expect(voterName.style?.color, AreneColors.gold);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/generique.png'),
    );
  });

  testWidgets('les sous-onglets ouvrent saison, classement et générique', (
    tester,
  ) async {
    final router = createAreneRouter(initialLocation: '/duels');
    addTearDown(router.dispose);

    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saison'));
    await tester.pumpAndSettle();
    expect(find.byType(SeasonPage), findsOneWidget);
    expect(find.text('Saison 1 · Les Voix de Cotonou'), findsOneWidget);

    await tester.tap(find.byTooltip('Nova').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    expect(find.text('EN DIRECT'), findsOneWidget);

    router.go('/saison');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classement').first);
    await tester.pumpAndSettle();
    expect(find.byType(RankingPage), findsOneWidget);

    router.go('/generique/1');
    await tester.pumpAndSettle();
    expect(find.byType(SeasonCreditsPage), findsOneWidget);
  });
}

Future<void> _pumpGolden(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: areneTheme(),
      home: page,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _precacheSeasonAssets(WidgetTester tester) async {
  final context = tester.element(find.byType(SeasonPage));
  await tester.runAsync(
    () => precacheImage(AssetImage(AreneImages.coupes.championSaison), context),
  );
  await tester.pump();
}

Future<void> _precacheCreditsAssets(WidgetTester tester) async {
  final context = tester.element(find.byType(SeasonCreditsPage));
  await tester.runAsync(() async {
    await precacheImage(AssetImage(AreneImages.fonds.ceremonie), context);
    await precacheImage(AssetImage(AreneImages.coupes.championSaison), context);
  });
  await tester.pump();
}

Future<void> _precacheRankingAssets(WidgetTester tester) async {
  final context = tester.element(find.byType(RankingPage));
  await tester.runAsync(() async {
    await precacheImage(AssetImage(AreneImages.coupes.championSaison), context);
    await precacheImage(AssetImage(AreneImages.emblemes.champion), context);
  });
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
