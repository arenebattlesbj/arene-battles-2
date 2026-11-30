import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/arene_images.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_bottom_bar.dart';
import '../../../core/widgets/arene_card.dart';
import '../../../core/widgets/arene_logo.dart';
import '../../../core/widgets/camp_button.dart';
import '../../../core/widgets/creator_emblem.dart';
import '../../../core/widgets/glow_image.dart';
import '../../../core/widgets/neon_button.dart';
import '../../../core/widgets/vs_badge.dart';
import '../domain/duel.dart';
import '../domain/vote_state.dart';
import 'duel_feed.dart';
import 'duel_media.dart';
import 'duel_providers.dart';

class DuelCard extends ConsumerWidget {
  const DuelCard({super.key, required this.duel, this.compact = false});

  final Duel duel;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(duelVoteProvider.notifier);
    void openDuel() => context.push('/duel/${duel.id}');
    final vote = ref.watch(
      duelVoteProvider.select(
        (votes) => votes[duel.id] ?? const DuelVoteState(),
      ),
    );
    final selectedId = vote.selectedCandidateId;

    final card = AreneCard(
      padding: const EdgeInsets.all(AreneTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            duel.category.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AreneColors.action),
          ),
          const SizedBox(height: AreneTokens.space4),
          Text(duel.question, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AreneTokens.space12),
          SizedBox(
            height: compact ? 196 : 280,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _CandidatePanel(
                        candidate: duel.campA,
                        selected: selectedId == duel.campA.id,
                        dimmed:
                            selectedId != null && selectedId != duel.campA.id,
                        voted:
                            vote.status == DuelVoteStatus.recorded &&
                            selectedId == duel.campA.id,
                        locked:
                            vote.status == DuelVoteStatus.sending ||
                            vote.status == DuelVoteStatus.recorded,
                        onTap: compact
                            ? openDuel
                            : () => controller.select(duel, duel.campA.id),
                      ),
                    ),
                    const SizedBox(width: AreneTokens.space8),
                    Expanded(
                      child: _CandidatePanel(
                        candidate: duel.campB,
                        selected: selectedId == duel.campB.id,
                        dimmed:
                            selectedId != null && selectedId != duel.campB.id,
                        voted:
                            vote.status == DuelVoteStatus.recorded &&
                            selectedId == duel.campB.id,
                        locked:
                            vote.status == DuelVoteStatus.sending ||
                            vote.status == DuelVoteStatus.recorded,
                        onTap: compact
                            ? openDuel
                            : () => controller.select(duel, duel.campB.id),
                      ),
                    ),
                  ],
                ),
                const VsBadge(size: 42),
              ],
            ),
          ),
          const SizedBox(height: AreneTokens.space8),
          Text(
            '${_formatVoterCount(duel.voterCount)} votants · verdict à ${duel.verdictTime}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: AreneTokens.space4),
          Text(
            'Gratuit · 1 voix · le résultat ne s’achète pas',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AreneColors.muted),
          ),
          const SizedBox(height: AreneTokens.space12),
          _VoteAction(
            duel: duel,
            vote: vote,
            compact: compact,
            onSubmit: () => controller.submit(duel),
            onOpen: openDuel,
          ),
          if (vote.status == DuelVoteStatus.recorded && vote.receipt != null)
            _RecordedVote(receipt: vote.receipt!),
          if (vote.status == DuelVoteStatus.failed)
            Padding(
              padding: const EdgeInsets.only(top: AreneTokens.space8),
              child: Text(
                '${vote.errorMessage ?? 'Ton vote n’a pas été enregistré.'} Réessaie.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AreneColors.error),
              ),
            ),
        ],
      ),
    );
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
      child: InkWell(
        onTap: compact ? openDuel : null,
        borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
        child: card,
      ),
    );
  }
}

class _RecordedReceipt extends StatelessWidget {
  const _RecordedReceipt({required this.receipt});

  final VoteReceipt receipt;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AreneTokens.space8),
      decoration: BoxDecoration(
        color: AreneColors.success.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AreneColors.success),
          const SizedBox(width: AreneTokens.space8),
          Expanded(
            child: Text(
              'Voix enregistrée · ${receipt.time} · reçu n° ${_formatVoterCount(receipt.number)}',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AreneColors.ivory),
            ),
          ),
        ],
      ),
    );
  }
}

class _CandidatePanel extends StatelessWidget {
  const _CandidatePanel({
    required this.candidate,
    required this.selected,
    required this.dimmed,
    required this.voted,
    required this.locked,
    required this.onTap,
  });

