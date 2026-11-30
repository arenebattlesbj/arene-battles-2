import 'package:arene_mobile/app/app.dart';
import 'package:arene_mobile/app/router.dart';
import 'package:arene_mobile/features/duels/presentation/duels_page.dart';
import 'package:arene_mobile/features/duels/presentation/duel_feed.dart';
import 'package:arene_mobile/features/home/presentation/home_page.dart';
import 'package:arene_mobile/features/seasons/presentation/seasons_page.dart';
import 'package:arene_mobile/features/auth/presentation/launch_screen.dart';
import 'package:arene_mobile/features/duels/data/fake_duel_repository.dart';
import 'package:arene_mobile/features/duels/presentation/duel_card.dart';
import 'package:arene_mobile/features/duels/presentation/duel_providers.dart';
import 'package:arene_mobile/features/profile/presentation/creator_profile_page.dart';
import 'package:arene_mobile/features/profile/presentation/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('un duel du fil ouvre son écran plein écran', (tester) async {
    final router = createAreneRouter(initialLocation: '/accueil');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          duelRepositoryProvider.overrideWithValue(
            FakeDuelRepository(delay: Duration.zero),
          ),
        ],
        child: AreneApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Qui a livré la meilleure danse ?'));
    await tester.pumpAndSettle();

    expect(find.byType(DuelFeedScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('active-duel-dance')), findsOneWidget);
    expect(find.byType(DuelScreen), findsWidgets);
    expect(find.text('Duel en cours'), findsOneWidget);
    expect(find.text('12 418 votants · verdict à 21 h'), findsOneWidget);
  });

  testWidgets('le routeur ouvre les quatre onglets MVP', (
    tester,
  ) async {
    final router = createAreneRouter(initialLocation: '/accueil');
    addTearDown(router.dispose);

    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);

    await tester.tap(find.text('Tournois').last);
    await tester.pumpAndSettle();
    expect(find.byType(SeasonPage), findsOneWidget);

    await tester.tap(find.text('Duels').last);
    await tester.pumpAndSettle();
    expect(find.byType(DuelsPage), findsOneWidget);
    expect(find.text('Duels en cours'), findsOneWidget);

    await tester.tap(find.text('Profil').last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('MayaStyle'), findsOneWidget);

    await tester.tap(find.text('Accueil').last);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('la route de départ Lancement existe', (tester) async {
    final router = createAreneRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();

    expect(find.byType(LaunchScreen), findsOneWidget);
    expect(find.text('Le réseau social où le public décide'), findsOneWidget);
  });

  testWidgets('la route créateur affiche le profil demandé', (tester) async {
    final router = createAreneRouter(initialLocation: '/createur/nova');
    addTearDown(router.dispose);

    await tester.pumpWidget(ProviderScope(child: AreneApp(router: router)));
    await tester.pumpAndSettle();

    expect(find.byType(CreatorProfilePage), findsOneWidget);
    expect(find.text('Profil créateur'), findsOneWidget);
    expect(find.text('Nova'), findsOneWidget);
  });
}
