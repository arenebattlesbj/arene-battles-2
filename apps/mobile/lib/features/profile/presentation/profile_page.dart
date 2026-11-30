import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_card.dart';
import '../../../core/widgets/badge_earned_overlay.dart';
import '../../../core/widgets/creator_emblem.dart';
import '../../../core/widgets/glow_image.dart';
import '../../duels/duels.dart';
import '../domain/profile.dart';
import 'profile_providers.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  ProfileTab _selectedTab = ProfileTab.showcase;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(myProfileProvider);
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        title: Text(
          _selectedTab == ProfileTab.badges ? 'Mes badges' : 'Mon profil',
        ),
        leading: _selectedTab == ProfileTab.badges
            ? IconButton(
                tooltip: 'Retour au profil',
                onPressed: () =>
                    setState(() => _selectedTab = ProfileTab.showcase),
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        actions: _selectedTab == ProfileTab.badges
            ? null
            : [
                IconButton(
                  tooltip: 'Portefeuille',
                  onPressed: () => context.push('/portefeuille'),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                ),
              ],
      ),
      body: SafeArea(
        top: false,
        child: profile.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Impossible de charger ton profil.',
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: AreneColors.error),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(myProfileProvider),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
          data: (value) => _buildProfile(context, value),
        ),
      ),
    );
  }

  Widget _buildProfile(BuildContext context, UserProfile profile) {
    if (_selectedTab == ProfileTab.badges) {
      return _BadgesTab(badges: profile.badges, onShowEarned: _showEarnedBadge);
    }

    return Column(
      children: [
        _ProfileHeader(
          profile: profile,
          onChooseTitle: () => _chooseTitle(profile),
        ),
        _ProfileTabs(
          selected: _selectedTab,
          onSelected: (tab) => setState(() => _selectedTab = tab),
        ),
        Expanded(
          child: IndexedStack(
            index: _selectedTab.index,
            children: [
              _ShowcaseTab(trophies: profile.trophies),
              const SizedBox.shrink(),
              _VotesTab(profile: profile),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _chooseTitle(UserProfile profile) async {
    final chosen = await showModalBottomSheet<EarnedTitle>(
      context: context,
      backgroundColor: AreneColors.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AreneTokens.space16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Choisis un titre gagné',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AreneTokens.space8),
              for (final title in profile.earnedTitles)
                ListTile(
                  title: Text(title.name),
                  trailing: profile.title == title
                      ? const Icon(Icons.check, color: AreneColors.success)
                      : null,
                  onTap: () => Navigator.pop(context, title),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null) return;
    try {
      await ref.read(profileRepositoryProvider).chooseTitle(chosen);
      ref.invalidate(myProfileProvider);
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de choisir ce titre : $error')),
        );
      }
    }
  }

  void _showEarnedBadge(ProfileBadge badge) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (context) =>
              BadgeEarnedOverlay(image: badge.image, name: badge.name),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile, required this.onChooseTitle});

  final UserProfile profile;
  final VoidCallback onChooseTitle;

  @override
  Widget build(BuildContext context) {
    final titleColor = profile.title.isSeasonChampion
        ? AreneColors.gold
        : AreneColors.muted;
    return Padding(
      padding: const EdgeInsets.only(bottom: AreneTokens.space8),
      child: Column(
        children: [
          SizedBox(
            height: 224,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 160,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(AreneTokens.radiusCard),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        DuelMedia(initial: '', camp: DuelCamp.a, height: 160),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.center,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, AreneColors.abyss],
                            ),
                          ),
                        ),
                        Positioned(
                          right: AreneTokens.space8,
                          top: AreneTokens.space8,
                          child: TextButton.icon(
                            onPressed: () => ScaffoldMessenger.of(context)
                                .showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'La modification de la couverture sera bientôt disponible.',
                                    ),
                                  ),
                                ),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Modifier'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: AreneTokens.space16,
                  top: 108,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [AreneColors.gold, AreneColors.action],
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 48,
                      backgroundColor: AreneColors.raised,
                      child: Text(
                        profile.initial,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: AreneColors.ivory),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 128,
                  right: AreneTokens.space16,
                  top: 172,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              profile.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          if (profile.verified) ...[
                            const SizedBox(width: AreneTokens.space6),
                            const CreatorEmblem(rank: CreatorRank.creator),
                          ],
                        ],
                      ),
                      TextButton(
                        onPressed: onChooseTitle,
                        style: TextButton.styleFrom(
                          foregroundColor: titleColor,
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(profile.title.name),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AreneTokens.space16,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${profile.tribeName} · ${_grouped(profile.tribeSupporters)} supporters',
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: AreneColors.muted),
              ),
            ),
          ),
          const SizedBox(height: AreneTokens.space8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _ProfileStat(
                value: _compact(profile.followers),
                label: 'Abonnés',
              ),
              _ProfileStat(
                value: _compact(profile.following),
                label: 'Abonnements',
              ),
              _ProfileStat(value: _compact(profile.flair), label: 'Flair'),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.titleSmall),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: AreneColors.muted),
        ),
      ],
    );
  }
}

