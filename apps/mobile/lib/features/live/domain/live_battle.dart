import '../../duels/duels.dart' show DuelCamp;

sealed class LiveEvent {
  const LiveEvent();

  LiveBattleState applyTo(LiveBattleState state);
}

final class LivePassageStarted extends LiveEvent {
  const LivePassageStarted({
    required this.round,
    required this.activeCamp,
    required this.remainingSeconds,
    required this.spectatorCount,
    required this.scoreA,
    required this.scoreB,
  });

  final int round;
  final DuelCamp activeCamp;
  final int remainingSeconds;
  final int spectatorCount;
  final int scoreA;
  final int scoreB;

  @override
  LiveBattleState applyTo(LiveBattleState state) => state.copyWith(
    round: round,
    activeCamp: activeCamp,
    passageRemainingSeconds: remainingSeconds,
    spectatorCount: spectatorCount,
    scoreA: scoreA,
    scoreB: scoreB,
  );
}

final class LivePassageCountdownTick extends LiveEvent {
  const LivePassageCountdownTick(this.secondsLeft);

  final int secondsLeft;

  @override
  LiveBattleState applyTo(LiveBattleState state) =>
      state.copyWith(passageRemainingSeconds: secondsLeft.clamp(0, 120));
}

final class LiveEnergyTick extends LiveEvent {
  const LiveEnergyTick({required this.camp, required this.percentage});

  final DuelCamp camp;
  final int percentage;

  @override
  LiveBattleState applyTo(LiveBattleState state) {
    final bounded = percentage.clamp(0, 100);
    return camp == DuelCamp.a
        ? state.copyWith(energyA: bounded)
        : state.copyWith(energyB: bounded);
  }
}

final class LiveVoteOpened extends LiveEvent {
  const LiveVoteOpened({required this.voterCount, required this.secondsLeft});

  final int voterCount;
  final int secondsLeft;

  @override
  LiveBattleState applyTo(LiveBattleState state) => state.copyWith(
    voteOpen: true,
    voteRecorded: false,
    voteClosed: false,
    voterCount: voterCount,
    voteRemainingSeconds: secondsLeft,
    clearVotedCamp: true,
  );
}

final class LiveVoteCountdownTick extends LiveEvent {
  const LiveVoteCountdownTick(this.secondsLeft);

  final int secondsLeft;

  @override
  LiveBattleState applyTo(LiveBattleState state) =>
      state.copyWith(voteRemainingSeconds: secondsLeft.clamp(0, 60));
}

final class LiveVoteRegistered extends LiveEvent {
  const LiveVoteRegistered({required this.camp, required this.voterCount});

  final DuelCamp camp;
  final int voterCount;

  @override
  LiveBattleState applyTo(LiveBattleState state) => state.copyWith(
    voteRecorded: true,
    votedCamp: camp,
    voterCount: voterCount,
  );
}

final class LiveVoteClosed extends LiveEvent {
  const LiveVoteClosed();

  @override
  LiveBattleState applyTo(LiveBattleState state) =>
      state.copyWith(voteOpen: false, voteClosed: true);
}

final class LiveGiftConfirmed extends LiveEvent {
  const LiveGiftConfirmed({
    required this.gift,
    required this.camp,
    required this.confirmation,
  });

  final LiveGift gift;
  final DuelCamp camp;
  final int confirmation;

  @override
  LiveBattleState applyTo(LiveBattleState state) =>
      state.copyWith(lastConfirmedGift: this);
}

final class LiveReactionSent extends LiveEvent {
  const LiveReactionSent({required this.reaction, required this.confirmation});

  final LiveReaction reaction;
  final int confirmation;

  @override
  LiveBattleState applyTo(LiveBattleState state) =>
      state.copyWith(lastReaction: this);
}

final class LiveBattleState {
  const LiveBattleState({
    this.round = 2,
    this.activeCamp = DuelCamp.a,
    this.passageRemainingSeconds = 120,
    this.spectatorCount = 3214,
    this.scoreA = 2,
    this.scoreB = 1,
    this.energyA = 0,
    this.energyB = 0,
    this.voteOpen = false,
    this.voteRecorded = false,
    this.voteClosed = false,
    this.voterCount = 0,
    this.voteRemainingSeconds = 60,
    this.votedCamp,
    this.lastConfirmedGift,
    this.lastReaction,
  });

  final int round;
  final DuelCamp activeCamp;
  final int passageRemainingSeconds;
  final int spectatorCount;
  final int scoreA;
  final int scoreB;
  final int energyA;
  final int energyB;
  final bool voteOpen;
  final bool voteRecorded;
  final bool voteClosed;
  final int voterCount;
  final int voteRemainingSeconds;
  final DuelCamp? votedCamp;
  final LiveGiftConfirmed? lastConfirmedGift;
  final LiveReactionSent? lastReaction;

  LiveBattleState copyWith({
    int? round,
    DuelCamp? activeCamp,
    int? passageRemainingSeconds,
    int? spectatorCount,
    int? scoreA,
    int? scoreB,
    int? energyA,
    int? energyB,
    bool? voteOpen,
    bool? voteRecorded,
    bool? voteClosed,
    int? voterCount,
    int? voteRemainingSeconds,
    DuelCamp? votedCamp,
    LiveGiftConfirmed? lastConfirmedGift,
    LiveReactionSent? lastReaction,
    bool clearVotedCamp = false,
  }) => LiveBattleState(
    round: round ?? this.round,
    activeCamp: activeCamp ?? this.activeCamp,
    passageRemainingSeconds:
        passageRemainingSeconds ?? this.passageRemainingSeconds,
    spectatorCount: spectatorCount ?? this.spectatorCount,
    scoreA: scoreA ?? this.scoreA,
    scoreB: scoreB ?? this.scoreB,
    energyA: energyA ?? this.energyA,
    energyB: energyB ?? this.energyB,
    voteOpen: voteOpen ?? this.voteOpen,
    voteRecorded: voteRecorded ?? this.voteRecorded,
    voteClosed: voteClosed ?? this.voteClosed,
    voterCount: voterCount ?? this.voterCount,
    voteRemainingSeconds: voteRemainingSeconds ?? this.voteRemainingSeconds,
    votedCamp: clearVotedCamp ? null : votedCamp ?? this.votedCamp,
    lastConfirmedGift: lastConfirmedGift ?? this.lastConfirmedGift,
    lastReaction: lastReaction ?? this.lastReaction,
  );
}

class LiveGift {
  const LiveGift({
    required this.id,
    required this.name,
    required this.image,
    required this.priceFcfa,
    required this.energyGain,
    this.isSponsorGift = false,
    this.lightsUpArena = false,
  });

  final String id;
  final String name;
  final String image;
  final int priceFcfa;
  final int energyGain;
  final bool isSponsorGift;
  final bool lightsUpArena;
}

enum LiveReaction { fire, heartEyes, clap, drum, wow }
