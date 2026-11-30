import 'dart:io';

import 'package:arene_mobile/app/app.dart';
import 'package:arene_mobile/app/router.dart';
import 'package:arene_mobile/core/design/arene_colors.dart';
import 'package:arene_mobile/core/design/arene_images.dart';
import 'package:arene_mobile/core/widgets/glow_image.dart';
import 'package:arene_mobile/features/shop/shop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  test('aucun type double dans le domaine boutique', () {
    final files = Directory('lib/features/shop/domain')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));

    for (final file in files) {
      expect(
        file.readAsStringSync(),
        isNot(contains(RegExp(r'\bdouble\b'))),
        reason: file.path,
      );
    }
  });

  test('une recharge au-delà du plafond quotidien est refusée', () async {
    final repository = FakeWalletRepository();

    await expectLater(
      repository.rechargeCredits(
        credits: 4501,
        priceFcfa: 4501,
        idempotencyKey: 'recharge-over-limit',
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('recharge dépasserait le plafond du jour'),
        ),
      ),
    );

    final wallet = await repository.load();
    expect(wallet.credits, 4250);
    expect(wallet.dailyRechargedFcfa, 500);
    expect(wallet.transactions, hasLength(1));
  });

  test('le plafond compte les recharges, jamais les cadeaux', () async {
    final repository = FakeWalletRepository();
    await repository.rechargeCredits(
      credits: 4500,
      priceFcfa: 4500,
      idempotencyKey: 'recharge-at-limit',
    );

    final gift = await repository.purchaseGift(
      gift: giftCatalog[7],
      idempotencyKey: 'gift-at-limit',
    );
    final wallet = await repository.load();

    expect(gift.kind, WalletOperationKind.gift);
    expect(wallet.dailyRechargedFcfa, 5000);
    expect(wallet.credits, 3750);
    expect(wallet.transactions, hasLength(3));
  });

  test(
    'un achat rejoué est idempotent et l’historique grandit sans mutation',
    () async {
      final repository = FakeWalletRepository();
      final before = await repository.load();
      final first = await repository.purchaseGift(
        gift: giftCatalog[1],
        idempotencyKey: 'tambour-1',
      );
      final replay = await repository.purchaseGift(
        gift: giftCatalog[1],
        idempotencyKey: 'tambour-1',
      );
      final after = await repository.load();

      expect(replay.receiptNumber, first.receiptNumber);
      expect(before.transactions, hasLength(1));
      expect(after.transactions, hasLength(2));
      expect(after.credits, 4200);
      expect(after.dailyRechargedFcfa, 500);
      expect(() => before.transactions.add(first), throwsUnsupportedError);
    },
  );

  testWidgets('portefeuille, boutique et confirmation à 390 × 844', (
    tester,
  ) async {
    _setViewport(tester);
    final repository = FakeWalletRepository();

    await _pumpApp(tester, '/portefeuille', repository);
    await _precacheShopImages(tester);
    expect(find.text('4 250 crédits'), findsOneWidget);
    expect(find.text('500 / 5 000 FCFA'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/portefeuille.png'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    final shopRouter = createAreneRouter(initialLocation: '/boutique');
    final tickerMode = ValueNotifier(true);
    addTearDown(shopRouter.dispose);
    addTearDown(tickerMode.dispose);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shop-golden'),
        child: ProviderScope(
          overrides: [walletRepositoryProvider.overrideWithValue(repository)],
          child: ValueListenableBuilder<bool>(
            valueListenable: tickerMode,
            child: AreneApp(router: shopRouter),
            builder: (context, enabled, child) =>
                TickerMode(enabled: enabled, child: child!),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await _precacheShopImages(tester);
    tickerMode.value = false;
    await tester.pump();
    expect(find.byType(ShopPage), findsOneWidget);
    expect(find.text('4 250 crédits'), findsOneWidget);
    expect(find.text('500 / 5 000 FCFA'), findsOneWidget);
    expect(find.text('Prix tout compris : 1 crédit = 1 FCFA'), findsOneWidget);
    expect(find.text('50 crédits'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Applaudissements')).maxLines, 1);
    expect(find.byType(GiftPurchaseConfirmation), findsNothing);
    final giftImages = tester.widgetList<GlowImage>(find.byType(GlowImage));
    expect(giftImages, hasLength(9));
    expect(giftImages.map((image) => image.size), everyElement(72));
    expect(giftImages.map((image) => image.glowColor), [
      AreneColors.action,
      AreneColors.action,
      AreneColors.action,
      AreneColors.campB,
      AreneColors.campB,
      AreneColors.campB,
      AreneColors.gold,
      AreneColors.gold,
      AreneColors.gold,
    ]);
    expect(
      giftImages.last.animations,
      containsAll([GlowImageAnimation.respire, GlowImageAnimation.reflet]),
    );
    await expectLater(
      find.byKey(const Key('shop-golden')),
      matchesGoldenFile('goldens/boutique.png'),
    );

    tickerMode.value = true;
    await tester.pump();
    await tester.tap(find.text('Tambour'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    tickerMode.value = false;
    await tester.pump();
    expect(find.byType(GiftPurchaseConfirmation), findsOneWidget);
    expect(
      find.text('Offrir un Tambour : 50 crédits. Il te restera 4 200 crédits.'),
      findsOneWidget,
    );
    expect(
      find.text('Prix tout compris : 1 crédit = 1 FCFA'),
      findsNWidgets(2),
    );
    expect(find.text('+5 % d’énergie pour ton camp'), findsOneWidget);
    await expectLater(
      find.byKey(const Key('shop-golden')),
      matchesGoldenFile('goldens/achat-confirmation.png'),
    );
    tickerMode.value = true;
    await tester.pump();
    await tester.tap(find.text('Annuler'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    tickerMode.value = false;
    await tester.pump();
    expect((await repository.load()).credits, 4250);

    tickerMode.value = true;
    await tester.pump();
    await tester.tap(find.text('Tambour'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Confirmer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    tickerMode.value = false;
    await tester.pump();
    final wallet = await repository.load();
    expect(wallet.credits, 4200);
    expect(wallet.transactions, hasLength(2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le bouton du profil ouvre le portefeuille', (tester) async {
    final repository = FakeWalletRepository();
    final router = createAreneRouter(initialLocation: '/profil');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [walletRepositoryProvider.overrideWithValue(repository)],
        child: AreneApp(router: router),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byTooltip('Portefeuille'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(WalletPage), findsOneWidget);
  });

  test('le catalogue contient les neuf cadeaux à prix entier en FCFA', () {
    expect(giftCatalog, hasLength(9));
    expect(giftCatalog.every((gift) => gift.priceFcfa >= 0), isTrue);
    expect(giftCatalog.first.isSponsorGift, isTrue);
    expect(giftCatalog.last.priceFcfa, 10000);
    expect(giftCatalog[2].shopLabel, 'Flamme');
    expect(giftCatalog[5].shopLabel, 'Écharpe');
    expect(
      giftCatalog
          .take(3)
          .every((gift) => gift.glowColor == GiftGlowColor.orange),
      isTrue,
    );
    expect(
      giftCatalog
          .skip(3)
          .take(3)
          .every((gift) => gift.glowColor == GiftGlowColor.blue),
      isTrue,
    );
    expect(
      giftCatalog.skip(6).every((gift) => gift.glowColor == GiftGlowColor.gold),
      isTrue,
    );
    expect(giftCatalog.last.lightsUpArena, isTrue);
  });

  test('le débit en crédits égale le prix affiché pour chaque cadeau', () {
    for (final gift in giftCatalog) {
      expect(gift.creditCost, gift.priceFcfa, reason: gift.name);
    }

    expect(FakeWalletRepository.rechargePackCredits, 1000);
    expect(
      FakeWalletRepository.rechargePackCredits,
      FakeWalletRepository.rechargePackPriceFcfa,
    );
  });

  test('une recharge respecte le taux fixe 1 crédit pour 1 FCFA', () async {
    final repository = FakeWalletRepository();
    await expectLater(
      repository.rechargeCredits(
        credits: 500,
        priceFcfa: 300,
        idempotencyKey: 'recharge-mismatched-rate',
      ),
      throwsA(
        isA<ArgumentError>().having(
          (error) => error.message,
          'message',
          '1 crédit vaut 1 FCFA.',
        ),
      ),
    );

    final wallet = await repository.load();
    expect(wallet.credits, 4250);
    expect(wallet.dailyRechargedFcfa, 500);
  });
}

Future<void> _pumpApp(
  WidgetTester tester,
  String location,
  WalletRepository repository,
) async {
  final router = createAreneRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [walletRepositoryProvider.overrideWithValue(repository)],
      child: AreneApp(router: router),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _precacheShopImages(WidgetTester tester) async {
  final screenFinder = find.byType(WalletPage).evaluate().isNotEmpty
      ? find.byType(WalletPage)
      : find.byType(ShopPage);
  final context = tester.element(screenFinder);
  await tester.runAsync(
    () => precacheImage(AssetImage(AreneImages.icones.pieceCredit), context),
  );
  final imageSize = (72 * MediaQuery.devicePixelRatioOf(context)).round();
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

void _setViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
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
