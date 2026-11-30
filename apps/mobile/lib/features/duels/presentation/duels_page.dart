import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/season_subtabs.dart';
import 'duel_card.dart';
import 'duel_providers.dart';

class DuelsPage extends ConsumerWidget {
  const DuelsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duels = ref.watch(duelsProvider);
    return Scaffold(
      backgroundColor: AreneColors.night,
      body: SafeArea(
        child: duels.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Text(
              'Impossible de charger les duels. Réessaie.',
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AreneColors.error),
            ),
          ),
          data: (items) => ListView(
            padding: const EdgeInsets.all(AreneTokens.space12),
            children: [
              const SeasonSubtabs(selected: 'En cours'),
              Padding(
                padding: const EdgeInsets.only(bottom: AreneTokens.space12),
                child: Text(
                  'Duels en cours',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              for (final duel in items) ...[
                DuelCard(duel: duel, compact: true),
                const SizedBox(height: AreneTokens.space12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
