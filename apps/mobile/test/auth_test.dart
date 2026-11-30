import 'dart:io';

import 'package:arene_mobile/app/app.dart';
import 'package:arene_mobile/app/router.dart';
import 'package:arene_mobile/core/design/arene_images.dart';
import 'package:arene_mobile/features/auth/presentation/login_screen.dart';
import 'package:arene_mobile/features/auth/presentation/signup_screen.dart';
import 'package:arene_mobile/features/home/presentation/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('les boutons de marque gardent logo et texte alignés', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    for (final location in ['/connexion', '/inscription']) {
      final router = createAreneRouter(initialLocation: location);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          child: AreneApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      final googleButton = tester.getRect(
        find.byKey(const ValueKey('brand-sign-in-google')),
      );
      final facebookButton = tester.getRect(
        find.byKey(const ValueKey('brand-sign-in-facebook')),
      );
      final googleLogo = tester.getRect(
        find.byKey(const ValueKey('brand-sign-in-logo-google')),
      );
      final facebookLogo = tester.getRect(
        find.byKey(const ValueKey('brand-sign-in-logo-facebook')),
      );
      final googleText = tester.getRect(
        find.byKey(const ValueKey('brand-sign-in-label-google')),
      );
      final facebookText = tester.getRect(
        find.byKey(const ValueKey('brand-sign-in-label-facebook')),
      );

      expect(googleButton.size, const Size(358, 52));
      expect(facebookButton.size, googleButton.size);
      expect(googleLogo.left, closeTo(googleButton.left + 20, 1));
      expect(facebookLogo.left, closeTo(googleLogo.left, 0));
      expect(googleLogo.size, const Size(24, 24));
      expect(facebookLogo.size, googleLogo.size);
      expect(googleText.center.dx, closeTo(googleButton.center.dx, 1));
      expect(facebookText.center.dx, closeTo(facebookButton.center.dx, 1));

      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
    }
  });

  testWidgets('les trois écrans d’authentification ont leurs goldens', (
    tester,
  ) async {
    await _loadFonts();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    for (final (location, golden) in [
      ('/lancement', 'goldens/lancement.png'),
      ('/connexion', 'goldens/connexion.png'),
      ('/inscription', 'goldens/inscription.png'),
    ]) {
      final router = createAreneRouter(initialLocation: location);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          child: AreneApp(key: ValueKey(location), router: router),
        ),
      );
      if (location == '/lancement') {
        await tester.runAsync(() async {
          await precacheImage(
            AssetImage(AreneImages.fonds.lancement),
            tester.element(find.byType(Scaffold)),
          );
        });
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile(golden));
    }
  });

  testWidgets('le lancement conduit aux formulaires', (tester) async {
    await _pumpApp(tester, '/lancement');

    await tester.tap(find.text('Commencer'));
    await tester.pumpAndSettle();
    expect(find.byType(SignupScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Se connecter').last);
    await tester.tap(find.text('Se connecter').last);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('la connexion valide e-mail ou téléphone et mot de passe', (
    tester,
  ) async {
    await _pumpApp(tester, '/connexion');

    await tester.tap(find.text('Se connecter').last);
    await tester.pumpAndSettle();
    expect(find.text('Saisis un e-mail ou un numéro valide.'), findsOneWidget);
    expect(
      find.text('Le mot de passe doit contenir au moins 8 caractères.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'E-mail ou numéro de téléphone'),
      '+229 97000000',
    );
    await tester.enterText(find.byType(TextField).last, 'motdepasse1');
    await tester.tap(find.text('Se connecter').last);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('l’inscription exige e-mail et mot de passe valides', (
    tester,
  ) async {
    await _pumpApp(tester, '/inscription');

    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();
    expect(find.text('Saisis ton pseudo.'), findsOneWidget);
    expect(find.text('Saisis une adresse e-mail valide.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Nova');
    await tester.enterText(find.byType(TextField).at(1), 'nova@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'motdepasse1');
    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });
}

Future<void> _pumpApp(WidgetTester tester, String location) async {
  final router = createAreneRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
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
