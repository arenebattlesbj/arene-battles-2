import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/arene_api_client.dart';
import '../data/api_live_repository.dart';
import '../data/fake_live_repository.dart';
import '../data/live_repository.dart';
import '../domain/live_battle.dart';

final liveRepositoryProvider = Provider<LiveRepository>((ref) {
  final repository = AreneApiConfig.isConfigured
      ? ApiLiveRepository(ref.watch(areneApiClientProvider))
      : FakeLiveRepository();
  ref.onDispose(repository.dispose);
  return repository;
});

final liveEventsProvider = StreamProvider.family<LiveEvent, String>(
  (ref, battleId) => ref.watch(liveRepositoryProvider).watchEvents(battleId),
);
