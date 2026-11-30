import 'package:arene_mobile/app/app.dart';
import 'package:arene_mobile/app/router.dart';
import 'package:arene_mobile/features/duels/data/fake_duel_repository.dart';
import 'package:arene_mobile/features/duels/presentation/duel_providers.dart';
import 'package:arene_mobile/features/verdict/data/fake_verdict_repository.dart';
import 'package:arene_mobile/features/verdict/presentation/ceremony_page.dart';
import 'package:arene_mobile/features/verdict/presentation/decisive_voice_page.dart';
import 'package:arene_mobile/features/verdict/presentation/verdict_hour_page.dart';
import 'package:arene_mobile/features/verdict/presentation/verdict_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('le bouton de l’accueil ouvre l’Heure du Verdict', (
    tester,
  ) async {
    final router = createAreneRouter(initialLocation: '/accueil');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          duelRepositoryProvider.overrideWithValue(
            FakeDuelRepository(delay: Duration.zero),
          ),
          verdictRepositoryProvider.overrideWithValue(FakeVerdictRepository()),
        ],
        child: AreneApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Voir les détails'));
    await tester.tap(find.text('Voir les détails'));
    await tester.pumpAndSettle();

    expect(find.byType(VerdictHourPage), findsOneWidget);
    expect(find.text('Mes duels du jour'), findsOneWidget);
  });

  testWidgets('garder le doigt sur le gagnant accorde le flair', (
    tester,
  ) async {
    await _pumpCeremony(tester);
    await tester.pump(const Duration(seconds: 4));
    final position = tester.getCenter(
      find.byKey(const ValueKey('candidate-b')),
    );
    final gesture = await tester.startGesture(position);
    await tester.pump();
    expect(find.byKey(const ValueKey('ceremony-finger-light')), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));

    expect(find.text('Tu y as cru jusqu’au bout · +40 flair'), findsOneWidget);
    await gesture.up();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le bouton Continuer conduit à la voix décisive', (tester) async {
    final router = createAreneRouter(initialLocation: '/ceremonie/dance');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          verdictRepositoryProvider.overrideWithValue(FakeVerdictRepository()),
        ],
        child: AreneApp(router: router),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 16));
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(find.byType(DecisiveVoicePage), findsOneWidget);
    expect(find.text('Ta voix a tenu.'), findsOneWidget);
  });

  testWidgets('les animations réduites affichent directement le résultat', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          verdictRepositoryProvider.overrideWithValue(FakeVerdictRepository()),
        ],
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: const CeremonyPage(
              duelId: 'dance',
              startDelay: Duration.zero,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Il a manqué 214 voix à Zenith'), findsOneWidget);
    expect(find.text('Continuer'), findsOneWidget);
    expect(find.textContaining('+40 flair'), findsNothing);
  });
}

Future<void> _pumpCeremony(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        verdictRepositoryProvider.overrideWithValue(FakeVerdictRepository()),
      ],
      child: const MaterialApp(
        home: CeremonyPage(duelId: 'dance', startDelay: Duration.zero),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}