class _ProfileTabs extends StatelessWidget {
  const _ProfileTabs({required this.selected, required this.onSelected});

  final ProfileTab selected;
  final ValueChanged<ProfileTab> onSelected;

  static const _labels = {
    ProfileTab.showcase: 'Ma vitrine',
    ProfileTab.badges: 'Mes badges',
    ProfileTab.votes: 'Mes votes',
  };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space12),
      child: Row(
        children: [
          for (final tab in ProfileTab.values)
            Padding(
              padding: const EdgeInsets.only(right: AreneTokens.space6),
              child: ChoiceChip(
                label: Text(_labels[tab]!),
                selected: tab == selected,
                onSelected: (_) => onSelected(tab),
                selectedColor: AreneColors.action,
                backgroundColor: AreneColors.surface,
                labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: tab == selected
                      ? AreneColors.ivory
                      : AreneColors.muted,
                ),
                side: BorderSide(
                  color: tab == selected
                      ? AreneColors.action
                      : AreneColors.line,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ShowcaseTab extends StatelessWidget {
  const _ShowcaseTab({required this.trophies});

  final List<ProfileTrophy> trophies;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AreneTokens.space12),
      children: [
        AreneCard(
          padding: const EdgeInsets.all(AreneTokens.space12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ma vitrine',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AreneTokens.space8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AreneTokens.space8,
                  vertical: AreneTokens.space24,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AreneColors.raised, AreneColors.abyss],
                  ),
                  borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
                  border: Border.all(color: AreneColors.line),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final trophy in trophies)
                      Expanded(child: _TrophyItem(trophy: trophy)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TrophyItem extends StatelessWidget {
  const _TrophyItem({required this.trophy});

  final ProfileTrophy trophy;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GlowImage(
          image: trophy.image,
          size: 132,
          intensite: .72,
          verrouille: !trophy.earned,
          semanticLabel: trophy.name,
          animations: trophy.earned
              ? const {GlowImageAnimation.respire, GlowImageAnimation.reflet}
              : const {},
        ),
        Text(
          trophy.name,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: trophy.earned ? AreneColors.ivory : AreneColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AreneTokens.space4),
        if (trophy.earned)
          Text(
            trophy.seasonDate,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AreneColors.muted),
          )
        else
          Text(
            'À gagner',
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AreneColors.muted),
          ),
      ],
    );
  }
}

class _BadgesTab extends StatelessWidget {
  const _BadgesTab({required this.badges, required this.onShowEarned});

  final List<ProfileBadge> badges;
  final ValueChanged<ProfileBadge> onShowEarned;

