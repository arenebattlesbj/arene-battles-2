import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/format/nombres.dart';
import '../../../core/widgets/arene_card.dart';
import '../../../core/widgets/arene_logo.dart';
import '../../../core/widgets/glow_image.dart';
import '../../../core/widgets/neon_button.dart';
import '../../duels/duels.dart';
import '../domain/live_battle.dart';
import 'live_providers.dart';
import '../../shop/shop.dart';

class LivePage extends ConsumerStatefulWidget {
  const LivePage({super.key, required this.battleId});

  final String battleId;

  @override
  ConsumerState<LivePage> createState() => _LivePageState();
}

class _LivePageState extends ConsumerState<LivePage> {
  LiveBattleState _state = const LiveBattleState();
  final ValueNotifier<LiveEnergyFrame> _energy = ValueNotifier(
    const LiveEnergyFrame(),
  );
  final ValueNotifier<int> _drumCount = ValueNotifier(0);
  DuelCamp? _supportCamp;
  LiveGiftConfirmed? _visibleGift;
  LiveReactionSent? _visibleReaction;
  Timer? _giftTimer;
  Timer? _reactionTimer;
  Timer? _highlightTimer;
  String? _streamError;
  var _arenaFlare = false;
  Timer? _flareTimer;

  @override
  void dispose() {
    _giftTimer?.cancel();
    _reactionTimer?.cancel();
    _highlightTimer?.cancel();
    _flareTimer?.cancel();
    _energy.dispose();
    _drumCount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(liveEventsProvider(widget.battleId), (previous, next) {
      next.when(
        data: _handleEvent,
        loading: () {},
        error: (error, stackTrace) {
          setState(() => _streamError = 'Le direct est interrompu : $error');
        },
      );
    });

    final size = MediaQuery.sizeOf(context);
    final activeName = _state.activeCamp == DuelCamp.a ? 'Zenith' : 'Nova';
    final activeInitial = _state.activeCamp == DuelCamp.a ? 'Z' : 'N';
    return Scaffold(
      backgroundColor: AreneColors.abyss,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: DuelMedia(
              initial: activeInitial,
              camp: _state.activeCamp,
              height: size.height,
            ),
          ),
          const _LiveBackdropShade(),
          SafeArea(
            child: Stack(
              children: [
                _LiveTopBar(
                  round: _state.round,
                  remainingSeconds: _state.passageRemainingSeconds,
                  spectatorCount: _state.spectatorCount,
                  scoreA: _state.scoreA,
                  scoreB: _state.scoreB,
                  onBack: () => context.pop(),
                ),
                Positioned(
                  top: size.height * .25,
                  bottom: size.height * .31,
                  left: AreneTokens.space4,
                  child: RepaintBoundary(
                    child: _LiveEnergyGauge(
                      camp: DuelCamp.a,
                      name: 'Zenith',
                      color: AreneColors.campA,
                      energy: _energy,
                    ),
                  ),
                ),
                Positioned(
                  top: size.height * .25,
                  bottom: size.height * .31,
                  right: AreneTokens.space4,
                  child: RepaintBoundary(
                    child: _LiveEnergyGauge(
                      camp: DuelCamp.b,
                      name: 'Nova',
                      color: AreneColors.campB,
                      energy: _energy,
                    ),
                  ),
                ),
                if (_state.voteOpen || _state.voteClosed)
                  Positioned(
                    left: AreneTokens.space12,
                    right: AreneTokens.space12,
                    bottom: AreneTokens.space16,
                    child: _LiveVotePanel(
                      state: _state,
                      onVote: _vote,
                      onMomentOfTruth: () =>
                          context.go('/ceremonie/${widget.battleId}'),
                    ),
                  )
                else
                  Positioned(
                    left: AreneTokens.space8,
                    right: AreneTokens.space8,
                    bottom: AreneTokens.space12,
                    child: _LiveActions(
                      supportCamp: _supportCamp,
                      drumCount: _drumCount,
                      onSelectCamp: _selectSupportCamp,
                      onDrum: _sendDrum,
                      onGifts: _showGiftPanel,
                      onReaction: _sendReaction,
                    ),
                  ),
                if (_visibleGift case final gift?)
                  _GiftFlightOverlay(confirmed: gift),
                if (_visibleReaction case final reaction?)
                  _ReactionToast(reaction: reaction.reaction),
                if (_streamError case final error?)
                  Positioned(
                    top: 100,
                    left: AreneTokens.space12,
                    right: AreneTokens.space12,
                    child: AreneCard(
                      child: Text(
                        error,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AreneColors.error),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _arenaFlare ? .55 : 0,
              duration: const Duration(milliseconds: 180),
              child: const ColoredBox(color: AreneColors.gold),
            ),
          ),
          Positioned(
            top: size.height * .19,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                activeName,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AreneColors.ivory,
                  shadows: const [
                    Shadow(color: AreneColors.abyss, blurRadius: 12),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleEvent(LiveEvent event) {
    final oldEnergy = _energy.value;
    final nextState = event.applyTo(_state);
    if (event is LiveEnergyTick) {
      _state = nextState;
      final nextEnergy = event.camp == DuelCamp.a
          ? oldEnergy.energyA
          : oldEnergy.energyB;
      final crossedThreshold = _crossedThreshold(nextEnergy, event.percentage);
      _energy.value = oldEnergy.withEnergy(
        event.camp,
        event.percentage,
        flashCamp: crossedThreshold ? event.camp : null,
      );
      if (crossedThreshold) _clearHighlightSoon();
      return;
    }

    setState(() {
      _state = nextState;
      _streamError = null;
      if (event is LiveGiftConfirmed) {
        _visibleGift = event;
        _giftTimer?.cancel();
        _giftTimer = Timer(const Duration(milliseconds: 1100), () {
          if (mounted) setState(() => _visibleGift = null);
        });
        if (event.gift.lightsUpArena) _flashArena();
      } else if (event is LiveReactionSent) {
        _visibleReaction = event;
        _reactionTimer?.cancel();
        _reactionTimer = Timer(const Duration(milliseconds: 900), () {
          if (mounted) setState(() => _visibleReaction = null);
        });
      }
    });
  }

  bool _crossedThreshold(int previous, int current) => const [
    25,
    50,
    75,
    100,
  ].any((threshold) => previous < threshold && current >= threshold);

  void _clearHighlightSoon() {
    _highlightTimer?.cancel();
    _highlightTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        final current = _energy.value;
        _energy.value = current.withoutHighlight();
      }
    });
  }

  void _selectSupportCamp(DuelCamp camp) {
    if (_supportCamp != null) return;
    setState(() => _supportCamp = camp);
  }

  Future<void> _sendDrum() async {
    final camp = _supportCamp;
    if (camp == null) return;
    try {
      final sent = await ref
          .read(liveRepositoryProvider)
          .sendDrum(widget.battleId, camp);
      if (sent) {
        _drumCount.value++;
        unawaited(HapticFeedback.selectionClick());
      }
    } on Exception catch (error) {
      _showError('Impossible d’envoyer le tambour : $error');
    }
  }

  Future<void> _sendReaction(LiveReaction reaction) async {
    try {
      await ref
          .read(liveRepositoryProvider)
          .sendReaction(widget.battleId, reaction);
    } on Exception catch (error) {
      _showError('Impossible d’envoyer la réaction : $error');
    }
  }

  Future<void> _showGiftPanel() async {
    final camp = _supportCamp;
    if (camp == null) return;
    final gift = await showModalBottomSheet<ShopGift>(
      context: context,
      backgroundColor: AreneColors.surface,
      isScrollControlled: true,
      builder: (context) => _GiftPanel(gifts: giftCatalog, camp: camp),
    );
    if (gift == null || !mounted) return;
    final purchased = await showShopGiftConfirmation(
      context,
      gift,
      idempotencyKey:
          'live-${widget.battleId}-${gift.id}-'
          '${DateTime.now().microsecondsSinceEpoch}',
    );
    if (purchased != true || !mounted) return;
    try {
      await ref
          .read(liveRepositoryProvider)
          .sendGift(
            widget.battleId,
            LiveGift(
              id: gift.id,
              name: gift.name,
              image: gift.image,
              priceFcfa: gift.priceFcfa,
              energyGain: gift.energyGain,
              isSponsorGift: gift.isSponsorGift,
              lightsUpArena: gift.lightsUpArena,
            ),
            camp,
          );
    } on Exception catch (error) {
      _showError('Paiement enregistré, mais cadeau non envoyé : $error');
    }
  }

  Future<void> _vote(DuelCamp camp) async {
    try {
      await ref.read(liveRepositoryProvider).castVote(widget.battleId, camp);
    } on Exception catch (error) {
      _showError('Ton vote n’a pas été enregistré : $error');
    }
  }

  void _flashArena() {
    _flareTimer?.cancel();
    setState(() => _arenaFlare = true);
    _flareTimer = Timer(const Duration(milliseconds: 420), () {
      if (mounted) setState(() => _arenaFlare = false);
    });
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AreneColors.error),
    );
  }
}

class LiveEnergyFrame {
  const LiveEnergyFrame({this.energyA = 0, this.energyB = 0, this.flashCamp});

