import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/arene_api_client.dart';
import '../data/api_duel_repository.dart';
import '../data/duel_repository.dart';
import '../data/fake_duel_repository.dart';
import '../domain/duel.dart';
import '../domain/vote_state.dart';

final duelRepositoryProvider = Provider<DuelRepository>(
  (ref) => AreneApiConfig.isConfigured
      ? ApiDuelRepository(ref.watch(areneApiClientProvider))
      : FakeDuelRepository(),
);

final duelsProvider = FutureProvider<List<Duel>>(
  (ref) => ref.watch(duelRepositoryProvider).fetchDuels(),
);

final duelVoteProvider =
    NotifierProvider<DuelVoteController, Map<String, DuelVoteState>>(
      DuelVoteController.new,
    );

class DuelVoteController extends Notifier<Map<String, DuelVoteState>> {
  @override
  Map<String, DuelVoteState> build() => const {};

  void select(Duel duel, String candidateId) {
    final current = stateFor(duel.id);
    if (current.status == DuelVoteStatus.sending ||
        current.status == DuelVoteStatus.recorded ||
        duel.candidate(candidateId) == null) {
      return;
    }
    state = {
      ...state,
      duel.id: current.copyWith(
        status: DuelVoteStatus.selected,
        selectedCandidateId: candidateId,
        clearError: true,
      ),
    };
  }

  Future<void> submit(Duel duel) async {
    final current = stateFor(duel.id);
    final candidateId = current.selectedCandidateId;
    if (candidateId == null ||
        current.status == DuelVoteStatus.sending ||
        current.status == DuelVoteStatus.recorded) {
      return;
    }
    _update(
      duel.id,
      current.copyWith(status: DuelVoteStatus.sending, clearError: true),
    );

    try {
      final receipt = await ref
          .read(duelRepositoryProvider)
          .submitVote(duel.id, candidateId);
      _update(
        duel.id,
        stateFor(duel.id).copyWith(
          status: DuelVoteStatus.recorded,
          receipt: receipt,
          clearError: true,
        ),
      );
    } on DuelRepositoryException catch (error) {
      _update(
        duel.id,
        stateFor(
          duel.id,
        ).copyWith(status: DuelVoteStatus.failed, errorMessage: error.message),
      );
    }
  }

  DuelVoteState stateFor(String duelId) =>
      state[duelId] ?? const DuelVoteState();

  void _update(String duelId, DuelVoteState value) {
    state = {...state, duelId: value};
  }
}
