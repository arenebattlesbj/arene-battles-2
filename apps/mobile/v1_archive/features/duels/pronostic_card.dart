import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_card.dart';
import '../../../core/widgets/arene_bottom_bar.dart';
import '../../../core/widgets/arene_logo.dart';
import '../../../core/widgets/neon_button.dart';
import '../../../core/widgets/vs_badge.dart';
import '../domain/duel.dart';
import 'duel_media.dart';
import 'duel_providers.dart';

class PronosticCard extends StatefulWidget {
  const PronosticCard({super.key, required this.duel, this.fullScreen = false});

  final Duel duel;
  final bool fullScreen;

  @override
  State<PronosticCard> createState() => _PronosticCardState();
}

class _PronosticCardState extends State<PronosticCard> {
  String? _selectedCandidateId;
  bool _recorded = false;

  @override
  Widget build(BuildContext context) {
    if (widget.fullScreen) return _buildFullScreen(context);

    return AreneCard(
      padding: const EdgeInsets.all(AreneTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Qui va gagner ?',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AreneTokens.space8),
          Row(
            children: [
              for (final candidate in widget.duel.candidates)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AreneTokens.space4,
                    ),
                    child: _PronosticCandidate(
                      candidate: candidate,
                      selected: candidate.id == _selectedCandidateId,
                      height: 72,
                      fullScreen: false,
                      onTap: _recorded
                          ? null
                          : () => setState(
                              () => _selectedCandidateId = candidate.id,
                            ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AreneTokens.space8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.bolt, color: AreneColors.gold),
              const SizedBox(width: AreneTokens.space4),
              Text(
                '+20 flair si tu as raison',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
          Text(
            'Jamais d’argent en jeu',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AreneColors.muted),
          ),
          const SizedBox(height: AreneTokens.space8),
          if (_recorded)
            Text(
              'Pronostic enregistré · verdict à ${widget.duel.verdictTime}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: AreneColors.success),
            )
          else if (_selectedCandidateId == null)
            OutlineNeonButton(label: 'Faire mon pronostic', onPressed: null)
          else
            NeonButton(
              label: 'Faire mon pronostic',
              onPressed: () => setState(() => _recorded = true),
            ),
        ],
      ),
    );
  }

  Widget _buildFullScreen(BuildContext context) {
    return Scaffold(
      backgroundColor: AreneColors.night,
      body: SafeArea(
        child: Column(
          children: [
            _PronosticTopBar(duelId: widget.duel.id),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final mediaHeight = constraints.maxHeight * .55;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AreneTokens.space16,
                      AreneTokens.space8,
                      AreneTokens.space16,
                      AreneTokens.space16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Qui va gagner ?',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AreneTokens.space12),
                        SizedBox(
                          height: mediaHeight,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Row(
                                children: [
                                  for (final candidate
                                      in widget.duel.candidates)
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AreneTokens.space4,
                                        ),
                                        child: _PronosticCandidate(
                                          candidate: candidate,
                                          selected:
                                              candidate.id ==
                                              _selectedCandidateId,
                                          height: mediaHeight,
                                          fullScreen: true,
                                          onTap: _recorded
                                              ? null
                                              : () => setState(
                                                  () => _selectedCandidateId =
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
                        const SizedBox(height: AreneTokens.space12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.bolt, color: AreneColors.gold),
                            const SizedBox(width: AreneTokens.space4),
                            Text(
                              '+20 flair si tu as raison',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ],
                        ),
                        Text(
                          'Jamais d’argent en jeu',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: AreneColors.muted),
                        ),
                        const SizedBox(height: AreneTokens.space12),
                        if (_recorded)
                          Text(
                            'Pronostic enregistré · verdict à ${widget.duel.verdictTime}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: AreneColors.success),
                          )
                        else if (_selectedCandidateId == null)
                          OutlineNeonButton(
                            label: 'Faire mon pronostic',
                            onPressed: null,
                          )
                        else
                          NeonButton(
                            label: 'Faire mon pronostic',
                            onPressed: () => setState(() => _recorded = true),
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
        currentIndex: 1,
        onDestinationSelected: (index) => context.go(switch (index) {
          0 => '/accueil',
          1 => '/duels',
          2 => '/defis',
          _ => '/profil',
        }),
        onPublish: () => context.push('/publier'),
      ),
    );
  }
}

class _PronosticCandidate extends StatelessWidget {
  const _PronosticCandidate({
    required this.candidate,
    required this.selected,
    required this.height,
    required this.fullScreen,
    required this.onTap,
  });

  final DuelCandidate candidate;
  final bool selected;
  final double height;
  final bool fullScreen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = candidate.camp == DuelCamp.a
        ? AreneColors.campA
        : AreneColors.campB;
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: candidate.name,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AreneTokens.motionFast,
          padding: const EdgeInsets.all(AreneTokens.space4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
            border: Border.all(
              color: selected ? color : AreneColors.line,
              width: selected ? AreneTokens.space2 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: .4),
                      blurRadius: AreneTokens.space8,
                    ),
                  ]
                : null,
          ),
          child: fullScreen
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DuelMedia(
                        initial: candidate.initial,
                        camp: candidate.camp,
                        height: height,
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
                            stops: [0.48, 0.68, 1],
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            bottom: AreneTokens.space12,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                candidate.name,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                candidate.camp == DuelCamp.a
                                    ? 'Camp Orange'
                                    : 'Camp Bleu',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: color),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    DuelMedia(
                      initial: candidate.initial,
                      camp: candidate.camp,
                      height: height,
                    ),
                    const SizedBox(height: AreneTokens.space4),
                    Text(
                      candidate.name,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      candidate.camp == DuelCamp.a
                          ? 'Camp Orange'
                          : 'Camp Bleu',
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: color),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class PronosticPage extends ConsumerWidget {
  const PronosticPage({super.key, required this.duelId});

  final String duelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duels = ref.watch(duelsProvider);
    return duels.when(
      loading: () => const Scaffold(
        backgroundColor: AreneColors.night,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Scaffold(
        backgroundColor: AreneColors.night,
        body: Center(
          child: Text(
            'Impossible de charger ce pronostic : $error',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AreneColors.error),
          ),
        ),
      ),
      data: (items) {
        final duel = items.where((item) => item.id == duelId).firstOrNull;
        if (duel == null) {
          return const Scaffold(
            backgroundColor: AreneColors.night,
            body: Center(child: Text('Ce duel est introuvable.')),
          );
        }
        return PronosticCard(duel: duel, fullScreen: true);
      },
    );
  }
}

class _PronosticTopBar extends StatelessWidget {
  const _PronosticTopBar({required this.duelId});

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
                context.canPop() ? context.pop() : context.go('/duel/$duelId'),
            icon: const Icon(Icons.arrow_back),
          ),
          const AreneLogo(size: AreneTokens.logoSize),
          const Spacer(),
          const SizedBox(width: AreneTokens.iconSize * 2),
        ],
      ),
    );
  }
}
