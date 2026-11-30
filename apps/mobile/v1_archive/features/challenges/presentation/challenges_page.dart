import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/arene_images.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_card.dart';
import '../../../core/widgets/glow_image.dart';
import '../../../core/widgets/neon_button.dart';
import '../../../core/widgets/vs_badge.dart';
import '../../duels/duels.dart';
import '../domain/challenge.dart';
import 'challenge_providers.dart';

class ChallengesPage extends ConsumerStatefulWidget {
  const ChallengesPage({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  ConsumerState<ChallengesPage> createState() => _ChallengesPageState();
}

class _ChallengesPageState extends ConsumerState<ChallengesPage> {
  Timer? _countdownTimer;
  var _now = DateTime.now();

  DateTime get _currentTime => widget.clock?.call() ?? _now;

  @override
  void initState() {
    super.initState();
    if (widget.clock == null) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        final challenges = ref.read(dailyChallengesProvider).asData?.value;
        if (challenges == null) return;
        final nextNow = DateTime.now();
        final label = challenges.flash.remainingLabel(_now);
        final nextLabel = challenges.flash.remainingLabel(nextNow);
        if (label != nextLabel) setState(() => _now = nextNow);
        if (challenges.flash.remainingAt(nextNow) == Duration.zero) {
          _countdownTimer?.cancel();
        }
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final daily = ref.watch(dailyChallengesProvider);
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(title: const Text('Défis')),
      body: SafeArea(
        top: false,
        child: daily.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Impossible de charger les défis.',
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: AreneColors.error),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(dailyChallengesProvider),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
          data: (challenges) =>
              _ChallengesFeed(challenges: challenges, now: _currentTime),
        ),
      ),
    );
  }
}

class _ChallengesFeed extends StatelessWidget {
  const _ChallengesFeed({required this.challenges, required this.now});

  final DailyChallenges challenges;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AreneTokens.space12,
        AreneTokens.space8,
        AreneTokens.space12,
        AreneTokens.space32,
      ),
      children: [
        _FlashChallengeCard(challenge: challenges.flash, now: now),
        const SizedBox(height: AreneTokens.space12),
        _DailyQuestsCard(quests: challenges.quests),
        const SizedBox(height: AreneTokens.space12),
        _StreakCard(
          days: challenges.streakDays,
          history: challenges.streakHistory,
          freezeCount: challenges.freezeCount,
        ),
        const SizedBox(height: AreneTokens.space20),
        Text(
          'La suite de la semaine',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AreneTokens.space8),
        _SundayMeetupCard(theme: challenges.sundayTheme),
        const SizedBox(height: AreneTokens.space12),
        const _ChooseYourCampCard(),
      ],
    );
  }
}

class _FlashChallengeCard extends StatelessWidget {
  const _FlashChallengeCard({required this.challenge, required this.now});