  static const _families = {
    BadgeFamily.creator: 'Créateur',
    BadgeFamily.voter: 'Votant',
    BadgeFamily.tribe: 'Tribu',
  };

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AreneTokens.space12),
      children: [
        for (final family in BadgeFamily.values) ...[
          Padding(
            padding: const EdgeInsets.only(
              top: AreneTokens.space4,
              bottom: AreneTokens.space8,
            ),
            child: Text(
              _families[family]!,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AreneTokens.space8,
            crossAxisSpacing: AreneTokens.space8,
            childAspectRatio: .75,
            children: [
              for (final badge in badges.where((item) => item.family == family))
                _BadgeTile(badge: badge, onShowEarned: onShowEarned),
            ],
          ),
          const SizedBox(height: AreneTokens.space12),
        ],
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.onShowEarned});

  final ProfileBadge badge;
  final ValueChanged<ProfileBadge> onShowEarned;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: badge.earned
          ? '${badge.name}, ${badge.rarity}'
          : '${badge.name}, verrouillé. Comment le gagner.',
      child: GestureDetector(
        onTap: badge.earned
            ? () => onShowEarned(badge)
            : () => _showCondition(context),
        child: AreneCard(
          padding: const EdgeInsets.all(AreneTokens.space4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  GlowImage(
                    image: badge.image,
                    size: 70,
                    intensite: .7,
                    glowColor: switch (badge.family) {
                      BadgeFamily.creator => AreneColors.action,
                      BadgeFamily.voter => AreneColors.campB,
                      BadgeFamily.tribe => AreneColors.gold,
                    },
                    verrouille: !badge.earned,
                    semanticLabel: badge.name,
                  ),
                  if (!badge.earned)
                    Container(
                      padding: const EdgeInsets.all(AreneTokens.space4),
                      decoration: const BoxDecoration(
                        color: AreneColors.abyss,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lock_outline,
                        color: AreneColors.muted,
                        size: 16,
                      ),
                    ),
                ],
              ),
              Text(
                badge.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall,
              ),
              Text(
                badge.rarity,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AreneColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCondition(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AreneColors.surface,
      title: Text('Comment gagner « ${badge.name} »'),
      content: Text(badge.condition),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Compris'),
        ),
      ],
    ),
  );
}

class _VotesTab extends StatelessWidget {
  const _VotesTab({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AreneTokens.space12),
      children: [
        Row(
          children: [
            Expanded(
              child: _VoteSummary(
                value: '${profile.decidingVotes} voix décisives',
                color: AreneColors.gold,
              ),
            ),
            const SizedBox(width: AreneTokens.space8),
            Expanded(
              child: _VoteSummary(
                value: 'Série de ${profile.streakDays} jours',
                color: AreneColors.action,
              ),
            ),
          ],
        ),
        const SizedBox(height: AreneTokens.space12),
        Text(
          'Historique de mes votes',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AreneTokens.space8),
        for (final vote in profile.votes) ...[
          _VoteHistoryTile(vote: vote),
          const SizedBox(height: AreneTokens.space8),
        ],
      ],
    );
  }
}

class _VoteSummary extends StatelessWidget {
  const _VoteSummary({required this.value, required this.color});

  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AreneCard(
      padding: const EdgeInsets.all(AreneTokens.space8),
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
      ),
    );
  }
}

class _VoteHistoryTile extends StatelessWidget {
  const _VoteHistoryTile({required this.vote});

  final ProfileVote vote;

  @override
  Widget build(BuildContext context) {
    final isWon = vote.result.startsWith('Gagné');
    final color = vote.isPending
        ? AreneColors.muted
        : isWon
        ? AreneColors.success
        : AreneColors.muted;
    return AreneCard(
      padding: const EdgeInsets.all(AreneTokens.space12),
      child: Row(
        children: [
          Container(
            width: AreneTokens.space4,
            height: 48,
            decoration: BoxDecoration(
              color: vote.isPending ? AreneColors.line : color,
              borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
            ),
          ),
          const SizedBox(width: AreneTokens.space8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
            child: SizedBox(
              width: 76,
              height: 72,
              child: DuelMedia(
                initial: vote.candidateA.isEmpty
                    ? '?'
                    : vote.candidateA.substring(0, 1),
                camp: DuelCamp.a,
                height: 72,
              ),
            ),
          ),
          const SizedBox(width: AreneTokens.space8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vote.category,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                Text(
                  '${vote.candidateA} vs ${vote.candidateB}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  vote.result,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: color),
                ),
              ],
            ),
          ),
          if (isWon)
            const Icon(Icons.check_circle, color: AreneColors.success)
          else if (vote.isPending)
            const Icon(Icons.schedule, color: AreneColors.muted),
        ],
      ),
    );
  }
}

String _compact(int value) {
  if (value >= 1000) {
    final tenths = value / 1000;
    final formatted = tenths == tenths.roundToDouble()
        ? tenths.toStringAsFixed(0)
        : tenths.toStringAsFixed(1);
    return '${formatted}K';
  }
  return value.toString();
}

String _grouped(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ' ',
);
