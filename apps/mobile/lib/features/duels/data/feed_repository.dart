import '../domain/duel.dart';
import 'fake_duel_repository.dart';

enum FeedItemType {
  duel,
  publication,
  pronostic,
  defiFlash,
  choisisTonCamp,
  createursADecouvrir,
  sponsorise,
  live,
  ceremony,
}

class FeedEntry {
  const FeedEntry({
    required this.id,
    required this.type,
    this.duel,
    this.title,
    this.description,
    this.creatorNames = const [],
  });

  final String id;
  final FeedItemType type;
  final Duel? duel;
  final String? title;
  final String? description;
  final List<String> creatorNames;
}

class FeedPage {
  const FeedPage({required this.items, required this.nextCursor});

  final List<FeedEntry> items;
  final String? nextCursor;
}

abstract interface class FeedRepository {
  Future<FeedPage> page(String? cursor);
}

class FeedRepositoryException implements Exception {
  const FeedRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

class FeedComposer {
  const FeedComposer();

  List<FeedEntry> compose(List<FeedEntry> source) {
    final result = <FeedEntry>[];
    var lastSponsorIndex = -6;

    for (var index = 0; index < source.length; index++) {
      final item = source[index];
      if (item.type != FeedItemType.sponsorise) {
        result.add(item);
        continue;
      }

      final previous = _previousNonSponsorType(result);
      final next = _nextNonSponsorType(source, index + 1);
      final adjacentToLive =
          _isLiveOrCeremony(previous) || _isLiveOrCeremony(next);
      if (result.isEmpty ||
          result.length - lastSponsorIndex < 6 ||
          adjacentToLive) {
        continue;
      }

      result.add(item);
      lastSponsorIndex = result.length - 1;
    }

    return List.unmodifiable(result);
  }

  FeedItemType? _previousNonSponsorType(List<FeedEntry> items) {
    for (var index = items.length - 1; index >= 0; index--) {
      if (items[index].type != FeedItemType.sponsorise) {
        return items[index].type;
      }
    }
    return null;
  }

  FeedItemType? _nextNonSponsorType(List<FeedEntry> items, int start) {
    for (var index = start; index < items.length; index++) {
      if (items[index].type != FeedItemType.sponsorise) {
        return items[index].type;
      }
    }
    return null;
  }

  bool _isLiveOrCeremony(FeedItemType? type) =>
      type == FeedItemType.live || type == FeedItemType.ceremony;
}

class FakeFeedRepository implements FeedRepository {
  FakeFeedRepository({
    this.delay = const Duration(milliseconds: 300),
    this.pageSize = 10,
    List<FeedEntry>? items,
  }) : _items = List.of(items ?? _sampleEntries());

  final Duration delay;
  final int pageSize;
  final List<FeedEntry> _items;
  var _firstPageRequested = false;
  var _refreshNumber = 0;

  @override
  Future<FeedPage> page(String? cursor) async {
    await Future<void>.delayed(delay);
    final start = cursor == null ? 0 : _parseCursor(cursor);
    if (cursor == null && _firstPageRequested) {
      _refreshNumber++;
      _items.insertAll(0, _newEntries(_refreshNumber));
    }
    if (cursor == null) _firstPageRequested = true;

    final end = (start + pageSize).clamp(0, _items.length);
    final items = List<FeedEntry>.unmodifiable(_items.sublist(start, end));
    return FeedPage(
      items: items,
      nextCursor: end < _items.length ? '$end' : null,
    );
  }

  int _parseCursor(String cursor) {
    final value = int.tryParse(cursor);
    if (value == null || value < 0 || value > _items.length) {
      throw FormatException('Curseur de fil invalide : $cursor');
    }
    return value;
  }

  static List<FeedEntry> _sampleEntries() {
    const composer = FeedComposer();
    final source = <FeedEntry>[];
    final duels = FakeDuelRepository.sampleDuels;
    const communityNames = ['MayaStyle', 'Kossi Beats', 'Afiavi'];
    const creators = ['Nova', 'Zenith', 'Afi', 'Kessi', 'Nouvelle voix'];
    const otherTypes = [
      FeedItemType.pronostic,
      FeedItemType.defiFlash,
      FeedItemType.choisisTonCamp,
      FeedItemType.createursADecouvrir,
    ];

    for (var index = 0; index < 120; index++) {
      final duel = _duelAt(duels[index % duels.length], index);
      final slot = index % 12;
      if (slot == 0 || slot == 1 || slot == 3 || slot == 5 || slot == 9) {
        source.add(
          FeedEntry(id: 'duel-${duel.id}', type: FeedItemType.duel, duel: duel),
        );
      } else if (slot == 2 || slot == 6) {
        final name = communityNames[index % communityNames.length];
        source.add(
          FeedEntry(
            id: 'publication-${index + 1}',
            type: FeedItemType.publication,
            title: name,
            description: 'Une nouvelle création à découvrir.',
          ),
        );
      } else if (slot == 7) {
        source.add(
          FeedEntry(
            id: 'sponsor-${index + 1}',
            type: FeedItemType.sponsorise,
            duel: duel,
          ),
        );
      } else if (slot == 10) {
        source.add(
          FeedEntry(
            id: 'live-${index + 1}',
            type: FeedItemType.live,
            title: 'Grand direct',
          ),
        );
      } else if (slot == 11) {
        source.add(
          FeedEntry(
            id: 'ceremony-${index + 1}',
            type: FeedItemType.ceremony,
            title: 'Cérémonie du verdict',
          ),
        );
      } else if (slot == 8) {
        source.add(
          FeedEntry(
            id: 'creators-${index + 1}',
            type: FeedItemType.createursADecouvrir,
            title: 'Créateurs à découvrir',
            creatorNames: creators,
          ),
        );
      } else {
        final type = otherTypes[(index ~/ 12) % otherTypes.length];
        source.add(
          FeedEntry(
            id: '${type.name}-${index + 1}',
            type: type,
            duel: type == FeedItemType.pronostic ? duel : null,
            title: 'Un nouveau rendez-vous de la communauté',
            creatorNames: type == FeedItemType.createursADecouvrir
                ? creators
                : const [],
          ),
        );
      }
    }
    return composer.compose(source);
  }

  static List<FeedEntry> _newEntries(int refreshNumber) {
    final duel = _duelAt(
      FakeDuelRepository.sampleDuels.first,
      1000 + refreshNumber,
    );
    return [
      FeedEntry(id: 'new-${duel.id}', type: FeedItemType.duel, duel: duel),
      FeedEntry(
        id: 'new-publication-$refreshNumber',
        type: FeedItemType.publication,
        title: 'Afiavi',
        description: 'Une nouvelle publication vient d’arriver.',
      ),
    ];
  }

  static Duel _duelAt(Duel source, int index) => Duel(
    id: index < FakeDuelRepository.sampleDuels.length
        ? source.id
        : '${source.id}-$index',
    question: source.question,
    category: source.category,
    campA: source.campA,
    campB: source.campB,
    voterCount: source.voterCount,
    verdictTime: source.verdictTime,
  );
}
