import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/arene_images.dart';
import '../../../core/design/arene_text.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_logo.dart';
import '../../../core/widgets/glow_image.dart';
import '../domain/verdict.dart';
import 'verdict_providers.dart';

class VerdictHourPage extends ConsumerWidget {
  const VerdictHourPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verdicts = ref.watch(dayVerdictsProvider);
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        backgroundColor: AreneColors.night,
        leading: IconButton(
          tooltip: 'Retour',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const AreneLogo(),
        centerTitle: true,
        actions: [
          PopupMenuButton<void>(
            tooltip: 'Options',
            icon: const Icon(Icons.more_vert),
            itemBuilder: (_) => const [
              PopupMenuItem<void>(
                enabled: false,
                child: Text('Heure du Verdict'),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: verdicts.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) =>
              _LoadError(onRetry: () => ref.invalidate(dayVerdictsProvider)),
          data: (items) => _VerdictList(verdicts: items),
        ),
      ),
    );
  }
}

class _VerdictList extends StatelessWidget {
  const _VerdictList({required this.verdicts});

  final List<Verdict> verdicts;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AreneTokens.space12,
            AreneTokens.space12,
            AreneTokens.space12,
            AreneTokens.space8,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 0,
              vertical: AreneTokens.space16,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AreneColors.actionDeep,
                  AreneColors.action,
                  AreneColors.abyss,
                ],
              ),
              borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
              border: Border.all(color: AreneColors.gold.withValues(alpha: .6)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: OverflowBox(
                    minWidth: 112,
                    maxWidth: 112,
                    minHeight: 112,
                    maxHeight: 112,
                    child: GlowImage(
                      image: AreneImages.coupes.heureDuVerdict,
                      size: 96,
                      glowColor: AreneColors.gold,
                      semanticLabel: 'Trophée de l’Heure du Verdict',
                    ),
                  ),
                ),
                const SizedBox(width: AreneTokens.space8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'L’Heure du Verdict',
                        maxLines: 1,
                        style: AreneText.momentBanner,
                      ),
                      const SizedBox(height: AreneTokens.space4),
                      Text(
                        'Tous les duels du jour révélés\n21 h',
                        style: AreneText.bodyMedium.copyWith(
                          color: AreneColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AreneTokens.space16,
            AreneTokens.space8,
            AreneTokens.space16,
            AreneTokens.space8,
          ),
          child: Text('Mes duels du jour', style: AreneText.titleLarge),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: AreneTokens.space16,
            ),
            itemCount: verdicts.length + 1,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AreneTokens.space8),
            itemBuilder: (context, index) {
              if (index == verdicts.length) {
                if (verdicts.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AreneTokens.space8,
                  ),
                  child: Text(
                    'Tu avais vu juste 2 fois sur 3 · +40 flair',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: AreneColors.gold),
                  ),
                );
              }
              return _VerdictRow(verdict: verdicts[index]);
            },
          ),
        ),
      ],
    );
  }
}

class _VerdictRow extends StatelessWidget {
  const _VerdictRow({required this.verdict});

  final Verdict verdict;

  @override
  Widget build(BuildContext context) {
    final campColor = verdict.winnerCamp == verdict.duel.campA.camp
        ? AreneColors.campA
        : AreneColors.campB;
    return Material(
      color: AreneColors.surface,
      borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
        onTap: () => context.push('/ceremonie/${verdict.duel.id}'),
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AreneTokens.space12,
            ),
            child: Row(
              children: [
                Container(
                  width: AreneTokens.space4,
                  height: 48,
                  decoration: BoxDecoration(
                    color: campColor,
                    borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                  ),
                ),
                const SizedBox(width: AreneTokens.space8),
                CircleAvatar(
                  radius: 20,
                  backgroundColor: campColor.withValues(alpha: .24),
                  child: Text(
                    verdict.winner.initial,
                    style: AreneText.labelLarge.copyWith(color: campColor),
                  ),
                ),
                const SizedBox(width: AreneTokens.space8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        verdict.duel.category,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: AreneColors.muted),
                      ),
                      Text(
                        '${verdict.duel.campA.name} · '
                        '${verdict.duel.campB.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AreneTokens.space12,
                    vertical: AreneTokens.space8,
                  ),
                  decoration: BoxDecoration(
                    color: campColor,
                    borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                  ),
                  child: Text(
                    verdict.winner.name,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AreneColors.abyss,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AreneTokens.space4),
                const Icon(Icons.chevron_right, color: AreneColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Impossible de charger les verdicts.',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AreneColors.error),
          ),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}
