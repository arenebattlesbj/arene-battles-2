import 'dart:io';

import 'package:arene_mobile/core/design/arene_images.dart';
import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/features/duels/data/feed_repository.dart';
import 'package:arene_mobile/features/duels/presentation/feed_controller.dart';
import 'package:arene_mobile/features/home/presentation/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('golden du mélange du fil avec sponsor et carrousel', (
    tester,
  ) async {
    await _loadFonts();
    await _pumpHome(tester);
    await tester.runAsync(() async {
      await precacheImage(
        AssetImage(AreneImages.coupes.heureDuVerdict),
        tester.element(find.byType(Scaffold).first),
      );
    });
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('feed-entry-sponsor-8')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Sponsorisé'), findsOneWidget);
    expect(find.text('Créateurs à découvrir'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/fil-melange.png'),
    );
  });

  testWidgets('golden de la pilule des nouveautés', (tester) async {
    await _loadFonts();
    await _pumpHome(tester);
    await tester.runAsync(() async {
      await precacheImage(
        AssetImage(AreneImages.coupes.heureDuVerdict),
        tester.element(find.byType(Scaffold).first),
      );
    });
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 45));

    expect(find.text('Nouveaux duels'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/fil-nouveaux.png'),
    );
  });
}

Future<void> _pumpHome(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        feedRepositoryProvider.overrideWithValue(
          FakeFeedRepository(delay: Duration.zero),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: areneTheme(),
        home: const HomePage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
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
