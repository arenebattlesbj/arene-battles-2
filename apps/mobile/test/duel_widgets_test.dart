import 'dart:async';

import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/features/duels/data/duel_repository.dart';
import 'package:arene_mobile/features/duels/data/fake_duel_repository.dart';
import 'package:arene_mobile/features/duels/domain/duel.dart';
import 'package:arene_mobile/features/duels/domain/vote_state.dart';
import 'package:arene_mobile/features/duels/presentation/duel_card.dart';
import 'package:arene_mobile/features/duels/presentation/duel_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final duel = FakeDuelRepository.sampleDuels.first;

  testWidgets('la tendance reste cachée et le choix nomme le camp choisi', (
    tester,
  ) async {
    await _pumpCard(tester, FakeDuelRepository(delay: Duration.zero), duel);

    expect(find.textContaining('%'), findsNothing);
    expect(find.text('Choisis ton favori'), findsOneWidget);

    await tester.tap(find.text('Nova').first);
    await tester.pumpAndSettle();
    expect(find.text('Voter pour Nova'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);

    await tester.tap(find.text('Zenith').first);
    await tester.pumpAndSettle();
    expect(find.text('Voter pour Zenith'), findsOneWidget);
    expect(find.text('Voter pour Nova'), findsNothing);
  });

  testWidgets('la confirmation attend la réponse du dépôt', (tester) async {
    final repository = _CompletingRepository();
    await _pumpCard(tester, repository, duel);

    await tester.tap(find.text('Nova').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voter pour Nova'));
    await tester.pump();

    expect(find.text('Envoi…'), findsOneWidget);
    expect(find.textContaining('Voix enregistrée'), findsNothing);
    expect(find.textContaining('%'), findsNothing);

    repository.completer.complete(_receipt);
    await tester.pumpAndSettle();
    expect(find.textContaining('Voix enregistrée'), findsOneWidget);
    expect(find.text('52 %'), findsOneWidget);
    expect(find.text('48 %'), findsOneWidget);
    expect(find.text('Résultat officiel à 21 h'), findsOneWidget);
  });

  testWidgets('une erreur permet de réessayer', (tester) async {
    final repository = _FailingOnceRepository();
    await _pumpCard(tester, repository, duel);

    await tester.tap(find.text('Nova').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voter pour Nova'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Connexion indisponible'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Voix enregistrée'), findsOneWidget);
  });

  testWidgets('un vote enregistré ne permet plus de changer de candidat', (
    tester,
  ) async {
    await _pumpCard(tester, FakeDuelRepository(delay: Duration.zero), duel);

    await tester.tap(find.text('Nova').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voter pour Nova'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zenith').first);
    await tester.pumpAndSettle();

    expect(find.text('Tu as voté'), findsOneWidget);
    expect(find.text('Voter pour Zenith'), findsNothing);
    expect(find.textContaining('52 %'), findsOneWidget);
  });
}

Future<void> _pumpCard(
  WidgetTester tester,
  DuelRepository repository,
  Duel duel,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [duelRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        theme: areneTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(12),
            child: DuelCard(duel: duel),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const _receipt = VoteReceipt(
  time: '20 h 41',
  number: 48213,
  campAPercentage: 52,
  campBPercentage: 48,
);

class _CompletingRepository implements DuelRepository {
  final completer = Completer<VoteReceipt>();

  @override
  Future<List<Duel>> fetchDuels() async => FakeDuelRepository.sampleDuels;

  @override
  Future<VoteReceipt> submitVote(String duelId, String candidateId) =>
      completer.future;
}

class _FailingOnceRepository implements DuelRepository {
  var _attempts = 0;

  @override
  Future<List<Duel>> fetchDuels() async => FakeDuelRepository.sampleDuels;

  @override
  Future<VoteReceipt> submitVote(String duelId, String candidateId) async {
    _attempts++;
    if (_attempts == 1) {
      throw const DuelRepositoryException('Connexion indisponible.');
    }
    return _receipt;
  }
}
