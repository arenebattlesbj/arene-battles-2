import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_card.dart';
import '../../../core/widgets/creator_emblem.dart';
import '../../../core/widgets/glow_image.dart';
import '../../../core/widgets/neon_button.dart';
import '../../duels/duels.dart';
import '../domain/profile.dart';
import 'profile_providers.dart';

enum _CreatorTab { publications, duels, badges, showcase, about }

class CreatorProfilePage extends ConsumerStatefulWidget {
  const CreatorProfilePage({super.key, required this.creatorId});

  final String creatorId;

  @override
  ConsumerState<CreatorProfilePage> createState() => _CreatorProfilePageState();
}

class _CreatorProfilePageState extends ConsumerState<CreatorProfilePage> {
  _CreatorTab _selectedTab = _CreatorTab.publications;
  var _following = false;

  @override
  Widget build(BuildContext context) {
    final creator = ref.watch(creatorProfileProvider(widget.creatorId));
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        title: const Text('Profil créateur'),
        leading: IconButton(
          tooltip: 'Retour',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        top: false,
        child: creator.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) =>
              const Center(child: Text('Impossible de charger ce profil.')),
          data: (profile) => profile == null
              ? const Center(child: Text('Ce profil est introuvable.'))
              : _buildCreator(context, profile),
        ),
      ),
    );
  }

  Widget _buildCreator(BuildContext context, CreatorProfile profile) {
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.zero,
                sliver: SliverToBoxAdapter(
                  child: _CreatorHeader(profile: profile),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(AreneTokens.space16),
                sliver: SliverList.list(
                  children: [
                    const SizedBox(height: AreneTokens.space12),
                    Row(
                      children: [
                        Expanded(
                          child: NeonButton(
                            label: _following ? 'Abonné' : 'S’abonner',
                            onPressed: () =>
                                setState(() => _following = !_following),
                          ),
                        ),
                        const SizedBox(width: AreneTokens.space8),
                        Expanded(
                          child: OutlineNeonButton(
                            label: 'Défier',
                            onPressed: () => context.go('/duels'),
                          ),
                        ),
                      ],
                    ),
                    if (!profile.verified) ...[
                      const SizedBox(height: AreneTokens.space8),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/verification-createur'),
                        icon: const Icon(Icons.shield_outlined),
                        label: const Text('Demander la vérification'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            AreneTokens.buttonHeight,
                          ),
                          foregroundColor: AreneColors.ivory,
                          side: const BorderSide(color: AreneColors.line),
                        ),
                      ),
                    ],
                    const SizedBox(height: AreneTokens.space16),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AreneTokens.space12,
                      ),
                      child: Text(
                        profile.presentation,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(height: AreneTokens.space12),
                    const Divider(height: 1),
                    const SizedBox(height: AreneTokens.space8),
                    _CreatorTabs(
                      selected: _selectedTab,
                      onSelected: (tab) => setState(() => _selectedTab = tab),
                    ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AreneTokens.space16,
                  AreneTokens.space8,
                  AreneTokens.space16,
                  AreneTokens.space24,
                ),
                sliver: _creatorContent(profile),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _creatorContent(CreatorProfile profile) {
    switch (_selectedTab) {
      case _CreatorTab.publications:
      case _CreatorTab.duels:
        return SliverGrid(
          delegate: SliverChildBuilderDelegate(
            (context, index) => Stack(
              fit: StackFit.expand,
              children: [
                DuelMedia(
                  initial: profile.publications[index],
                  camp: index.isEven ? DuelCamp.a : DuelCamp.b,
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(AreneTokens.space4),
                    color: AreneColors.abyss.withValues(alpha: .75),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.play_arrow,
                          size: 14,
                          color: AreneColors.ivory,
                        ),
                        Text(
                          '${index.isEven ? 124 : 86} k',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            childCount: profile.publications.length,
          ),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: AreneTokens.space6,
            crossAxisSpacing: AreneTokens.space6,
            childAspectRatio: .8,
          ),
        );
      case _CreatorTab.badges:
        final badges = profile.badges
            .where((badge) => badge.earned)
            .toList(growable: false);
        if (badges.isEmpty) {
          return const SliverToBoxAdapter(
            child: Center(child: Text('Les badges se gagnent dans l’arène.')),
          );
        }
        return SliverGrid(
          delegate: SliverChildBuilderDelegate((context, index) {
            final badge = badges[index];
            return AreneCard(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GlowImage(
                    image: badge.image,
                    size: 68,
                    glowColor: AreneColors.gold,
                    semanticLabel: badge.name,
                  ),
                  const SizedBox(height: AreneTokens.space8),
                  Text(
                    badge.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }, childCount: badges.length),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: AreneTokens.space6,
            crossAxisSpacing: AreneTokens.space6,
            childAspectRatio: .62,
          ),
        );
      case _CreatorTab.showcase:
        return SliverToBoxAdapter(child: _CreatorGlory(profile: profile));
      case _CreatorTab.about:
        return SliverToBoxAdapter(
          child: AreneCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('À propos', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AreneTokens.space8),
                Text('Créatrice de contenu · ${profile.category}'),
                const SizedBox(height: AreneTokens.space8),
                Text(profile.presentation),
              ],
            ),
          ),
        );
    }
  }
}

class _CreatorHeader extends StatelessWidget {
  const _CreatorHeader({required this.profile});

  final CreatorProfile profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 224,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox(
                height: 160,
                width: double.infinity,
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
                  ],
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
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(color: AreneColors.ivory),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 128,
                right: AreneTokens.space16,
                top: 170,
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
                    Text(
                      'Créatrice de contenu · ${profile.category}',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AreneColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${profile.tribeName} · ${_grouped(profile.tribeSupporters)} supporters',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AreneColors.muted),
            ),
          ),
        ),
        const SizedBox(height: AreneTokens.space12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _CreatorStat(value: profile.followers, label: 'Abonnés'),
              _CreatorStat(value: _compact(profile.duelCount), label: 'Duels'),
              _CreatorStat(value: profile.seasons.toString(), label: 'Saisons'),
            ],
          ),
        ),
        const SizedBox(height: AreneTokens.space12),
        _CreatorGlory(profile: profile),
      ],
    );
  }
}

