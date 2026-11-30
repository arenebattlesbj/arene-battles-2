import 'package:arene_mobile/core/design/arene_theme.dart';
import 'package:arene_mobile/features/duels/data/feed_repository.dart';
import 'package:arene_mobile/features/duels/presentation/feed_controller.dart';
import 'package:arene_mobile/features/home/presentation/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('le compositeur respecte les règles de sponsor sur 200 éléments', () {
    final source = List.generate(200, (index) {
      final type = index == 20 || index == 21
          ? FeedItemType.sponsorise
          : index == 22
          ? FeedItemType.live
          : switch (index % 17) {
              0 => FeedItemType.live,
              1 => FeedItemType.ceremony,
              5 || 11 => FeedItemType.sponsorise,
              _ => FeedItemType.duel,
            };
      return FeedEntry(id: 'item-$index', type: type);
    });

    final composed = const FeedComposer().compose(source);
    final sponsorIndices = [
      for (var index = 0; index < composed.length; index++)
        if (composed[index].type == FeedItemType.sponsorise) index,
    ];

    expect(composed.first.type, isNot(FeedItemType.sponsorise));
    for (var index = 1; index < composed.length; index++) {
      final item = composed[index];
      if (item.type != FeedItemType.sponsorise) continue;
      expect(composed[index - 1].type, isNot(FeedItemType.sponsorise));
      expect(composed[index - 1].type, isNot(FeedItemType.live));
      expect(composed[index - 1].type, isNot(FeedItemType.ceremony));
      if (index + 1 < composed.length) {
        expect(composed[index + 1].type, isNot(FeedItemType.live));
        expect(composed[index + 1].type, isNot(FeedItemType.ceremony));
      }
    }
    for (var index = 0; index + 5 < composed.length; index++) {
      final count = composed
          .skip(index)
          .take(6)
          .where((item) => item.type == FeedItemType.sponsorise)
          .length;
      expect(count, lessThanOrEqualTo(1));
    }
    expect(sponsorIndices, isNotEmpty);
  });

  test('les pages du dépôt ne répètent aucun élément', () async {
    final repository = FakeFeedRepository(delay: Duration.zero);
    final firstPage = await repository.page(null);
    final secondPage = await repository.page(firstPage.nextCursor);
    final ids = [
      ...firstPage.items,
      ...secondPage.items,
    ].map((item) => item.id).toList();

    expect(firstPage.items, hasLength(10));
    expect(secondPage.items, hasLength(10));
    expect(ids.toSet(), hasLength(ids.length));
    expect(firstPage.nextCursor, isNotNull);
  });

  testWidgets('charge le paquet suivant quand il reste trois éléments', (
    tester,
  ) async {
    final repository = _MemoryFeedRepository(items: _publications(30));
    await _pumpHome(tester, repository);

    expect(repository.calls, 1);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('feed-entry-item-7')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
  });

  testWidgets('tirer vers le bas recharge le fil', (tester) async {
    final repository = _MemoryFeedRepository(items: _publications(20));
    await _pumpHome(tester, repository);

    await tester.drag(
      find.byKey(const ValueKey('home-feed')),
      const Offset(0, 500),
    );
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    expect(find.text('Nouveau 1'), findsOneWidget);
  });

  testWidgets('la pilule des nouveautés recharge et ramène en haut', (
    tester,
  ) async {
    final repository = _MemoryFeedRepository(items: _publications(30));
    await _pumpHome(tester, repository);
    await tester.drag(
      find.byKey(const ValueKey('home-feed')),
      const Offset(0, -650),
    );
    await tester.pumpAndSettle();
    expect(find.text('L’Heure du Verdict'), findsNothing);
    await tester.pump(const Duration(seconds: 45));

    final pill = find.text('Nouveaux duels');
    expect(pill, findsOneWidget);
    await tester.tap(pill);
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    expect(find.text('L’Heure du Verdict'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('L’Heure du Verdict')).dy,
      lessThan(300),
    );
  });

  testWidgets('une erreur de chargement affiche Réessayer', (tester) async {
    final repository = _MemoryFeedRepository(
      items: _publications(20),
      failures: 1,
    );
    await _pumpHome(tester, repository);

    expect(find.text('Impossible de charger la suite'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    expect(find.byKey(const ValueKey('feed-entry-item-0')), findsOneWidget);
  });
}

Future<void> _pumpHome(
  WidgetTester tester,
  _MemoryFeedRepository repository,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [feedRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(theme: areneTheme(), home: const HomePage()),
    ),
  );
  await tester.pumpAndSettle();
}

List<FeedEntry> _publications(int count) => List.generate(
  count,
  (index) => FeedEntry(
    id: 'item-$index',
    type: FeedItemType.publication,
    title: 'Créateur $index',
    description: 'Publication $index',
  ),
);

class _MemoryFeedRepository implements FeedRepository {
  _MemoryFeedRepository({required List<FeedEntry> items, this.failures = 0})
    : _items = List.of(items);

  final List<FeedEntry> _items;
  int failures;
  var calls = 0;
  var _hasRequestedFirstPage = false;
  var _refreshNumber = 0;

  @override
  Future<FeedPage> page(String? cursor) async {
    calls++;
    if (failures > 0) {
      failures--;
      throw const FeedRepositoryException('Réseau indisponible');
    }
    if (cursor == null && _hasRequestedFirstPage) {
      _refreshNumber++;
      _items.insert(
        0,
        FeedEntry(
          id: 'new-$calls',
          type: FeedItemType.publication,
          title: 'Nouveau $_refreshNumber',
        ),
      );
    }
    if (cursor == null) _hasRequestedFirstPage = true;
    final start = cursor == null ? 0 : int.parse(cursor);
    final end = (start + 10).clamp(0, _items.length);
    return FeedPage(
      items: List.unmodifiable(_items.sublist(start, end)),
      nextCursor: end < _items.length ? '$end' : null,
    );
  }
}
