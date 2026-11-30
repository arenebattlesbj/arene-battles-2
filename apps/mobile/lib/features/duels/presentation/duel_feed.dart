import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../data/feed_repository.dart';
import 'duel_card.dart';
import 'feed_controller.dart';

class DuelFeedScreen extends ConsumerStatefulWidget {
  const DuelFeedScreen({super.key, required this.initialDuelId});

  final String initialDuelId;

  @override
  ConsumerState<DuelFeedScreen> createState() => _DuelFeedScreenState();
}

class _DuelFeedScreenState extends ConsumerState<DuelFeedScreen> {
  late final PageController _pageController = PageController();
  Timer? _newContentTimer;
  var _activePage = 0;
  var _positionedAtInitialDuel = false;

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
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(feedControllerProvider);
    final state = controller.state;
    if (state.items.isNotEmpty && !_positionedAtInitialDuel) {
      final index = state.items.indexWhere(
        (item) => item.duel?.id == widget.initialDuelId,
      );
      if (index >= 0) {
        _activePage = index;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pageController.hasClients) {
            _pageController.jumpToPage(index);
          }
        });
      }
      _positionedAtInitialDuel = true;
    }

    final canShowRetry = state.error != null;
    final itemCount =
        state.items.length + (canShowRetry || state.hasMore ? 1 : 0);
    return Scaffold(
      backgroundColor: AreneColors.night,
      body: SafeArea(
        child: state.items.isEmpty && state.error != null
            ? _FeedFailure(
                onRetry: controller.initialize,
                message: 'Impossible de charger la suite',
              )
            : state.items.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : Stack(
                children: [
                  RefreshIndicator(
                    color: AreneColors.action,
                    backgroundColor: AreneColors.surface,
                    onRefresh: _refresh,
                    child: PageView.builder(
                      key: const ValueKey('duel-feed'),
                      controller: _pageController,
                      scrollDirection: Axis.vertical,
                      allowImplicitScrolling: true,
                      scrollCacheExtent: const ScrollCacheExtent.viewport(2),
                      itemCount: itemCount,
                      onPageChanged: _onPageChanged,
                      itemBuilder: (context, index) {
                        if (index >= state.items.length) {
                          return state.error != null
                              ? _FeedFailure(
                                  onRetry: controller.loadNext,
                                  message: 'Impossible de charger la suite',
                                )
                              : const Center(
                                  child: CircularProgressIndicator(),
                                );
                        }
                        if (state.items.length - index <= 3 &&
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
                        return _fullScreenEntry(
                          state.items[index],
                          isActive: index == _activePage,
                        );
                      },
                    ),
                  ),
                  if (state.hasNewContent)
                    Positioned(
                      top: AreneTokens.space12,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: TextButton.icon(
                          key: const ValueKey('new-duels-pill'),
                          onPressed: _showNewContent,
                          icon: const Icon(
                            Icons.arrow_upward,
                            size: AreneTokens.iconSize,
                          ),
                          label: const Text('Nouveaux duels'),
                          style: TextButton.styleFrom(
                            foregroundColor: AreneColors.ivory,
                            backgroundColor: AreneColors.action,
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  void _onPageChanged(int index) {
    setState(() => _activePage = index);
    final controller = ref.read(feedControllerProvider);
    final remaining = controller.state.items.length - index;
    if (remaining <= 3 && controller.state.hasMore) {
      unawaited(controller.loadNext());
    }
  }

  Future<void> _refresh() async {
    await ref.read(feedControllerProvider).refresh();
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
      setState(() => _activePage = 0);
    }
  }

  Future<void> _showNewContent() async {
    await _refresh();
    _positionedAtInitialDuel = true;
  }

  Widget _fullScreenEntry(FeedEntry entry, {required bool isActive}) {
    final duel = entry.duel;
    return switch (entry.type) {
      FeedItemType.duel ||
      FeedItemType.sponsorise when duel != null => DuelScreen(
        key: ValueKey('active-duel-${duel.id}'),
        duel: duel,
        isActive: isActive,
        sponsored: entry.type == FeedItemType.sponsorise,
      ),
      FeedItemType.pronostic ||
      FeedItemType.publication => _FeedFullScreenMessage(
        entry: entry,
        isActive: isActive,
      ),
      FeedItemType.defiFlash ||
      FeedItemType.choisisTonCamp ||
      FeedItemType.createursADecouvrir ||
      FeedItemType.live ||
      FeedItemType.ceremony ||
      FeedItemType.duel ||
      FeedItemType.sponsorise => _FeedFullScreenMessage(
        entry: entry,
        isActive: isActive,
      ),
      FeedItemType.pronostic => _FeedFullScreenMessage(
        entry: entry,
        isActive: isActive,
      ),
    };
  }
}

class _FeedFailure extends StatelessWidget {
  const _FeedFailure({required this.onRetry, required this.message});

  final Future<void> Function() onRetry;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, style: Theme.of(context).textTheme.bodyMedium),
        TextButton(onPressed: onRetry, child: const Text('Réessayer')),
      ],
    ),
  );
}

class _FeedFullScreenMessage extends StatelessWidget {
  const _FeedFullScreenMessage({required this.entry, required this.isActive});

  final FeedEntry entry;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final title = switch (entry.type) {
      FeedItemType.publication => entry.title ?? 'Publication',
      FeedItemType.defiFlash => 'Défi flash',
      FeedItemType.choisisTonCamp => 'Choisis ton camp',
      FeedItemType.createursADecouvrir => 'Créateurs à découvrir',
      FeedItemType.live => 'Grand direct',
      FeedItemType.ceremony => 'Cérémonie du verdict',
      _ => 'Contenu indisponible',
    };
    return TickerMode(
      enabled: isActive,
      child: Scaffold(
        backgroundColor: AreneColors.night,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AreneTokens.space16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  if (entry.description case final description?) ...[
                    const SizedBox(height: AreneTokens.space8),
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                  if (entry.creatorNames.isNotEmpty) ...[
                    const SizedBox(height: AreneTokens.space12),
                    SizedBox(
                      height: 100,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final name in entry.creatorNames)
                            Padding(
                              padding: const EdgeInsets.all(AreneTokens.space8),
                              child: Chip(label: Text(name)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
