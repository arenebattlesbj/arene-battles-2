import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/arene_images.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_logo.dart';
import '../../../core/widgets/glow_image.dart';
import '../../duels/data/feed_repository.dart';
import '../../duels/duels.dart';
import '../../duels/presentation/feed_controller.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  var _selectedTab = 0;
  final _scrollController = ScrollController();
  Timer? _newContentTimer;

  @override
  void initState() {
    super.initState();
    _newContentTimer = Timer.periodic(
      const Duration(seconds: 45),
      (_) => ref.read(feedControllerProvider).notifyNewContent(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(feedControllerProvider).initialize());
    });
  }

  @override
  void dispose() {
    _newContentTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(feedControllerProvider);
    final state = controller.state;
    return Scaffold(
      backgroundColor: AreneColors.night,
      body: SafeArea(
        child: Column(
          children: [
            if (state.hasNewContent) _NewContentPill(onTap: _showNewContent),
            Expanded(
              child: RefreshIndicator(
                color: AreneColors.action,
                backgroundColor: AreneColors.surface,
                onRefresh: controller.refresh,
                child: ListView.builder(
                  key: const ValueKey('home-feed'),
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AreneTokens.space12,
                    AreneTokens.space8,
                    AreneTokens.space12,
                    AreneTokens.space24,
                  ),
                  itemCount:
                      (1 +
                              state.items.length +
                              (state.error != null || state.hasMore ? 1 : 0))
                          .toInt(),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Column(
                        children: [
                          _HomeHeader(),
                          const SizedBox(height: AreneTokens.space8),
                          const _VerdictBanner(),
                          const SizedBox(height: AreneTokens.space12),
                          _HomeTabs(
                            selectedIndex: _selectedTab,
                            onSelected: (value) => setState(() {
                              _selectedTab = value;
                            }),
                          ),
                          const SizedBox(height: AreneTokens.space12),
                          const _LiveBanner(),
                        ],
                      );
                    }

                    final feedIndex = index - 1;
                    if (feedIndex < state.items.length) {
                      if (state.items.length - feedIndex <= 3 &&
                          state.hasMore &&
                          !state.isLoading &&
                          state.error == null) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            unawaited(
                              ref.read(feedControllerProvider).loadNext(),
                            );
                          }
                        });
                      }
                      return Padding(
                        padding: const EdgeInsets.only(
                          top: AreneTokens.space12,
                        ),
                        child: _HomeFeedCard(
                          key: ValueKey(
                            'feed-entry-${state.items[feedIndex].id}',
                          ),
                          entry: state.items[feedIndex],
                        ),
                      );
                    }
                    if (state.error != null) {
                      return _FeedRetryCard(
                        message: 'Impossible de charger la suite',
                        onRetry: state.items.isEmpty
                            ? controller.initialize
                            : controller.loadNext,
                      );
                    }
                    return state.isLoading
                        ? const Padding(
                            padding: EdgeInsets.all(AreneTokens.space16),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showNewContent() async {
    final controller = ref.read(feedControllerProvider);
    await controller.refresh();
    if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        0,
        duration: AreneTokens.motionStandard,
        curve: Curves.easeOut,
      );
    }
  }
}

class _HomeFeedCard extends ConsumerWidget {
  const _HomeFeedCard({super.key, required this.entry});

  final FeedEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (entry.type) {
    FeedItemType.duel => _duelCard(sponsored: false),
    FeedItemType.sponsorise => _duelCard(sponsored: true),
    FeedItemType.publication || FeedItemType.pronostic => _duelCard(
      sponsored: false,
    ),
    FeedItemType.defiFlash || FeedItemType.choisisTonCamp => _SimpleFeedCard(
      icon: Icons.emoji_events_outlined,
      title: 'Tournoi à élimination',
      description: entry.title ?? 'Suis le tableau et vote pour ton favori.',
      action: 'Voir',
    ),
    FeedItemType.createursADecouvrir => _CreatorCarousel(
      creators: entry.creatorNames,
    ),
    FeedItemType.live => const _LiveBanner(),
    FeedItemType.ceremony => _SimpleFeedCard(
      icon: Icons.emoji_events_outlined,
      title: 'Cérémonie du verdict',
      description: entry.title ?? 'Le verdict officiel à 21 h.',
      action: 'Voir',
    ),
  };

  Widget _duelCard({required bool sponsored}) {
    final duel = entry.duel;
    if (duel == null) {
      return const _MissingFeedContent(message: 'Duel indisponible.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sponsored) const _SponsorLabel(),
        DuelCard(duel: duel, compact: true),
      ],
    );
  }
}

class _SponsorLabel extends StatelessWidget {
  const _SponsorLabel();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: AreneTokens.space6),
    padding: const EdgeInsets.symmetric(
      horizontal: AreneTokens.space8,
      vertical: AreneTokens.space6,
    ),
    decoration: BoxDecoration(
      color: AreneColors.surface,
      borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
      border: Border.all(color: AreneColors.line),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.campaign_outlined,
          size: AreneTokens.iconSize,
          color: AreneColors.muted,
        ),
        const SizedBox(width: AreneTokens.space6),
        Expanded(
          child: Text(
            'Défi présenté par VOTRE MARQUE',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        Text(
          'Sponsorisé',
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: AreneColors.muted),
        ),
      ],
    ),
  );
}