  final int energyA;
  final int energyB;
  final DuelCamp? flashCamp;

  LiveEnergyFrame withEnergy(
    DuelCamp camp,
    int percentage, {
    DuelCamp? flashCamp,
  }) => LiveEnergyFrame(
    energyA: camp == DuelCamp.a ? percentage : energyA,
    energyB: camp == DuelCamp.b ? percentage : energyB,
    flashCamp: flashCamp ?? this.flashCamp,
  );

  LiveEnergyFrame withoutHighlight() =>
      LiveEnergyFrame(energyA: energyA, energyB: energyB);
}

class _LiveBackdropShade extends StatelessWidget {
  const _LiveBackdropShade();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AreneColors.abyss.withValues(alpha: .8),
            AreneColors.abyss.withValues(alpha: .13),
            AreneColors.abyss.withValues(alpha: 0),
            AreneColors.abyss.withValues(alpha: .8),
          ],
          stops: [0, .28, .58, 1],
        ),
      ),
    ),
  );
}

class _LiveTopBar extends StatelessWidget {
  const _LiveTopBar({
    required this.round,
    required this.remainingSeconds,
    required this.spectatorCount,
    required this.scoreA,
    required this.scoreB,
    required this.onBack,
  });

  final int round;
  final int remainingSeconds;
  final int spectatorCount;
  final int scoreA;
  final int scoreB;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: AreneTokens.space32 + AreneTokens.space12,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: onBack,
                  tooltip: 'Retour',
                  icon: const Icon(Icons.arrow_back, color: AreneColors.ivory),
                ),
              ),
              const Center(child: AreneLogo(size: AreneTokens.space24)),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.remove_red_eye_outlined,
                      color: AreneColors.ivory,
                    ),
                    const SizedBox(width: AreneTokens.space4),
                    Text(
                      formatCompact(spectatorCount),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(width: AreneTokens.space8),
                  ],
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AreneTokens.space8,
              vertical: AreneTokens.space4,
            ),
            decoration: BoxDecoration(
              color: AreneColors.error,
              borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
            ),
            child: Text(
              'EN DIRECT',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AreneColors.ivory,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: _ScorePlate(
                name: 'Zenith',
                camp: DuelCamp.a,
                score: scoreA,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AreneTokens.space8,
                vertical: AreneTokens.space4,
              ),
              decoration: BoxDecoration(
                color: AreneColors.abyss.withValues(alpha: .8),
                borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                border: Border.all(color: AreneColors.line),
              ),
              child: Text(
                'Manche $round sur 3 · ${_formatTime(remainingSeconds)}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
            Expanded(
              child: _ScorePlate(
                name: 'Nova',
                camp: DuelCamp.b,
                score: scoreB,
                alignEnd: true,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ScorePlate extends StatelessWidget {
  const _ScorePlate({
    required this.name,
    required this.camp,
    required this.score,
    this.alignEnd = false,
  });

  final String name;
  final DuelCamp camp;
  final int score;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final color = camp == DuelCamp.a ? AreneColors.campA : AreneColors.campB;
    return Row(
      mainAxisAlignment: alignEnd
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: [
        if (alignEnd) ...[
          Text(
            '$score',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AreneColors.ivory,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: AreneTokens.space6),
        ],
        Flexible(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ),
        if (!alignEnd) ...[
          const SizedBox(width: AreneTokens.space6),
          Text(
            '$score',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AreneColors.ivory,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ],
    );
  }
}

class _LiveEnergyGauge extends StatelessWidget {
  const _LiveEnergyGauge({
    required this.camp,
    required this.name,
    required this.color,
    required this.energy,
  });

  final DuelCamp camp;
  final String name;
  final Color color;
  final ValueListenable<LiveEnergyFrame> energy;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<LiveEnergyFrame>(
    valueListenable: energy,
    builder: (context, frame, child) {
      final value = camp == DuelCamp.a ? frame.energyA : frame.energyB;
      final glowing = frame.flashCamp == camp;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 52,
        padding: const EdgeInsets.symmetric(
          horizontal: AreneTokens.space4,
          vertical: AreneTokens.space6,
        ),
        decoration: BoxDecoration(
          color: AreneColors.abyss.withValues(alpha: .72),
          borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
          border: Border.all(
            color: color.withValues(alpha: glowing ? 1 : .6),
            width: glowing ? 2 : 1,
          ),
          boxShadow: glowing
              ? [BoxShadow(color: color.withValues(alpha: .8), blurRadius: 16)]
              : null,
        ),
        child: Column(
          children: [
            RotatedBox(
              quarterTurns: 3,
              child: Text(
                'Camp $name',
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: AreneTokens.space4),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Container(
                        width: AreneTokens.space8,
                        decoration: BoxDecoration(
                          color: AreneColors.line,
                          borderRadius: BorderRadius.circular(
                            AreneTokens.radiusPill,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: value / 100,
                          child: Container(
                            width: AreneTokens.space8,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(
                                AreneTokens.radiusPill,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: color.withValues(alpha: .7),
                                  blurRadius: AreneTokens.space8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      for (final threshold in const [25, 50, 75, 100])
                        Positioned(
                          bottom: constraints.maxHeight * threshold / 100 - 1,
                          child: Container(
                            width: AreneTokens.space16,
                            height: 2,
                            color: AreneColors.ivory.withValues(alpha: .8),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: AreneTokens.space4),
            Text(
              '$value%',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AreneColors.ivory,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _LiveActions extends StatelessWidget {
  const _LiveActions({
    required this.supportCamp,
    required this.drumCount,
    required this.onSelectCamp,
    required this.onDrum,
    required this.onGifts,
    required this.onReaction,
  });

  final DuelCamp? supportCamp;
  final ValueListenable<int> drumCount;
  final ValueChanged<DuelCamp> onSelectCamp;
  final VoidCallback onDrum;
  final VoidCallback onGifts;
  final ValueChanged<LiveReaction> onReaction;

  static const _reactionIcons = {
    LiveReaction.fire: Icons.local_fire_department,
    LiveReaction.heartEyes: Icons.favorite,
    LiveReaction.clap: Icons.waving_hand,
    LiveReaction.drum: Icons.music_note,
    LiveReaction.wow: Icons.celebration,
  };

  static const _reactionNames = {
    LiveReaction.fire: 'Flamme',
    LiveReaction.heartEyes: 'Coup de cœur',
    LiveReaction.clap: 'Applaudissements',
    LiveReaction.drum: 'Tambour',
    LiveReaction.wow: 'Émerveillement',
  };

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final reaction in LiveReaction.values)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Réagir : ${_reactionNames[reaction]}',
              onPressed: () => onReaction(reaction),
              icon: Icon(
                _reactionIcons[reaction],
                color: AreneColors.ivory,
                size: AreneTokens.iconSize,
              ),
            ),
        ],
      ),
      if (supportCamp == null)
        AreneCard(
          padding: const EdgeInsets.all(AreneTokens.space8),
          child: Column(
            children: [
              Text(
                'Choisis ton camp pour soutenir',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: AreneTokens.space6),
              Row(
                children: [
                  Expanded(
                    child: _CampSupportButton(
                      camp: DuelCamp.a,
                      name: 'Zenith',
                      onPressed: () => onSelectCamp(DuelCamp.a),
                    ),
                  ),
                  const SizedBox(width: AreneTokens.space8),
                  Expanded(
                    child: _CampSupportButton(
                      camp: DuelCamp.b,
                      name: 'Nova',
                      onPressed: () => onSelectCamp(DuelCamp.b),
                    ),
                  ),
                ],
              ),
            ],
          ),
        )
      else
        Row(
          children: [
            Expanded(
              child: OutlineNeonButton(label: 'Cadeaux', onPressed: onGifts),
            ),
            const SizedBox(width: AreneTokens.space12),
            RepaintBoundary(
              child: ValueListenableBuilder<int>(
                valueListenable: drumCount,
                builder: (context, count, child) => DecoratedBox(
                  decoration: BoxDecoration(
                    color: AreneColors.action,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AreneColors.action.withValues(alpha: .55),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onDrum,
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 68,
                        height: 68,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.shopping_basket_outlined,
                              color: AreneColors.ivory,
                              size: 25,
                            ),
                            Text(
                              count == 0 ? 'Tambour' : 'Tambour $count',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: AreneColors.ivory,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AreneTokens.space12),
            Expanded(
              child: Text(
                'Camp ${supportCamp == DuelCamp.a ? 'Zenith' : 'Nova'}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: supportCamp == DuelCamp.a
                      ? AreneColors.campA
                      : AreneColors.campB,
                ),
              ),
            ),
          ],
        ),
    ],
  );
}

class _CampSupportButton extends StatelessWidget {
  const _CampSupportButton({
    required this.camp,
    required this.name,
    required this.onPressed,
  });

  final DuelCamp camp;
  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = camp == DuelCamp.a ? AreneColors.campA : AreneColors.campB;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
        padding: const EdgeInsets.symmetric(vertical: AreneTokens.space8),
      ),
      child: Text('Camp $name'),
    );
  }
}

class _LiveVotePanel extends StatelessWidget {
  const _LiveVotePanel({
    required this.state,
    required this.onVote,
    required this.onMomentOfTruth,
  });

  final LiveBattleState state;
  final ValueChanged<DuelCamp> onVote;
  final VoidCallback onMomentOfTruth;

  @override
  Widget build(BuildContext context) => AreneCard(
    padding: const EdgeInsets.all(AreneTokens.space12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state.voteClosed) ...[
          Text(
            'Moment de vérité',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: AreneColors.gold),
          ),
          const SizedBox(height: AreneTokens.space8),
          NeonButton(label: 'Voir la cérémonie', onPressed: onMomentOfTruth),
        ] else ...[
          Text(
            'Vote ouvert · ${state.voteRemainingSeconds} s',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AreneTokens.space8),
          if (state.voteRecorded)
            Text(
              'Voix enregistrée',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: AreneColors.success),
            )
          else
            Row(
              children: [
                Expanded(
                  child: _VoteButton(
                    label: 'Voter pour Zenith',
                    color: AreneColors.campA,
                    onPressed: () => onVote(DuelCamp.a),
                  ),
                ),
                const SizedBox(width: AreneTokens.space8),
                Expanded(
                  child: _VoteButton(
                    label: 'Voter pour Nova',
                    color: AreneColors.campB,
                    onPressed: () => onVote(DuelCamp.b),
                  ),
                ),
              ],
            ),
          const SizedBox(height: AreneTokens.space8),
          Text(
            '${formatCompact(state.voterCount)} votants · Le résultat reste secret jusqu’au moment de vérité',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AreneColors.muted),
          ),
        ],
      ],
    ),
  );
}

class _VoteButton extends StatelessWidget {
  const _VoteButton({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AreneTokens.buttonHeight,
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: AreneColors.ivory,
        textStyle: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: AreneColors.ivory, fontWeight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space6),
      ),
      child: Text(label, textAlign: TextAlign.center),
    ),
  );
}

class _GiftPanel extends StatelessWidget {
  const _GiftPanel({required this.gifts, required this.camp});

  final List<ShopGift> gifts;
  final DuelCamp camp;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(AreneTokens.space16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Cadeaux', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AreneTokens.space4),
          Text(
            'Camp ${camp == DuelCamp.a ? 'Zenith' : 'Nova'}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: camp == DuelCamp.a ? AreneColors.campA : AreneColors.campB,
            ),
          ),
          const SizedBox(height: AreneTokens.space8),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: gifts.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AreneTokens.space6),
              itemBuilder: (context, index) {
                final gift = gifts[index];
                return AreneCard(
                  padding: const EdgeInsets.all(AreneTokens.space8),
                  child: Row(
                    children: [
                      Image.asset(
                        gift.image,
                        width: 56,
                        height: 56,
                        fit: BoxFit.contain,
                        cacheWidth:
                            (56 * MediaQuery.devicePixelRatioOf(context))
                                .round(),
                        cacheHeight:
                            (56 * MediaQuery.devicePixelRatioOf(context))
                                .round(),
                        semanticLabel: gift.name,
                      ),
                      const SizedBox(width: AreneTokens.space8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              gift.isSponsorGift
                                  ? '${gift.name} · offert par le sponsor'
                                  : gift.name,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            Text(
                              '+${gift.energyGain} % d’énergie pour ton camp',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: AreneColors.muted),
                            ),
                            Text(
                              gift.priceFcfa == 0
                                  ? 'Gratuit'
                                  : '${gift.priceFcfa} FCFA',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: AreneColors.gold),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Envoyer ${gift.name}',
                        onPressed: () => Navigator.pop(context, gift),
                        icon: const Icon(
                          Icons.card_giftcard,
                          color: AreneColors.action,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AreneTokens.space8),
          Text(
            'Les cadeaux font vibrer l’arène, jamais gagner.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AreneColors.ivory,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class _GiftFlightOverlay extends StatelessWidget {
  const _GiftFlightOverlay({required this.confirmed});

  final LiveGiftConfirmed confirmed;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(confirmed.confirmation),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, progress, child) {
            final campColor = confirmed.camp == DuelCamp.a
                ? AreneColors.campA
                : AreneColors.campB;
            final pop = progress < .22
                ? (.6 + (progress / .22) * .52)
                : (1.12 - ((progress - .22) / .78) * .12);
            final tilt = (1 - progress) * (confirmed.camp == DuelCamp.a ? -.38 : .38);
            return Align(
              alignment: Alignment(
                confirmed.camp == DuelCamp.a ? -.42 : .42,
                .74 - progress * 1.18,
              ),
              child: Opacity(
                opacity: (1 - (progress - .76).clamp(0, .24) / .24),
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0014)
                    ..rotateY(tilt)
                    ..multiply(Matrix4.diagonal3Values(pop, pop, 1)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GlowImage(
                        image: confirmed.gift.image,
                        size: 68,
                        glowColor: AreneColors.gold,
                        intensite: .88,
                        semanticLabel: confirmed.gift.name,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AreneTokens.space8,
                          vertical: AreneTokens.space2,
                        ),
                        decoration: BoxDecoration(
                          color: AreneColors.abyss.withValues(alpha: .85),
                          borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
                          border: Border.all(color: campColor),
                        ),
                        child: Text(
                          confirmed.gift.name,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AreneColors.gold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _ReactionToast extends StatelessWidget {
  const _ReactionToast({required this.reaction});

  final LiveReaction reaction;

  @override
  Widget build(BuildContext context) {
    const icons = {
      LiveReaction.fire: Icons.local_fire_department,
      LiveReaction.heartEyes: Icons.favorite,
      LiveReaction.clap: Icons.waving_hand,
      LiveReaction.drum: Icons.music_note,
      LiveReaction.wow: Icons.celebration,
    };
    return Positioned(
      bottom: 150,
      right: AreneTokens.space24,
      child: IgnorePointer(
        child: Icon(
          icons[reaction],
          color: AreneColors.gold,
          size: 40,
          semanticLabel: reaction.name,
        ),
      ),
    );
  }
}

String _formatTime(int seconds) {
  final minutes = seconds ~/ 60;
  final remaining = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${remaining.toString().padLeft(2, '0')}';
}
