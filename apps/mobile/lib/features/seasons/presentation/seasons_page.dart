import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/arene_images.dart';
import '../../../core/design/tokens.dart';
import '../../../core/format/nombres.dart';
import '../../../core/network/arene_api_client.dart';
import '../../../core/widgets/arene_card.dart';
import '../../../core/widgets/glow_image.dart';
import '../../../core/widgets/season_subtabs.dart';
import '../data/api_season_repository.dart';
import '../data/fake_season_repository.dart';
import '../domain/season.dart';

class SeasonPage extends StatelessWidget {
  const SeasonPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AreneColors.night,
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AreneTokens.space12),
        children: [
          const SeasonSubtabs(selected: 'Saison'),
          const _SeasonTitlePill(),
          const SizedBox(height: AreneTokens.space4),
          Text(
            'Présentée par VOTRE MARQUE',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AreneColors.muted),
          ),
          const SizedBox(height: AreneTokens.space12),
          const _SeasonWeekCard(),
          const SizedBox(height: AreneTokens.space16),
          const _Bracket(),
          const SizedBox(height: AreneTokens.space8),
          const _MatchSchedule(),
          const SizedBox(height: AreneTokens.space16),
          Text(
            'Classement des tribus',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AreneTokens.space4),
          Text(
            'La participation compte, pas seulement les dépenses.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AreneColors.muted),
          ),
          const SizedBox(height: AreneTokens.space8),
          for (final tribe in sortSeasonTribes(FakeSeasonRepository.tribes))
            Padding(
              padding: const EdgeInsets.only(bottom: AreneTokens.space6),
              child: _TribeRow(tribe: tribe),
            ),
          const SizedBox(height: AreneTokens.space12),
          const _PreviousSeasonCard(),
        ],
      ),
    ),
  );
}

class _MatchSchedule extends StatelessWidget {
  const _MatchSchedule();

  @override
  Widget build(BuildContext context) => AreneCard(
    padding: const EdgeInsets.symmetric(
      horizontal: AreneTokens.space8,
      vertical: AreneTokens.space4,
    ),
    child: Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.circle, size: 8, color: AreneColors.error),
                  SizedBox(width: AreneTokens.space4),
                  Expanded(
                    child: Text(
                      'En direct · Nova contre Kenza',
                      style: TextStyle(
                        color: AreneColors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                'Prochain match · Samedi 20 h',
                style: TextStyle(color: AreneColors.muted),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Rappel programmé.'))),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: AreneColors.action,
          ),
          child: const Text('Me le rappeler'),
        ),
      ],
    ),
  );
}

class _SeasonTitlePill extends StatelessWidget {
  const _SeasonTitlePill();

  @override
  Widget build(BuildContext context) {
    if (!AreneApiConfig.isConfigured) {
      return const _SeasonTitlePillView(
        title: 'Saison 1 · Les Voix de Cotonou',
      );
    }
    return Consumer(
      builder: (context, ref, _) {
        final remote = ref.watch(activeRemoteTournamentProvider).valueOrNull;
        return _SeasonTitlePillView(
          title: remote?.title ?? 'Saison 1 · Les Voix de Cotonou',
        );
      },
    );
  }
}

