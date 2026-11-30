import 'package:arene_mobile/app/app.dart';
import 'package:arene_mobile/app/router.dart';
import 'package:arene_mobile/features/duels/data/fake_duel_repository.dart';
import 'package:arene_mobile/features/duels/presentation/duels_page.dart';
import 'package:arene_mobile/features/duels/presentation/duel_providers.dart';
import 'package:arene_mobile/features/home/presentation/home_page.dart';
import 'package:arene_mobile/features/seasons/presentation/seasons_page.dart';
import 'package:arene_mobile/features/shop/presentation/shop_pages.dart';
import 'package:arene_mobile/features/verdict/presentation/ceremony_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Test d'intégration bout-en-bout du parcours utilisateur MVP sur l'application Flutter :
/// Lancement -> Connexion -> Accueil -> Tournoi / Tableau -> Duel & Vote gratuit
/// -> Cérémonie du Verdict -> Portefeuille & Boutique Mobile Money.
void main() {
  testWidgets(
    'parcours complet MVP : connexion, tournoi, vote gratuit, verdict et boutique',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final router = createAreneRouter(initialLocation: '/lancement');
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

      // 1. Lancement -> Connexion
      await tester.ensureVisible(find.text('Se connecter').last);
      await tester.tap(find.text('Se connecter').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'E-mail ou numéro de téléphone'),
        '+229 0197000000',
      );
      await tester.enterText(find.byType(TextField).last, 'motdepasse1');
      await tester.tap(find.text('Se connecter').last);
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);

      // 2. Accès au Tableau du Tournoi (Saison) & vérification du cashprize affiché
      await tester.tap(find.text('Tournois').last);
      await tester.pumpAndSettle();
      expect(find.byType(SeasonPage), findsOneWidget);
      expect(find.textContaining('Cagnotte en jeu'), findsOneWidget);

      // 3. Accès aux Duels -> Ouverture du duel 'dance' -> Vote gratuit avec preuve
      await tester.tap(find.text('Duels').last);
      await tester.pumpAndSettle();
      expect(find.byType(DuelsPage), findsOneWidget);

      await tester.tap(find.text('Zenith').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Zenith').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voter pour Zenith'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Voix enregistrée'), findsOneWidget);
      expect(find.text('52 %'), findsOneWidget);

      // 4. Ouverture d'une Cérémonie du Verdict ('dance' dans FakeVerdictRepository)
      router.go('/ceremonie/dance');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CeremonyPage), findsOneWidget);

      // 5. Ouverture du Portefeuille et de la Boutique Mobile Money
      router.go('/portefeuille');
      await tester.pumpAndSettle();
      expect(find.byType(WalletPage), findsOneWidget);
      expect(find.textContaining('Mobile Money'), findsOneWidget);

      router.go('/boutique');
      await tester.pumpAndSettle();
      expect(find.byType(ShopPage), findsOneWidget);
      expect(find.text('Prix tout compris : 1 crédit = 1 FCFA'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