class _CreatorGlory extends StatelessWidget {
  const _CreatorGlory({required this.profile});

  final CreatorProfile profile;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Vitrine de ${profile.name}',
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space16),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: AreneTokens.space12,
        children: [
          for (final trophy
              in profile.trophies.where((item) => item.earned).take(3))
            SizedBox(
              width: 96,
              child: Column(
                children: [
                  GlowImage(
                    image: trophy.image,
                    size: 68,
                    intensite: .6,
                    glowColor: AreneColors.gold,
                    semanticLabel: trophy.name,
                  ),
                  Text(
                    trophy.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: AreneColors.gold),
                  ),
                ],
              ),
            ),
          if (profile.trophies.every((item) => !item.earned))
            Text(
              'Les coupes se gagnent au fil des saisons.',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: AreneColors.muted),
            ),
        ],
      ),
    ),
  );
}

class _CreatorStat extends StatelessWidget {
  const _CreatorStat({required this.value, required this.label});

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

class _CreatorTabs extends StatelessWidget {
  const _CreatorTabs({required this.selected, required this.onSelected});

  final _CreatorTab selected;
  final ValueChanged<_CreatorTab> onSelected;

  static const _labels = {
    _CreatorTab.publications: 'Publications',
    _CreatorTab.duels: 'Duels',
    _CreatorTab.badges: 'Badges',
    _CreatorTab.showcase: 'Vitrine',
    _CreatorTab.about: 'À propos',
  };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final tab in _CreatorTab.values)
            Padding(
              padding: const EdgeInsets.only(right: AreneTokens.space6),
              child: ChoiceChip(
                label: Text(_labels[tab]!),
                selected: selected == tab,
                onSelected: (_) => onSelected(tab),
                selectedColor: AreneColors.action,
                backgroundColor: AreneColors.surface,
                labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected == tab
                      ? AreneColors.ivory
                      : AreneColors.muted,
                ),
                side: BorderSide(
                  color: selected == tab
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
