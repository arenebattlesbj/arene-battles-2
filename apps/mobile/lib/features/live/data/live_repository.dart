import '../../duels/duels.dart' show DuelCamp;
import '../domain/live_battle.dart';

abstract interface class LiveRepository {
  Stream<LiveEvent> watchEvents(String battleId);

  Future<bool> sendDrum(String battleId, DuelCamp camp);

  Future<void> sendGift(String battleId, LiveGift gift, DuelCamp camp);

  Future<void> sendReaction(String battleId, LiveReaction reaction);

  Future<void> castVote(String battleId, DuelCamp camp);

  void openVote(String battleId);

  void closeVote(String battleId);

  void dispose();
}