  final FlashChallenge challenge;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final ended = challenge.remainingAt(now) == Duration.zero;
    return AreneCard(
      padding: const EdgeInsets.all(AreneTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
                child: Stack(
                  children: [
                    const DuelMedia(
                      initial: 'G',
                      camp: DuelCamp.a,
                      height: 320,
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              AreneColors.abyss.withValues(alpha: .15),
                              AreneColors.abyss.withValues(alpha: .95),
                            ],
                            stops: const [0, .48, 1],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: AreneTokens.space12,
                      right: AreneTokens.space12,
                      bottom: AreneTokens.space12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            challenge.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: AreneTokens.space4),
                          Text(
                            'Les 3 meilleures réponses passent au vote du grand direct',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AreneColors.muted),
                          ),
                          const SizedBox(height: AreneTokens.space8),
                          NeonButton(
                            label: ended ? 'Défi terminé' : 'Relever le défi',
                            onPressed: ended
                                ? null
                                : () => context.push('/publier'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: AreneTokens.space8,
                top: AreneTokens.space8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AreneTokens.space8,
                    vertical: AreneTokens.space4,
                  ),
                  decoration: BoxDecoration(
                    color: ended ? AreneColors.raised : AreneColors.campB,
                    borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                  ),
                  child: Text(
                    challenge.remainingLabel(now),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AreneColors.ivory,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: AreneTokens.space8,
                top: AreneTokens.space8,
                child: Icon(
                  Icons.flash_on,
                  color: ended ? AreneColors.muted : AreneColors.gold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyQuestsCard extends StatelessWidget {
  const _DailyQuestsCard({required this.quests});

  final List<DailyQuest> quests;

  @override
  Widget build(BuildContext context) {
    return AreneCard(
      padding: const EdgeInsets.all(AreneTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Quêtes du jour',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AreneTokens.space8),
          for (final quest in quests) ...[
            _QuestRow(quest: quest),
            if (quest != quests.last)
              const SizedBox(height: AreneTokens.space8),
          ],
          const SizedBox(height: AreneTokens.space8),
          Text(
            '+flair et 1 gel de série',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AreneColors.gold),
          ),
        ],
      ),
    );
  }
}

class _QuestRow extends StatelessWidget {
  const _QuestRow({required this.quest});

  final DailyQuest quest;

  @override
  Widget build(BuildContext context) {
    final statusColor = quest.isComplete
        ? AreneColors.success
        : AreneColors.campB;
    return Row(
      children: [
        GlowImage(
          image: quest.icon,
          size: AreneTokens.space32,
          glowColor: quest.label == 'Pronostiquer'
              ? AreneColors.campB
              : AreneColors.action,
          intensite: .7,
          semanticLabel: quest.label,
        ),
        const SizedBox(width: AreneTokens.space8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      quest.label,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  if (quest.isComplete)
                    const Icon(
                      Icons.check_circle,
                      color: AreneColors.success,
                      size: 18,
                    )
                  else
                    Text(
                      '${quest.completed}/${quest.total}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                ],
              ),
              const SizedBox(height: AreneTokens.space4),
              ClipRRect(
                borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                child: LinearProgressIndicator(
                  value: quest.progress,
                  minHeight: AreneTokens.space4,
                  backgroundColor: AreneColors.raised,
                  valueColor: AlwaysStoppedAnimation(statusColor),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({
    required this.days,
    required this.history,
    required this.freezeCount,
  });

  final int days;
  final List<bool> history;
  final int freezeCount;

  @override
  Widget build(BuildContext context) {
    return AreneCard(
      padding: const EdgeInsets.all(AreneTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlowImage(
                image: AreneImages.icones.serie,
                size: 40,
                glowColor: AreneColors.action,
                intensite: .45,
                semanticLabel: 'Icône de série',
              ),
              const SizedBox(width: AreneTokens.space8),
              Expanded(
                child: Text(
                  'Série : $days jours',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              GlowImage(
                image: AreneImages.icones.gelDeSerie,
                size: AreneTokens.space32,
                glowColor: AreneColors.campB,
                intensite: .3,
                semanticLabel: 'Gel de série',
              ),
              const SizedBox(width: AreneTokens.space4),
              Text('$freezeCount gels'),
            ],
          ),
          const SizedBox(height: AreneTokens.space8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (index, active) in history.indexed)
                CircleAvatar(
                  radius: AreneTokens.space12,
                  backgroundColor: active
                      ? AreneColors.action
                      : AreneColors.raised,
                  child: Text(
                    ['L', 'M', 'M', 'J', 'V', 'S', 'D'][index],
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: active ? AreneColors.ivory : AreneColors.muted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AreneTokens.space8),
          Text(
            'Un gel protège ta série un jour d’absence',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AreneColors.muted),
          ),
        ],
      ),
    );
  }
}

class _SundayMeetupCard extends StatelessWidget {
  const _SundayMeetupCard({required this.theme});

  final String theme;

  @override
  Widget build(BuildContext context) {
    return AreneCard(
      padding: const EdgeInsets.all(AreneTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
            child: const DuelMedia(initial: 'S', camp: DuelCamp.b, height: 136),
          ),
          const SizedBox(height: AreneTokens.space8),
          Text(
            'Rendez-vous du dimanche · 18 h',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AreneColors.campB),
          ),
          Text(theme, style: Theme.of(context).textTheme.titleSmall),
        ],
      ),
    );
  }
}

class _ChooseYourCampCard extends ConsumerStatefulWidget {
  const _ChooseYourCampCard();

  @override
  ConsumerState<_ChooseYourCampCard> createState() =>
      _ChooseYourCampCardState();
}

class _ChooseYourCampCardState extends ConsumerState<_ChooseYourCampCard> {
  ChallengeCamp? _pendingCamp;
  ChallengeCamp? _joinedCamp;
  String? _errorMessage;
  var _isJoining = false;

  @override
  Widget build(BuildContext context) {
    final joinedState = ref.watch(joinedChallengeCampProvider);
    final joinedCamp = _joinedCamp ?? joinedState.asData?.value;
    final visibleError =
        _errorMessage ??
        (joinedState.hasError ? 'Impossible de charger ton camp.' : null);
    return AreneCard(
      padding: const EdgeInsets.all(AreneTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Choisis ton camp',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AreneTokens.space8),
          SizedBox(
            height: 110,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  children: [
                    _TeamChoice(
                      name: 'Team Afrobeats',
                      camp: ChallengeCamp.afrobeats,
                      selected:
                          (_pendingCamp ?? joinedCamp) ==
                          ChallengeCamp.afrobeats,
                      enabled: joinedCamp == null,
                      onTap: () => setState(
                        () => _pendingCamp = ChallengeCamp.afrobeats,
                      ),
                    ),
                    const SizedBox(width: AreneTokens.space8),
                    _TeamChoice(
                      name: 'Team Zinli',
                      camp: ChallengeCamp.zinli,
                      selected:
                          (_pendingCamp ?? joinedCamp) == ChallengeCamp.zinli,
                      enabled: joinedCamp == null,
                      onTap: () =>
                          setState(() => _pendingCamp = ChallengeCamp.zinli),
                    ),
                  ],
                ),
                const VsBadge(size: 40),
              ],
            ),
          ),
          const SizedBox(height: AreneTokens.space8),
          Text(
            'Tes votes de la semaine comptent pour ton camp',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AreneColors.muted),
          ),
          if (joinedCamp == null && _pendingCamp != null) ...[
            const SizedBox(height: AreneTokens.space8),
            NeonButton(
              label: _isJoining
                  ? 'Enregistrement…'
                  : 'Rejoindre ${_teamName(_pendingCamp!)}',
              onPressed: _isJoining ? null : _joinSelectedCamp,
            ),
          ],
          if (joinedCamp != null) ...[
            const SizedBox(height: AreneTokens.space8),
            Text(
              'Tu as rejoint ${_teamName(joinedCamp)}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: _teamColor(joinedCamp)),
            ),
          ],
          if (visibleError != null)
            Padding(
              padding: const EdgeInsets.only(top: AreneTokens.space8),
              child: Text(
                visibleError,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AreneColors.error),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _joinSelectedCamp() async {
    final camp = _pendingCamp;
    if (camp == null) return;
    setState(() {
      _isJoining = true;
      _errorMessage = null;
    });
    try {
      await ref.read(challengeRepositoryProvider).joinCamp(camp);
      if (mounted) {
        ref.invalidate(joinedChallengeCampProvider);
        setState(() {
          _joinedCamp = camp;
          _isJoining = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Impossible de rejoindre ce camp : $error';
          _isJoining = false;
        });
      }
    }
  }
}

class _TeamChoice extends StatelessWidget {
  const _TeamChoice({
    required this.name,
    required this.camp,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String name;
  final ChallengeCamp camp;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _teamColor(camp);
    return Expanded(
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: AreneTokens.motionFast,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: selected ? .4 : .14),
            border: Border.all(
              color: color,
              width: selected ? AreneTokens.space2 : 1,
            ),
            borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
          ),
          child: Text(
            name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: selected ? AreneColors.ivory : color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

Color _teamColor(ChallengeCamp camp) =>
    camp == ChallengeCamp.afrobeats ? AreneColors.campA : AreneColors.campB;

String _teamName(ChallengeCamp camp) =>
    camp == ChallengeCamp.afrobeats ? 'Team Afrobeats' : 'Team Zinli';