class _SeasonTitlePillView extends StatelessWidget {
  const _SeasonTitlePillView({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AreneTokens.space12,
      vertical: AreneTokens.space8,
    ),
    decoration: BoxDecoration(
      color: AreneColors.surface,
      borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
      border: Border.all(color: AreneColors.campB, width: 1.4),
      boxShadow: [
        BoxShadow(
          color: AreneColors.campB.withValues(alpha: .32),
          blurRadius: 10,
        ),
      ],
    ),
    child: Text(
      title,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

class _SeasonRankingBanner extends StatelessWidget {
  const _SeasonRankingBanner();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AreneTokens.space8,
      vertical: AreneTokens.space6,
    ),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
      border: Border.all(color: AreneColors.campB, width: 1.2),
      gradient: const LinearGradient(
        colors: [AreneColors.raised, AreneColors.surface, AreneColors.abyss],
      ),
      boxShadow: [
        BoxShadow(
          color: AreneColors.campB.withValues(alpha: .24),
          blurRadius: 10,
        ),
      ],
    ),
    child: Row(
      children: [
        Image.asset(
          AreneImages.coupes.championSaison,
          width: 64,
          height: 64,
          fit: BoxFit.contain,
          semanticLabel: 'Trophée doré de la saison',
        ),
        const SizedBox(width: AreneTokens.space8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saison 1 · Les Voix de Cotonou',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AreneTokens.space4),
              Text(
                '1 avr. – 30 juin 2025',
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: AreneColors.muted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SeasonWeekCard extends StatelessWidget {
  const _SeasonWeekCard();

  @override
  Widget build(BuildContext context) {
    if (!AreneApiConfig.isConfigured) {
      return const _SeasonWeekCardView(
        subtitle: 'Semaine 2 sur 8 · Tableau officiel',
        prizeFcfa: 150000,
        slotsLabel: '8 / 4 / 2',
      );
    }
    return Consumer(
      builder: (context, ref, _) {
        final remote = ref.watch(activeRemoteTournamentProvider).valueOrNull;
        return _SeasonWeekCardView(
          subtitle: remote != null
              ? '${remote.category} · Tableau officiel'
              : 'Semaine 2 sur 8 · Tableau officiel',
          prizeFcfa: remote?.prizePoolFcfa ?? 150000,
          slotsLabel: remote?.slotsCount == 16 ? '16 / 8 / 4 / 2' : '8 / 4 / 2',
        );
      },
    );
  }
}

class _SeasonWeekCardView extends StatelessWidget {
  const _SeasonWeekCardView({
    required this.subtitle,
    required this.prizeFcfa,
    required this.slotsLabel,
  });

  final String subtitle;
  final int prizeFcfa;
  final String slotsLabel;

  @override
  Widget build(BuildContext context) => AreneCard(
    child: Row(
      children: [
        const Icon(Icons.emoji_events_outlined, color: AreneColors.gold),
        const SizedBox(width: AreneTokens.space8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(subtitle, style: Theme.of(context).textTheme.titleSmall),
              Text(
                'Cagnotte en jeu : ${formatNumber(prizeFcfa)} FCFA · Vote gratuit',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AreneColors.gold,
                ),
              ),
            ],
          ),
        ),
        Text(
          slotsLabel,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: AreneColors.muted),
        ),
      ],
    ),
  );
}

class _Bracket extends StatelessWidget {
  const _Bracket();

  @override
  Widget build(BuildContext context) {
    final quarterFinalists = FakeSeasonRepository.quarterFinals
        .expand((match) => [match.creatorA, match.creatorB])
        .toList();
    final semifinalists = FakeSeasonRepository.semifinals
        .expand((match) => [match.creatorA, match.creatorB])
        .toList();
    final finalists = [
      FakeSeasonRepository.semifinals[0].creatorA,
      FakeSeasonRepository.semifinals[1].creatorA,
    ];
    final width = MediaQuery.sizeOf(context).width - AreneTokens.space24;
    return Container(
      height: 360,
      decoration: BoxDecoration(
        color: AreneColors.surface,
        borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
        border: Border.all(color: AreneColors.line),
      ),
      child: CustomPaint(
        painter: _BracketLinesPainter(),
        child: SizedBox(
          width: width,
          child: Stack(
            children: [
              for (var index = 0; index < quarterFinalists.length; index++)
                _BracketNode(
                  creator: quarterFinalists[index],
                  centerX: (index + .5) / 8,
                  centerY: .10,
                  size: 42,
                ),
              for (var index = 0; index < semifinalists.length; index++)
                _BracketNode(
                  creator: semifinalists[index],
                  centerX: (index + .5) / 4,
                  centerY: .36,
                  size: 44,
                  hasWon: index.isEven,
                ),
              for (var index = 0; index < finalists.length; index++)
                _BracketNode(
                  creator: finalists[index],
                  centerX: (index + .5) / 2,
                  centerY: .65,
                  size: 48,
                ),
              Positioned(
                left: width / 2 - 44,
                top: 276,
                child: GlowImage(
                  image: AreneImages.coupes.championSaison,
                  size: 72,
                  glowColor: AreneColors.gold,
                  intensite: .75,
                  animations: const {
                    GlowImageAnimation.respire,
                    GlowImageAnimation.reflet,
                  },
                  semanticLabel: 'Coupe dorée du champion de saison',
                ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 4,
                child: Text(
                  'Finale · Champion de saison',
                  textAlign: TextAlign.center,
                  style: TextStyle(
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
  }
}

class _BracketNode extends StatelessWidget {
  const _BracketNode({
    required this.creator,
    required this.centerX,
    required this.centerY,
    required this.size,
    this.hasWon = false,
  });

  final SeasonCreator creator;
  final double centerX;
  final double centerY;
  final double size;
  final bool hasWon;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width - AreneTokens.space24;
    final isLive = creator.name == 'Nova';
    return Positioned(
      left: width * centerX - size / 2,
      top: 360 * centerY - size / 2,
      child: Tooltip(
        message: creator.name,
        child: Semantics(
          label: '${creator.name}${hasWon ? ', vainqueur' : ''}',
          child: GestureDetector(
            onTap: () => context.push(isLive ? '/direct/1' : '/duels'),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AreneColors.raised,
                border: Border.all(
                  color: isLive ? AreneColors.error : AreneColors.campB,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AreneColors.campB.withValues(alpha: .65),
                    blurRadius: 9,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    creator.name.substring(0, 1),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AreneColors.ivory,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (hasWon)
                    const Positioned(
                      right: -3,
                      bottom: -3,
                      child: Icon(
                        Icons.emoji_events,
                        size: 16,
                        color: AreneColors.ivory,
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

class _BracketLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AreneColors.campB
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    final lineCore = Paint()
      ..color = AreneColors.campB.withValues(alpha: .9)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final paths = <Path>[];
    _connectRows(paths, size.width, 8, 4, 57, 108);
    _connectRows(paths, size.width, 4, 2, 152, 210);
    final finale = Path()
      ..moveTo(size.width * .25, 258)
      ..lineTo(size.width * .25, 278)
      ..lineTo(size.width * .75, 278)
      ..lineTo(size.width * .75, 258);
    paths.add(finale);
    final trophyPath = Path()
      ..moveTo(size.width / 2, 278)
      ..lineTo(size.width / 2, 292);
    paths.add(trophyPath);
    for (final path in paths) {
      canvas.drawPath(path, line);
      canvas.drawPath(path, lineCore);
    }
  }

  void _connectRows(
    List<Path> paths,
    double width,
    int fromCount,
    int toCount,
    double fromY,
    double toY,
  ) {
    final branchY = (fromY + toY) / 2;
    final stride = fromCount ~/ toCount;
    for (var pair = 0; pair < toCount; pair++) {
      final leftX = width * (pair * stride + .5) / fromCount;
      final rightX = width * (pair * stride + stride - .5) / fromCount;
      final parentX = width * (pair + .5) / toCount;
      paths.add(
        Path()
          ..moveTo(leftX, fromY)
          ..lineTo(leftX, branchY)
          ..lineTo(rightX, branchY)
          ..lineTo(rightX, fromY),
      );
      paths.add(
        Path()
          ..moveTo(parentX, branchY)
          ..lineTo(parentX, toY),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BracketLinesPainter oldDelegate) => false;
}

class _TribeRow extends StatelessWidget {
  const _TribeRow({required this.tribe});

  final SeasonTribe tribe;

  @override
  Widget build(BuildContext context) => AreneCard(
    padding: const EdgeInsets.symmetric(
      horizontal: AreneTokens.space8,
      vertical: AreneTokens.space6,
    ),
    child: Row(
      children: [
        _CreatorAvatar(name: tribe.creatorName, size: 34),
        const SizedBox(width: AreneTokens.space8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tribu ${tribe.creatorName}'),
              Text(
                '${formatNumber(tribe.activeSupporters)} supporters actifs',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AreneColors.muted),
              ),
            ],
          ),
        ),
        Text(
          '${tribe.energy} %',
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: AreneColors.action),
        ),
      ],
    ),
  );
}

class _PreviousSeasonCard extends StatelessWidget {
  const _PreviousSeasonCard();

  @override
  Widget build(BuildContext context) => AreneCard(
    child: Row(
      children: [
        const Icon(Icons.emoji_events, color: AreneColors.gold, size: 32),
        const SizedBox(width: AreneTokens.space8),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Saison 0 · Championne'),
              Text(
                'Nova',
                style: TextStyle(
                  color: AreneColors.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => context.push('/generique/0'),
          child: const Text('Revoir le générique'),
        ),
      ],
    ),
  );
}

class RankingPage extends StatefulWidget {
  const RankingPage({super.key});

  @override
  State<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends State<RankingPage> {
  var _category = 'Général';
  SeasonTalent? _talent;

  @override
  Widget build(BuildContext context) {
    final List<SeasonRankingEntry> entries;
    final isCommunity = _category == 'Communautés';
    if (isCommunity) {
      entries = sortSeasonTribes(FakeSeasonRepository.tribes)
          .where(
            (tribe) =>
                _talent == null ||
                FakeSeasonRepository.ranking.any(
                  (entry) =>
                      entry.name == tribe.creatorName &&
                      entry.talent == _talent,
                ),
          )
          .toList()
          .indexed
          .map(
            (record) => SeasonRankingEntry(
              rank: record.$1 + 1,
              name: 'Tribu ${record.$2.creatorName}',
              points: record.$2.activeSupporters,
              talent: FakeSeasonRepository.ranking
                  .firstWhere(
                    (entry) => entry.name == record.$2.creatorName,
                    orElse: () => FakeSeasonRepository.ranking.first,
                  )
                  .talent,
            ),
          )
          .toList();
    } else {
      entries = FakeSeasonRepository.ranking
          .where((entry) => _talent == null || entry.talent == _talent)
          .toList();
    }
    return Scaffold(
      backgroundColor: AreneColors.night,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AreneTokens.space12),
          children: [
            const SeasonSubtabs(selected: 'Classement'),
            Text('Classement', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AreneTokens.space12),
            _ChoicePills(
              labels: const ['Général', 'Créateurs', 'Communautés'],
              selected: _category,
              onSelected: (value) => setState(() => _category = value),
            ),
            const SizedBox(height: AreneTokens.space8),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final talent in SeasonTalent.values)
                    _TalentChip(
                      talent: talent,
                      selected: _talent == talent,
                      onTap: () => setState(
                        () => _talent = _talent == talent ? null : talent,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AreneTokens.space8),
            const _SeasonRankingBanner(),
            const SizedBox(height: AreneTokens.space12),
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: AreneTokens.space6),
                child: _RankingRow(entry: entry, isCommunity: isCommunity),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChoicePills extends StatelessWidget {
  const _ChoicePills({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final label in labels)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space2),
            child: ChoiceChip(
              label: SizedBox(
                width: double.infinity,
                child: Text(label, textAlign: TextAlign.center),
              ),
              selected: selected == label,
              onSelected: (_) => onSelected(label),
              selectedColor: AreneColors.action,
              backgroundColor: AreneColors.surface,
              labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected == label
                    ? AreneColors.ivory
                    : AreneColors.muted,
                fontWeight: FontWeight.w700,
              ),
              side: const BorderSide(color: AreneColors.line),
              showCheckmark: false,
              padding: EdgeInsets.zero,
            ),
          ),
        ),
    ],
  );
}

class _TalentChip extends StatelessWidget {
  const _TalentChip({
    required this.talent,
    required this.selected,
    required this.onTap,
  });

  final SeasonTalent talent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(talent.label),
    selected: selected,
    onSelected: (_) => onTap(),
    selectedColor: AreneColors.action,
    backgroundColor: AreneColors.surface,
    labelStyle: Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: selected ? AreneColors.ivory : AreneColors.muted),
    side: const BorderSide(color: AreneColors.line),
    showCheckmark: false,
  );
}

class _RankingRow extends StatelessWidget {
  const _RankingRow({required this.entry, this.isCommunity = false});

  final SeasonRankingEntry entry;
  final bool isCommunity;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: AreneTokens.space8),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AreneColors.line)),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 36,
          child: Text(
            '${entry.rank}.',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AreneColors.action,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        _RankingAvatar(name: entry.name),
        const SizedBox(width: AreneTokens.space8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: AreneTokens.space4),
                  Icon(
                    isCommunity ? Icons.groups : Icons.shield,
                    size: 16,
                    color: AreneColors.campA,
                    semanticLabel: isCommunity
                        ? 'Communauté'
                        : 'Emblème créateur',
                  ),
                ],
              ),
              Text(
                '${formatCompact(entry.points)} pts',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AreneColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (entry.isChampion)
          Padding(
            padding: const EdgeInsets.only(left: AreneTokens.space8),
            child: Image.asset(
              AreneImages.emblemes.champion,
              width: 40,
              height: 32,
              fit: BoxFit.contain,
              semanticLabel: 'Couronne de championne de saison',
            ),
          ),
      ],
    ),
  );
}

class _RankingAvatar extends StatelessWidget {
  const _RankingAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AreneColors.campB, width: 1.5),
      boxShadow: [
        BoxShadow(
          color: AreneColors.campB.withValues(alpha: .48),
          blurRadius: 9,
        ),
      ],
    ),
    child: _CreatorAvatar(name: name, size: 44),
  );
}

class _CreatorAvatar extends StatelessWidget {
  const _CreatorAvatar({required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: size / 2,
    backgroundColor: AreneColors.raised,
    foregroundColor: AreneColors.ivory,
    child: Text(
      name.substring(0, 1),
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

class SeasonCreditsPage extends StatefulWidget {
  const SeasonCreditsPage({super.key, required this.seasonId});

  final String seasonId;

  @override
  State<SeasonCreditsPage> createState() => _SeasonCreditsPageState();
}

class _SeasonCreditsPageState extends State<SeasonCreditsPage> {
  final ScrollController _scrollController = ScrollController();
  var _scrollStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || _scrollStarted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients || _scrollStarted) return;
      final extent = _scrollController.position.maxScrollExtent;
      if (extent > 0) {
        _scrollStarted = true;
        _scrollController.animateTo(
          extent,
          duration: const Duration(seconds: 70),
          curve: Curves.linear,
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AreneColors.abyss,
    body: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          AreneImages.fonds.ceremonie,
          fit: BoxFit.cover,
          semanticLabel: 'Arène de la cérémonie',
        ),
        ColoredBox(color: AreneColors.abyss.withValues(alpha: .8)),
        SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.pop(),
                  tooltip: 'Retour',
                  icon: const Icon(Icons.arrow_back, color: AreneColors.ivory),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AreneTokens.space24,
                  ),
                  children: [
                    const SizedBox(height: AreneTokens.space24),
                    Text(
                      'SAISON ${widget.seasonId} · UNE SAISON ÉCRITE PAR 48 213 VOIX',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AreneColors.ivory,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: AreneTokens.space24),
                    Image.asset(
                      AreneImages.coupes.championSaison,
                      height: 112,
                      fit: BoxFit.contain,
                      semanticLabel: 'Coupe de championne de saison',
                    ),
                    Text(
                      'CHAMPIONNE',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: AreneColors.gold, letterSpacing: 2),
                    ),
                    Text(
                      'Nova',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: AreneColors.gold,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: AreneTokens.space24),
                    _CreditsNames(
                      title: 'Les créateurs',
                      names: const [
                        'Zenith',
                        'Nova',
                        'Afi',
                        'Kenza',
                        'DakoStyle',
                        'Lina',
                      ],
                    ),
                    _CreditsNames(
                      title: 'Le Jury du Peuple',
                      names: FakeSeasonRepository.jury,
                    ),
                    const SizedBox(height: AreneTokens.space16),
                    Text(
                      'Le plus grand cri : Tribu Nova',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(color: AreneColors.ivory),
                    ),
                    const SizedBox(height: AreneTokens.space24),
                    Text(
                      'ILS ONT VOTÉ',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AreneColors.ivory,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: AreneTokens.space8),
                    for (final voter in FakeSeasonRepository.voters)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AreneTokens.space2,
                        ),
                        child: Text(
                          voter,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: voter == 'MayaStyle'
                                    ? AreneColors.gold
                                    : AreneColors.ivory,
                                fontWeight: voter == 'MayaStyle'
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                        ),
                      ),
                    const SizedBox(height: AreneTokens.space24),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AreneTokens.space12),
                child: FilledButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Le partage arrive bientôt')),
                  ),
                  icon: const Icon(Icons.share),
                  label: const Text('Partager : mon nom est dans le générique'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AreneColors.action,
                    foregroundColor: AreneColors.ivory,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CreditsNames extends StatelessWidget {
  const _CreditsNames({required this.title, required this.names});

  final String title;
  final List<String> names;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AreneTokens.space24),
    child: Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: AreneColors.gold, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AreneTokens.space8),
        for (final name in names)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AreneTokens.space2),
            child: Text(
              name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AreneColors.ivory),
            ),
          ),
      ],
    ),
  );
}
