import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/arene_images.dart';
import '../../../core/design/arene_text.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_logo.dart';
import '../../../core/widgets/glow_image.dart';
import '../../duels/domain/duel.dart';
import '../../duels/presentation/duel_media.dart';
import '../domain/verdict.dart';
import 'verdict_providers.dart';

class DecisiveVoicePage extends ConsumerWidget {
  const DecisiveVoicePage({super.key, required this.duelId});

  final String duelId;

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
              PopupMenuItem<void>(enabled: false, child: Text('Voix décisive')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: verdicts.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Text(
              'Impossible de charger ta voix décisive.',
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AreneColors.error),
            ),
          ),
          data: (items) {
            final matches = items.where((item) => item.duel.id == duelId);
            if (matches.isEmpty) {
              return const Center(child: Text('Ce verdict est introuvable.'));
            }
            return _DecisiveVoiceContent(verdict: matches.first);
          },
        ),
      ),
    );
  }
}

class _DecisiveVoiceContent extends StatelessWidget {
  const _DecisiveVoiceContent({required this.verdict});

  final Verdict verdict;

  @override
  Widget build(BuildContext context) {
    final winner = verdict.winner;
    final campColor = winner.camp == DuelCamp.a
        ? AreneColors.campA
        : AreneColors.campB;
    final mediaHeight = MediaQuery.sizeOf(context).height * .4;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AreneTokens.space16,
          AreneTokens.space12,
          AreneTokens.space16,
          AreneTokens.space24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: GlowImage(
                image: AreneImages.cadeaux.couronne,
                size: 72,
                glowColor: AreneColors.gold,
                intensite: .9,
                semanticLabel: 'Couronne dorée',
              ),
            ),
            const SizedBox(height: AreneTokens.space8),
            Center(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: winner.name,
                      style: TextStyle(color: campColor),
                    ),
                    const TextSpan(text: ' gagne'),
                  ],
                ),
                style: AreneText.decisiveWinner.copyWith(
                  color: AreneColors.ivory,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AreneTokens.space4),
            Text(
              'avec ${verdict.voteMargin} voix d’avance !',
              textAlign: TextAlign.center,
              style: AreneText.decisiveMargin.copyWith(
                color: AreneColors.ivory,
              ),
            ),
            Text(
              'Ta voix a tenu.',
              textAlign: TextAlign.center,
              style: AreneText.titleMedium.copyWith(color: AreneColors.gold),
            ),
            const SizedBox(height: AreneTokens.space16),
            SizedBox(
              height: mediaHeight,
              width: double.infinity,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
                    child: DuelMedia(
                      initial: winner.initial,
                      camp: winner.camp,
                      height: mediaHeight,
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          AreneTokens.radiusCard,
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            campColor.withValues(alpha: .08),
                            AreneColors.abyss.withValues(alpha: .82),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: AreneTokens.space16,
                    right: AreneTokens.space16,
                    bottom: AreneTokens.space16,
                    child: Text(
                      '${winner.name} · '
                      '${winner.camp == DuelCamp.a ? 'Camp Orange' : 'Camp Bleu'}',
                      textAlign: TextAlign.center,
                      style: AreneText.labelLarge.copyWith(
                        color: AreneColors.ivory,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AreneTokens.space12),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AreneTokens.space12,
                  vertical: AreneTokens.space4,
                ),
                decoration: BoxDecoration(
                  color: AreneColors.gold,
                  borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GlowImage(
                      image: AreneImages.badges.votantVoixDecisive,
                      size: 28,
                      glowColor: AreneColors.gold,
                      intensite: .55,
                      semanticLabel: 'Badge Voix décisive',
                    ),
                    const SizedBox(width: AreneTokens.space4),
                    Text(
                      'Voix décisive',
                      style: AreneText.labelLarge.copyWith(
                        color: AreneColors.abyss,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AreneTokens.space16),
            _ShareButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Le partage arrive bientôt')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareButton extends StatelessWidget {
  const _ShareButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AreneColors.success,
        borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
        boxShadow: [
          BoxShadow(
            color: AreneColors.success.withValues(alpha: .3),
            blurRadius: AreneTokens.buttonGlowBlur,
          ),
        ],
      ),
      child: SizedBox(
        height: AreneTokens.buttonHeight,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.share, color: AreneColors.abyss),
                const SizedBox(width: AreneTokens.space8),
                Text(
                  'Partager sur WhatsApp',
                  style: AreneText.labelLarge.copyWith(
                    color: AreneColors.abyss,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