class _SimpleFeedCard extends StatelessWidget {
  const _SimpleFeedCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final String action;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AreneTokens.space12),
    decoration: BoxDecoration(
      color: AreneColors.surface,
      borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
      border: Border.all(color: AreneColors.line),
    ),
    child: Row(
      children: [
        Icon(icon, color: AreneColors.action, size: AreneTokens.iconSize),
        const SizedBox(width: AreneTokens.space8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              Text(
                description,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: AreneColors.muted),
              ),
            ],
          ),
        ),
        Text(
          action,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: AreneColors.action),
        ),
      ],
    ),
  );
}

class _CreatorCarousel extends StatelessWidget {
  const _CreatorCarousel({required this.creators});

  final List<String> creators;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AreneTokens.space12),
    decoration: BoxDecoration(
      color: AreneColors.surface,
      borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
      border: Border.all(color: AreneColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Créateurs à découvrir',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AreneTokens.space8),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: creators.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: AreneTokens.space8),
            itemBuilder: (context, index) {
              final creator = creators[index];
              return SizedBox(
                width: 76,
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: AreneTokens.space32,
                      backgroundColor: index.isEven
                          ? AreneColors.campA
                          : AreneColors.campB,
                      child: Text(creator.characters.first),
                    ),
                    const SizedBox(height: AreneTokens.space4),
                    Text(
                      creator,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    Text(
                      index < 3 ? 'À suivre' : 'Nouveau',
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: AreneColors.muted),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _NewContentPill extends StatelessWidget {
  const _NewContentPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AreneTokens.space8),
    child: Center(
      child: TextButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.arrow_upward, size: AreneTokens.iconSize),
        label: const Text('Nouveaux duels'),
        style: TextButton.styleFrom(
          foregroundColor: AreneColors.ivory,
          backgroundColor: AreneColors.action,
          shape: const StadiumBorder(),
        ),
      ),
    ),
  );
}

class _FeedRetryCard extends StatelessWidget {
  const _FeedRetryCard({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: AreneTokens.space12),
    padding: const EdgeInsets.all(AreneTokens.space12),
    decoration: BoxDecoration(
      color: AreneColors.surface,
      borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
      border: Border.all(color: AreneColors.line),
    ),
    child: Column(
      children: [
        Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AreneColors.error),
        ),
        TextButton(onPressed: onRetry, child: const Text('Réessayer')),
      ],
    ),
  );
}

class _MissingFeedContent extends StatelessWidget {
  const _MissingFeedContent({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    style: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: AreneColors.error),
  );
}

class _HomeHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: AreneLogo(size: AreneTokens.logoSize)),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () => context.push('/notifications'),
          icon: const Icon(Icons.notifications_none),
        ),
      ],
    );
  }
}

class _HomeTabs extends StatelessWidget {
  const _HomeTabs({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const labels = ['Pour toi', 'Tendances', 'Suivis'];
    return Row(
      children: [
        for (var index = 0; index < labels.length; index++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AreneTokens.space2,
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                onTap: () => onSelected(index),
                child: AnimatedContainer(
                  duration: AreneTokens.motionFast,
                  padding: const EdgeInsets.symmetric(
                    vertical: AreneTokens.space8,
                  ),
                  decoration: BoxDecoration(
                    color: index == selectedIndex
                        ? AreneColors.action
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                  ),
                  child: Text(
                    labels[index],
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: index == selectedIndex
                          ? AreneColors.ivory
                          : AreneColors.muted,
                      fontWeight: index == selectedIndex
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _VerdictBanner extends StatelessWidget {
  const _VerdictBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AreneTokens.space12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AreneColors.actionDeep,
            AreneColors.action,
            AreneColors.abyss,
          ],
        ),
        borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
        border: Border.all(color: AreneColors.action.withValues(alpha: .64)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'L’Heure du Verdict',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  'Résultats officiels à 21 h',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                TextButton(
                  onPressed: () => context.push('/verdict'),
                  style: TextButton.styleFrom(
                    foregroundColor: AreneColors.ivory,
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Voir les détails'),
                ),
              ],
            ),
          ),
          const SizedBox(width: AreneTokens.space8),
          GlowImage(
            image: AreneImages.coupes.heureDuVerdict,
            size: 88,
            glowColor: AreneColors.gold,
            intensite: .9,
            semanticLabel: 'Trophée de l’Heure du Verdict',
          ),
        ],
      ),
    );
  }
}

class _LiveBanner extends StatelessWidget {
  const _LiveBanner();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AreneColors.surface,
      borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
        onTap: () => context.push('/direct/1'),
        child: Container(
          padding: const EdgeInsets.all(AreneTokens.space12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
            border: Border.all(color: AreneColors.line),
          ),
          child: Row(
            children: [
              Container(
                width: AreneTokens.space8,
                height: AreneTokens.space8,
                decoration: const BoxDecoration(
                  color: AreneColors.error,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AreneTokens.space8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grand direct',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      'Zenith · Nova',
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: AreneColors.muted),
                    ),
                  ],
                ),
              ),
              Text(
                'Rejoindre',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AreneColors.action,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AreneTokens.space4),
              const Icon(
                Icons.arrow_forward_ios,
                color: AreneColors.action,
                size: AreneTokens.space16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
