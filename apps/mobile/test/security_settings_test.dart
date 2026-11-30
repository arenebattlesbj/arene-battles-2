import 'dart:io';

import 'package:arene_mobile/app/app.dart';
import 'package:arene_mobile/app/router.dart';
import 'package:arene_mobile/features/profile/presentation/creator_profile_page.dart';
import 'package:arene_mobile/features/settings/presentation/security_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  testWidgets('la ligne des paramètres ouvre la sécurité du compte', (
    tester,
  ) async {
    final router = createAreneRouter(initialLocation: '/parametres');
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Compte et sécurité'));
    await tester.pumpAndSettle();

    expect(find.byType(AccountSecurityPage), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Appareils connectés'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Appareils connectés'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Code envoyé par e-mail'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Vérification en deux étapes'), findsOneWidget);
  });

  testWidgets(
    'un compte social garde son dernier accès et peut créer un mot de passe',
    (tester) async {
      await _setViewport(tester);
      final router = createAreneRouter(initialLocation: '/parametres');
      addTearDown(router.dispose);
      await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
      router.push('/securite', extra: false);
      await tester.pumpAndSettle();

      expect(find.text('Connexion sociale'), findsOneWidget);
      await tester.tap(find.text('Délier'));
      await tester.pumpAndSettle();
      expect(find.text('Compte lié'), findsOneWidget);
      expect(
        find.text('Garde au moins un moyen de te connecter.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'nouveau123');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      expect(find.text('Protégé'), findsOneWidget);
    },
  );

  testWidgets('la sécurité du compte a son golden 390 × 844', (tester) async {
    await _setViewport(tester);
    final router = createAreneRouter(initialLocation: '/securite');
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/securite.png'),
    );
  });

  testWidgets(
    'changer l’e-mail et délier un compte redemandent une confirmation',
    (tester) async {
      await _setViewport(tester);
      final router = createAreneRouter(initialLocation: '/securite');
      addTearDown(router.dispose);
      await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Changer').first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'nouveau@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '123456');
      await tester.enterText(find.byType(TextFormField).at(2), 'ancien123');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      expect(find.text('nouveau@example.com'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Délier'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Délier'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'ancien123');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      final googleRow = find.ancestor(
        of: find.text('Google'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: googleRow, matching: find.text('Non lié')),
        findsOneWidget,
      );
    },
  );

  testWidgets('active la double vérification et traite une alerte', (
    tester,
  ) async {
    final router = createAreneRouter(initialLocation: '/securite');
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Vérification en deux étapes'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Code envoyé par e-mail'));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);

    await tester.scrollUntilVisible(
      find.text('Ce n’est pas moi'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Ce n’est pas moi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(
      find.text('Appareil déconnecté. Change ton mot de passe sans attendre.'),
      findsOneWidget,
    );
  });

  testWidgets('la demande de vérification a son golden et son formulaire', (
    tester,
  ) async {
    await _setViewport(tester);
    final router = createAreneRouter(initialLocation: '/verification-createur');
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Nous ne demandons et ne conservons aucune pièce d’identité dans l’application.',
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/verification-createur.png'),
    );
  });

  testWidgets('un profil non vérifié ouvre la demande de vérification', (
    tester,
  ) async {
    final router = createAreneRouter(initialLocation: '/createur/nova');
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();

    expect(find.byType(CreatorProfilePage), findsOneWidget);
    await tester.tap(find.text('Demander la vérification'));
    await tester.pumpAndSettle();

    expect(find.byType(CreatorVerificationPage), findsOneWidget);
  });

  testWidgets('le motif de refus est présenté au créateur', (tester) async {
    final router = createAreneRouter(initialLocation: '/parametres');
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    router.push(
      '/verification-createur?reason=Liens%20publics%20insuffisants',
      extra: CreatorVerificationStatus.rejected,
    );
    await tester.pumpAndSettle();

    expect(find.text('Demande refusée'), findsOneWidget);
    expect(
      find.text('Demande refusée : Liens publics insuffisants'),
      findsOneWidget,
    );
  });

  testWidgets('le formulaire envoie une demande sans pièce d’identité', (
    tester,
  ) async {
    final router = createAreneRouter(initialLocation: '/verification-createur');
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'https://exemple.bj');
    await tester.enterText(find.byType(TextField).at(1), '12000');
    await tester.enterText(find.byType(TextField).at(2), 'Créatrice de danse.');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Envoyer ma demande'),
      160,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Envoyer ma demande'));
    await tester.pumpAndSettle();

    expect(find.text('Demande envoyée'), findsOneWidget);
    expect(
      find.textContaining('Notre équipe étudie ta demande'),
      findsOneWidget,
    );
  });
}

Future<void> _setViewport(WidgetTester tester) async {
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
