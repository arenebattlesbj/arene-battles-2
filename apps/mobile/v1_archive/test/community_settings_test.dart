import 'dart:io';

import 'package:arene_mobile/app/app.dart';
import 'package:arene_mobile/app/router.dart';
import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/features/communities/presentation/community_pages.dart';
import 'package:arene_mobile/features/help/presentation/help_page.dart';
import 'package:arene_mobile/features/notifications/presentation/notifications_page.dart';
import 'package:arene_mobile/features/search/presentation/search_page.dart';
import 'package:arene_mobile/features/settings/presentation/settings_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  testWidgets('rejoindre puis quitter une communauté', (tester) async {
    await _pump(tester, const CommunitiesPage());
    await tester.tap(find.text('Découvrir'));
    await tester.pumpAndSettle();

    expect(find.text('Gaming'), findsOneWidget);
    await tester.tap(find.text('Rejoindre').first);
    await tester.pumpAndSettle();
    expect(find.text('Membre').first, findsOneWidget);

    await tester.tap(find.text('Membre').first);
    await tester.pumpAndSettle();
    expect(find.text('Rejoindre').first, findsOneWidget);
  });

  testWidgets('les camps hebdomadaires restent un seul choix', (tester) async {
    await _pump(tester, const CommunitiesPage());
    await tester.tap(find.text('Rejoindre ce camp').first);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('community-row-afrobeats')),
        matching: find.text('Membre'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Rejoindre ce camp'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('community-row-afrobeats')),
        matching: find.text('Rejoindre ce camp'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('community-row-zinli')),
        matching: find.text('Membre'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('les camps hebdomadaires restent un seul choix', (tester) async {
    await _pump(tester, const CommunitiesPage());
    await tester.tap(find.text('Rejoindre ce camp').first);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('community-row-afrobeats')),
        matching: find.text('Membre'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Rejoindre ce camp'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('community-row-afrobeats')),
        matching: find.text('Rejoindre ce camp'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('community-row-zinli')),
        matching: find.text('Membre'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('suivre puis ne plus suivre un membre', (tester) async {
    await _pump(tester, const FollowersPage());
    expect(find.text('Suivi').first, findsOneWidget);

    await tester.tap(find.text('Suivi').first);
    await tester.pumpAndSettle();
    expect(find.text('Suivre').first, findsOneWidget);

    await tester.tap(find.text('Suivre').first);
    await tester.pumpAndSettle();
    expect(find.text('Suivi').first, findsOneWidget);
  });

  testWidgets('un signalement exige un motif avant de pouvoir envoyer', (
    tester,
  ) async {
    await _pump(tester, const HelpPage());
    await tester.tap(find.text('Signaler un contenu'));
    await tester.pumpAndSettle();

    var sendButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Envoyer'),
    );
    expect(sendButton.onPressed, isNull);

    await tester.tap(find.text('Harcèlement'));
    await tester.pumpAndSettle();
    sendButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Envoyer'),
    );
    expect(sendButton.onPressed, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Envoyer'));
    await tester.pumpAndSettle();
    expect(find.text('Signalement envoyé'), findsOneWidget);
  });

  testWidgets('se déconnecter demande confirmation', (tester) async {
    await _pump(tester, const SettingsPage());
    await tester.ensureVisible(find.text('Se déconnecter'));
    await tester.tap(find.text('Se déconnecter').first);
    await tester.pumpAndSettle();

    expect(find.text('Se déconnecter ?'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Se déconnecter ?'), findsNothing);
  });

  testWidgets('la confidentialité des votes est privée par défaut', (
    tester,
  ) async {
    await _pump(tester, const SettingsPage());
    await tester.tap(find.text('Confidentialité'));
    await tester.pumpAndSettle();
    expect(find.text('Personne'), findsOneWidget);
  });

  testWidgets('la confidentialité des votes est privée par défaut', (
    tester,
  ) async {
    await _pump(tester, const SettingsPage());
    await tester.tap(find.text('Confidentialité'));
    await tester.pumpAndSettle();
    expect(find.text('Personne'), findsOneWidget);
  });

  testWidgets('la loupe et la cloche ouvrent leurs écrans', (tester) async {
    final router = createAreneRouter(initialLocation: '/accueil');
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Rechercher'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);

    router.go('/accueil');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsPage), findsOneWidget);
  });

  testWidgets('les six nouveaux écrans ont leurs goldens 390 × 844', (
    tester,
  ) async {
    await _setViewport(tester);
    final pages = <(String, String)>[
      ('/communautes', 'goldens/communautes.png'),
      ('/abonnes', 'goldens/abonnes.png'),
      ('/notifications', 'goldens/notifications.png'),
      ('/recherche', 'goldens/recherche.png'),
      ('/parametres', 'goldens/parametres.png'),
      ('/aide', 'goldens/centre-aide.png'),
    ];

    for (final (path, golden) in pages) {
      final router = createAreneRouter(initialLocation: path);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          child: AreneApp(router: router),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile(golden));
      await tester.pumpWidget(const SizedBox());
      router.dispose();
    }
  });
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  await _setViewport(tester);
  await tester.pumpWidget(MaterialApp(theme: areneTheme(), home: page));
  await tester.pumpAndSettle();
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
