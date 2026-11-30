import 'dart:io';

import 'package:arene_mobile/app/app.dart';
import 'package:arene_mobile/app/router.dart';
import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/core/widgets/arene_card.dart';
import 'package:arene_mobile/features/duels/duels.dart';
import 'package:arene_mobile/features/live/data/fake_live_repository.dart';
import 'package:arene_mobile/features/live/domain/live_battle.dart';
import 'package:arene_mobile/features/live/presentation/live_page.dart';
import 'package:arene_mobile/features/live/presentation/live_providers.dart';
import 'package:arene_mobile/features/shop/shop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  test('un cadeau modifie l’énergie, jamais les points', () {
    const initial = LiveBattleState(scoreA: 7, scoreB: 4, energyA: 20);
    final confirmed = LiveGiftConfirmed(
      gift: FakeLiveRepository.gifts.last,
      camp: DuelCamp.a,
      confirmation: 1,
    ).applyTo(initial);
    final energy = const LiveEnergyTick(
      camp: DuelCamp.a,
      percentage: 60,
    ).applyTo(confirmed);

    expect(energy.scoreA, 7);
    expect(energy.scoreB, 4);
    expect(energy.energyA, 60);
  });

  test('le tambour est limité à dix coups par seconde', () async {
    final repository = FakeLiveRepository();
    addTearDown(repository.dispose);

    final attempts = await Future.wait([
      for (var index = 0; index < 11; index++)
        repository.sendDrum('1', DuelCamp.a),
    ]);

    expect(attempts.where((sent) => sent), hasLength(10));
    expect(attempts.last, isFalse);
  });

  test('le vote est fermé hors fenêtre et unique par manche', () async {
    final repository = FakeLiveRepository();
    addTearDown(repository.dispose);

    await expectLater(
      repository.castVote('1', DuelCamp.a),
      throwsA(isA<StateError>()),
    );
    repository.openVote('1');
    await repository.castVote('1', DuelCamp.a);
    await expectLater(
      repository.castVote('1', DuelCamp.b),
      throwsA(isA<StateError>()),
    );
    repository.closeVote('1');
    await expectLater(
      repository.castVote('1', DuelCamp.b),
      throwsA(isA<StateError>()),
    );
  });

  testWidgets('le lien de l’accueil ouvre le grand direct', (tester) async {
    final router = createAreneRouter(initialLocation: '/accueil');
    final repository = FakeLiveRepository();
    addTearDown(router.dispose);
    addTearDown(repository.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [liveRepositoryProvider.overrideWithValue(repository)],
        child: AreneApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rejoindre'));
    await tester.pumpAndSettle();

    expect(find.byType(LivePage), findsOneWidget);
    expect(find.text('Manche 2 sur 3 · 02:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    repository.dispose();
  });

  testWidgets('les trois écrans du direct à 390 × 844', (tester) async {
    _setViewport(tester);
    final passageRepository = FakeLiveRepository();
    addTearDown(passageRepository.dispose);
    await _pumpDirect(tester, passageRepository);
    await _precacheLiveGifts(tester);

    expect(find.text('Camp Zenith'), findsNWidgets(2));
    expect(find.text('Camp Nova'), findsNWidgets(2));
    expect(find.byType(Scaffold), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/direct-passage.png'),
    );

    await tester.tap(find.widgetWithText(OutlinedButton, 'Camp Zenith'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cadeaux'));
    await tester.pumpAndSettle();
    await _precacheLiveGifts(tester);
    expect(
      find.text('Les cadeaux font vibrer l’arène, jamais gagner.'),
      findsOneWidget,
    );
    expect(find.text('Gratuit'), findsOneWidget);
    expect(find.textContaining('FCFA'), findsNWidgets(8));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/direct-cadeaux.png'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    passageRepository.dispose();
    final votingRepository = FakeLiveRepository(
      openingEvent: const LiveVoteOpened(voterCount: 48_213, secondsLeft: 60),
    );
    addTearDown(votingRepository.dispose);
    await _pumpDirect(tester, votingRepository);
    await tester.pumpAndSettle();
    expect(find.text('Vote ouvert · 60 s'), findsOneWidget);
    expect(
      find.text(
        '48,2 k votants · Le résultat reste secret jusqu’au moment de vérité',
      ),
      findsOneWidget,
    );
    final votePanel = find.ancestor(
      of: find.text('Vote ouvert · 60 s'),
      matching: find.byType(AreneCard),
    );
    final votePanelText = tester
        .widgetList<Text>(
          find.descendant(of: votePanel, matching: find.byType(Text)),
        )
        .map((text) => text.data ?? '')
        .join(' ');
    expect(votePanelText, isNot(contains('%')));
    final voteButtons = find.byType(ElevatedButton);
    expect(voteButtons, findsNWidgets(2));
    expect(
      tester.getSize(voteButtons.at(0)).height,
      tester.getSize(voteButtons.at(1)).height,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/direct-vote.png'),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    votingRepository.dispose();
  });
}

Future<void> _pumpDirect(
  WidgetTester tester,
  FakeLiveRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [liveRepositoryProvider.overrideWithValue(repository)],
      child: TickerMode(
        enabled: false,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: areneTheme(),
          home: const LivePage(battleId: '1'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _setViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> _precacheLiveGifts(WidgetTester tester) async {
  final context = tester.element(find.byType(LivePage));
  final imageSize = (56 * MediaQuery.devicePixelRatioOf(context)).round();
  for (final gift in giftCatalog) {
    await tester.runAsync(
      () => precacheImage(
        ResizeImage(
          AssetImage(gift.image),
          width: imageSize,
          height: imageSize,
        ),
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
