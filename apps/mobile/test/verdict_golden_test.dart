import 'dart:io';

import 'package:arene_mobile/app/app.dart';
import 'package:arene_mobile/app/router.dart';
import 'package:arene_mobile/core/design/arene_images.dart';
import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/core/widgets/arene_logo.dart';
import 'package:arene_mobile/features/verdict/data/fake_verdict_repository.dart';
import 'package:arene_mobile/features/verdict/presentation/ceremony_page.dart';
import 'package:arene_mobile/features/verdict/presentation/decisive_voice_page.dart';
import 'package:arene_mobile/features/verdict/presentation/verdict_hour_page.dart';
import 'package:arene_mobile/features/verdict/presentation/verdict_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('les cinq écrans du verdict à 390 × 844', (tester) async {
    await _loadFonts();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await _pumpRoute(tester, '/verdict');
    await tester.pumpAndSettle();
    await _precache(
      tester,
      AreneImages.coupes.heureDuVerdict,
      find.byType(VerdictHourPage),
    );
    expect(find.byType(VerdictHourPage), findsOneWidget);
    expect(find.byType(AreneLogo), findsOneWidget);
    _expectFontSize(tester, 'L’Heure du Verdict', 26);
    _expectFontSize(tester, 'Mes duels du jour', 22);
    _expectFontSize(tester, 'Danse', 13);
    expect(
      tester
          .widgetList<CircleAvatar>(find.byType(CircleAvatar))
          .every((avatar) => avatar.radius == 20),
      isTrue,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/verdict-heure.png'),
    );

    await _pumpCeremony(tester);
    await _precache(
      tester,
      AreneImages.fonds.ceremonie,
      find.byType(CeremonyPage),
    );
    _expectFontSize(tester, 'La cérémonie', 22);
    _expectFontSize(tester, 'Le verdict, présenté par', 18);
    _expectFontSize(tester, 'VOTRE MARQUE', 22);
    _expectFontSize(tester, 'Camp Bleu', 13);
    expect(
      tester
          .widgetList<CircleAvatar>(find.byType(CircleAvatar))
          .every((avatar) => avatar.radius == 18),
      isTrue,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ceremonie-nomines.png'),
    );

    await tester.pump(const Duration(seconds: 5));
    _expectFontSize(tester, 'Garde le doigt sur ton favori', 26);
    final gesture = await tester.startGesture(const Offset(290, 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('ceremony-finger-light')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ceremonie-ombre.png'),
    );
    await gesture.up();
    await tester.pump();

    await _pumpCeremony(tester);
    await _precache(
      tester,
      AreneImages.fonds.ceremonie,
      find.byType(CeremonyPage),
    );
    await tester.pump(const Duration(seconds: 13));
    _expectFontSize(tester, 'NOVA', 64);
    _expectFontSize(tester, 'Il a manqué 214 voix à Zenith', 20);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ceremonie-boum.png'),
    );

    await _pumpRoute(tester, '/voix-decisive/dance');
    await tester.pumpAndSettle();
    await _precache(
      tester,
      AreneImages.cadeaux.couronne,
      find.byType(DecisiveVoicePage),
    );
    await _precache(
      tester,
      AreneImages.badges.votantVoixDecisive,
      find.byType(DecisiveVoicePage),
    );
    expect(find.byType(DecisiveVoicePage), findsOneWidget);
    expect(find.byType(AreneLogo), findsOneWidget);
    _expectFontSize(tester, 'Nova gagne', 30);
    _expectFontSize(tester, 'avec 214 voix d’avance !', 22);
    _expectFontSize(tester, 'Ta voix a tenu.', 18);
    _expectFontSize(tester, 'Voix décisive', 17);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/voix-decisive.png'),
    );
  });
}

void _expectFontSize(WidgetTester tester, String text, double fontSize) {
  final finder = find.byWidgetPredicate(
    (widget) =>
        widget is Text &&
        (widget.data == text || widget.textSpan?.toPlainText() == text),
  );
  expect(finder, findsOneWidget);
  expect(tester.widget<Text>(finder).style?.fontSize, fontSize);
}

Future<void> _pumpRoute(WidgetTester tester, String location) async {
  final router = createAreneRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        verdictRepositoryProvider.overrideWithValue(FakeVerdictRepository()),
      ],
      child: AreneApp(router: router),
    ),
  );
}

Future<void> _pumpCeremony(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        verdictRepositoryProvider.overrideWithValue(FakeVerdictRepository()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: areneTheme(),
        home: CeremonyPage(duelId: 'dance', startDelay: Duration.zero),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

Future<void> _precache(WidgetTester tester, String image, Finder finder) async {
  await tester.runAsync(
    () => precacheImage(AssetImage(image), tester.element(finder)),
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