  final DuelCandidate candidate;
  final bool selected;
  final bool dimmed;
  final bool voted;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final campColor = _campColor(candidate.camp);
    return Semantics(
      button: !locked,
      selected: selected,
      label: '${candidate.name}, ${_campLabel(candidate.camp)}',
      child: GestureDetector(
        onTap: locked ? null : onTap,
        child: AnimatedScale(
          scale: selected ? 1.02 : 1.0,
          duration: AreneTokens.motionFast,
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            duration: AreneTokens.motionFast,
            opacity: dimmed ? .48 : 1,
            child: AnimatedContainer(
              duration: AreneTokens.motionFast,
              padding: const EdgeInsets.all(AreneTokens.space6),
            decoration: BoxDecoration(
              color: AreneColors.abyss,
              borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
              border: Border.all(
                color: selected || voted ? campColor : AreneColors.line,
                width: selected || voted ? AreneTokens.space2 : 1,
              ),
              boxShadow: selected || voted
                  ? [
                      BoxShadow(
                        color: campColor.withValues(alpha: .45),
                        blurRadius: AreneTokens.space12,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: DuelMedia(
                    initial: candidate.initial,
                    camp: candidate.camp,
                    height: 120,
                  ),
                ),
                const SizedBox(height: AreneTokens.space4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      candidate.name,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(width: AreneTokens.space4),
                    CreatorEmblem(
                      rank: candidate.emblem == DuelEmblem.champion
                          ? CreatorRank.champion
                          : CreatorRank.creator,
                      size: AreneTokens.space12,
                    ),
                  ],
                ),
                Text(
                  _campLabel(candidate.camp),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: campColor),
                ),
                if (voted)
                  Text(
                    'Tu as voté',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: AreneColors.success),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _VoteAction extends StatelessWidget {
  const _VoteAction({
    required this.duel,
    required this.vote,
    required this.compact,
    required this.onSubmit,
    required this.onOpen,
  });

  final Duel duel;
  final DuelVoteState vote;
  final bool compact;
  final VoidCallback onSubmit;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return OutlineNeonButton(label: 'Choisis ton favori', onPressed: onOpen);
    }
    if (vote.status == DuelVoteStatus.recorded) {
      return const SizedBox.shrink();
    }
    if (vote.status == DuelVoteStatus.sending) {
      final selected = duel.candidate(vote.selectedCandidateId ?? '');
      return SizedBox(
        height: AreneTokens.buttonHeight,
        child: FilledButton(
          onPressed: null,
          style: FilledButton.styleFrom(
            backgroundColor: selected == null
                ? AreneColors.line
                : _campColor(selected.camp),
            shape: const StadiumBorder(),
          ),
          child: const Text('Envoi…'),
        ),
      );
    }
    if (vote.status == DuelVoteStatus.selected ||
        vote.status == DuelVoteStatus.failed) {
      final selected = duel.candidate(vote.selectedCandidateId ?? '');
      if (selected != null) {
        if (vote.status == DuelVoteStatus.failed) {
          final color = _campColor(selected.camp);
          return SizedBox(
            height: AreneTokens.buttonHeight,
            child: FilledButton(
              onPressed: onSubmit,
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: AreneColors.ivory,
                shape: const StadiumBorder(),
              ),
              child: const Text('Réessayer'),
            ),
          );
        } else {
          return CampButton(
            creatorName: selected.name,
            camp: selected.camp == DuelCamp.a ? AreneCamp.a : AreneCamp.b,
            onPressed: onSubmit,
          );
        }
      }
    }
    return OutlineNeonButton(label: 'Choisis ton favori', onPressed: null);
  }
}

class _RecordedVote extends StatelessWidget {
  const _RecordedVote({required this.receipt, this.showReceipt = true});

  final VoteReceipt receipt;
  final bool showReceipt;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AreneTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showReceipt) _RecordedReceipt(receipt: receipt),
          if (showReceipt) const SizedBox(height: AreneTokens.space12),
          Text(
            'Tendance',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AreneColors.action),
          ),
          const SizedBox(height: AreneTokens.space4),
          ClipRRect(
            borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
            child: Row(
              children: [
                Expanded(
                  flex: receipt.campAPercentage,
                  child: Container(
                    height: AreneTokens.space24,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AreneTokens.space8,
                    ),
                    color: AreneColors.campA,
                    child: Text(
                      '${receipt.campAPercentage} %',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AreneColors.ivory,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: receipt.campBPercentage,
                  child: Container(
                    height: AreneTokens.space24,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AreneTokens.space8,
                    ),
                    color: AreneColors.campB,
                    child: Text(
                      '${receipt.campBPercentage} %',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AreneColors.ivory,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AreneTokens.space4),
          Text(
            'Résultat officiel à 21 h',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

class DuelPage extends StatelessWidget {
  const DuelPage({super.key, required this.duelId});

  final String duelId;

  @override
  Widget build(BuildContext context) => DuelFeedScreen(initialDuelId: duelId);
}

class DuelScreen extends ConsumerWidget {
  const DuelScreen({
    super.key,
    required this.duel,
    this.isActive = true,
    this.sponsored = false,
  });

  final Duel duel;
  final bool isActive;
  final bool sponsored;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(duelVoteProvider.notifier);
    final vote = ref.watch(
      duelVoteProvider.select(
        (votes) => votes[duel.id] ?? const DuelVoteState(),
      ),
    );
    final selectedId = vote.selectedCandidateId;

    return TickerMode(
      enabled: isActive,
      child: Scaffold(
        backgroundColor: AreneColors.night,
        body: SafeArea(
          child: Column(
            children: [
              _DuelTopBar(duelId: duel.id),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final mediaHeight = constraints.maxHeight * .56;
                    return SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AreneTokens.space16,
                        AreneTokens.space8,
                        AreneTokens.space16,
                        AreneTokens.space16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (sponsored) const _DuelSponsorLabel(),
                          _DuelStatus(duel: duel),
                          if (vote.status == DuelVoteStatus.recorded &&
                              vote.receipt != null) ...[
                            const SizedBox(height: AreneTokens.space8),
                            _RecordedReceipt(receipt: vote.receipt!),
                          ],
                          const SizedBox(height: AreneTokens.space12),
                          SizedBox(
                            height: mediaHeight,
                            child: _CandidateSwipeRegion(
                              onSwipe: (towardRight) => controller.select(
                                duel,
                                towardRight ? duel.campB.id : duel.campA.id,
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Row(
                                    children: [
                                      for (final candidate in duel.candidates)
                                        Expanded(
                                          child: Padding(
                                            padding: EdgeInsets.only(
                                              right: candidate == duel.campA
                                                  ? AreneTokens.space4
                                                  : 0,
                                              left: candidate == duel.campB
                                                  ? AreneTokens.space4
                                                  : 0,
                                            ),
                                            child: _DuelScreenCandidate(
                                              candidate: candidate,
                                              selected:
                                                  candidate.id == selectedId,
                                              dimmed:
                                                  selectedId != null &&
                                                  selectedId != candidate.id,
                                              voted:
                                                  vote.status ==
                                                      DuelVoteStatus.recorded &&
                                                  selectedId == candidate.id,
                                              locked:
                                                  vote.status ==
                                                      DuelVoteStatus.sending ||
                                                  vote.status ==
                                                      DuelVoteStatus.recorded,
                                              onTap: () => controller.select(
                                                duel,
                                                candidate.id,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const VsBadge(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AreneTokens.space8),
                          Text(
                            'Gratuit · 1 voix par personne · le résultat ne s’achète pas',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: AreneColors.muted),
                          ),
                          const SizedBox(height: AreneTokens.space12),
                          _VoteAction(
                            duel: duel,
                            vote: vote,
                            compact: false,
                            onSubmit: () => controller.submit(duel),
                            onOpen: () {},
                          ),
                          if (vote.status == DuelVoteStatus.recorded &&
                              vote.receipt != null)
                            _RecordedVote(
                              receipt: vote.receipt!,
                              showReceipt: false,
                            ),
                          if (vote.status == DuelVoteStatus.failed)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: AreneTokens.space8,
                              ),
                              child: Text(
                                '${vote.errorMessage ?? 'Ton vote n’a pas été enregistré.'} Réessaie.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: AreneColors.error),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: AreneBottomBar(
          currentIndex: 2,
          onDestinationSelected: (index) => context.go(switch (index) {
            0 => '/accueil',
            1 => '/saison',
            2 => '/duels',
            _ => '/profil',
          }),
        ),
      ),
    );
  }
}

class _DuelSponsorLabel extends StatelessWidget {
  const _DuelSponsorLabel();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AreneTokens.space8),
    child: Text(
      'Défi présenté par VOTRE MARQUE · Sponsorisé',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: AreneColors.muted),
    ),
  );
}

class _CandidateSwipeRegion extends StatefulWidget {
  const _CandidateSwipeRegion({required this.onSwipe, required this.child});

  final ValueChanged<bool> onSwipe;
  final Widget child;

  @override
  State<_CandidateSwipeRegion> createState() => _CandidateSwipeRegionState();
}

class _CandidateSwipeRegionState extends State<_CandidateSwipeRegion> {
  double _dragDistance = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onHorizontalDragStart: (_) => _dragDistance = 0,
    onHorizontalDragUpdate: (details) => _dragDistance += details.delta.dx,
    onHorizontalDragEnd: (details) {
      final distance = _dragDistance;
      final velocity = details.primaryVelocity ?? 0;
      if (distance.abs() >= AreneTokens.space24 || velocity.abs() >= 300) {
        widget.onSwipe(
          distance.abs() >= AreneTokens.space24 ? distance > 0 : velocity > 0,
        );
      }
    },
    child: widget.child,
  );
}

class _DuelTopBar extends StatelessWidget {
  const _DuelTopBar({required this.duelId});

  final String duelId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Retour',
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/accueil'),
            icon: const Icon(Icons.arrow_back),
          ),
          const Expanded(
            child: Center(child: AreneLogo(size: AreneTokens.logoSize)),
          ),
          IconButton(
            tooltip: 'Partager le duel',
            onPressed: () {
              Clipboard.setData(
                ClipboardData(text: 'https://arene.bj/duel/$duelId'),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Lien du duel copié pour WhatsApp / TikTok.'),
                ),
              );
            },
            icon: const Icon(Icons.share_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Plus d’options',
            icon: const Icon(Icons.more_vert),
            onSelected: (_) {},
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'report', child: Text('Signaler le duel')),
            ],
          ),
        ],
      ),
    );
  }
}

class _DuelStatus extends StatelessWidget {
  const _DuelStatus({required this.duel});

  final Duel duel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GlowImage(
          image: AreneImages.coupes.heureDuVerdict,
          size: 52,
          glowColor: AreneColors.gold,
          intensite: .8,
          semanticLabel: 'Trophée du duel',
        ),
        const SizedBox(width: AreneTokens.space8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Duel en cours',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AreneTokens.space8,
                  vertical: AreneTokens.space4,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: AreneColors.line),
                  borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                ),
                child: Text(
                  '${_formatVoterCount(duel.voterCount)} votants · verdict à ${duel.verdictTime}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DuelScreenCandidate extends StatelessWidget {
  const _DuelScreenCandidate({
    required this.candidate,
    required this.selected,
    required this.dimmed,
    required this.voted,
    required this.locked,
    required this.onTap,
  });

  final DuelCandidate candidate;
  final bool selected;
  final bool dimmed;
  final bool voted;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final campColor = _campColor(candidate.camp);
    return Semantics(
      button: !locked,
      selected: selected,
      label: '${candidate.name}, ${_campLabel(candidate.camp)}',
      child: GestureDetector(
        onTap: locked ? null : onTap,
        child: AnimatedOpacity(
          duration: AreneTokens.motionFast,
          opacity: dimmed ? .48 : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
              border: Border.all(
                color: selected || voted ? campColor : AreneColors.line,
                width: selected || voted ? AreneTokens.space2 : 1,
              ),
              boxShadow: selected || voted
                  ? [
                      BoxShadow(
                        color: campColor.withValues(alpha: .42),
                        blurRadius: AreneTokens.space12,
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DuelMedia(
                    initial: candidate.initial,
                    camp: candidate.camp,
                    expand: true,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Color(0x0001070F),
                          Color(0xF201070F),
                        ],
                        stops: [0.42, 0.62, 1],
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AreneTokens.space4,
                        AreneTokens.space4,
                        AreneTokens.space4,
                        AreneTokens.space12,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  candidate.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: AreneTokens.space4),
                              CreatorEmblem(
                                rank: candidate.emblem == DuelEmblem.champion
                                    ? CreatorRank.champion
                                    : CreatorRank.creator,
                                size: AreneTokens.emblemSize,
                              ),
                            ],
                          ),
                          Text(
                            _campLabel(candidate.camp),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: campColor),
                          ),
                          if (voted)
                            Text(
                              'Tu as voté',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(color: AreneColors.success),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Color _campColor(DuelCamp camp) =>
    camp == DuelCamp.a ? AreneColors.campA : AreneColors.campB;

String _campLabel(DuelCamp camp) =>
    camp == DuelCamp.a ? 'Camp Orange' : 'Camp Bleu';

String _formatVoterCount(int count) {
  final digits = count.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write(' ');
    buffer.write(digits[index]);
  }
  return buffer.toString();
}
