import 'package:flutter/material.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/creator_emblem.dart';

enum _SearchFilter { all, creators, posts, communities }

class _SearchResult {
  const _SearchResult({
    required this.name,
    required this.detail,
    required this.type,
    required this.icon,
    required this.color,
    this.verified = false,
  });

  final String name;
  final String detail;
  final _SearchFilter type;
  final IconData icon;
  final Color color;
  final bool verified;
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  var _selectedFilter = _SearchFilter.all;
  final Set<String> _following = {};
  final Set<String> _joined = {};

  static const _results = [
    _SearchResult(
      name: 'MayaStyle',
      detail: 'Créateur · Mode · 245 k abonnés',
      type: _SearchFilter.creators,
      icon: Icons.person,
      color: AreneColors.action,
      verified: true,
    ),
    _SearchResult(
      name: 'Zenith_Officiel',
      detail: 'Créateur · Musique · 182 k abonnés',
      type: _SearchFilter.creators,
      icon: Icons.person,
      color: AreneColors.campB,
      verified: true,
    ),
    _SearchResult(
      name: 'Les coulisses de Maya',
      detail: 'Publication · Il y a 2 h',
      type: _SearchFilter.posts,
      icon: Icons.play_arrow,
      color: AreneColors.gold,
    ),
    _SearchResult(
      name: 'Team Afrobeats',
      detail: 'Communauté · 12,4 k membres',
      type: _SearchFilter.communities,
      icon: Icons.headphones,
      color: AreneColors.campA,
    ),
    _SearchResult(
      name: 'Danse & Talent',
      detail: 'Communauté · 8,7 k membres',
      type: _SearchFilter.communities,
      icon: Icons.groups,
      color: AreneColors.campB,
    ),
    _SearchResult(
      name: 'Lina Style',
      detail: 'Créateur · Mode · 98 k abonnés',
      type: _SearchFilter.creators,
      icon: Icons.person,
      color: AreneColors.success,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim().toLowerCase();
    final results = _results.where((result) {
      final matchesFilter =
          _selectedFilter == _SearchFilter.all ||
          result.type == _selectedFilter;
      final matchesQuery =
          query.isEmpty ||
          result.name.toLowerCase().contains(query) ||
          result.detail.toLowerCase().contains(query);
      return matchesFilter && matchesQuery;
    });

    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Recherche'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AreneTokens.space12),
            child: TextField(
              controller: _controller,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Créateur, publication, communauté…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Filtres',
                  onPressed: _showFilters,
                  icon: const Icon(Icons.tune),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AreneTokens.space12,
              ),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'Tout',
                    value: _SearchFilter.all,
                    selected: _selectedFilter,
                    onSelected: _selectFilter,
                  ),
                  _FilterChip(
                    label: 'Créateurs',
                    value: _SearchFilter.creators,
                    selected: _selectedFilter,
                    onSelected: _selectFilter,
                  ),
                  _FilterChip(
                    label: 'Publications',
                    value: _SearchFilter.posts,
                    selected: _selectedFilter,
                    onSelected: _selectFilter,
                  ),
                  _FilterChip(
                    label: 'Communautés',
                    value: _SearchFilter.communities,
                    selected: _selectedFilter,
                    onSelected: _selectFilter,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AreneTokens.space16,
              AreneTokens.space12,
              AreneTokens.space16,
              AreneTokens.space8,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Résultats',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(
                horizontal: AreneTokens.space12,
              ),
              itemCount: results.length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 1, color: AreneColors.line),
              itemBuilder: (context, index) {
                final result = results.elementAt(index);
                return _SearchResultRow(
                  result: result,
                  actionLabel: switch (result.type) {
                    _SearchFilter.creators =>
                      _following.contains(result.name) ? 'Suivi' : 'Suivre',
                    _SearchFilter.communities =>
                      _joined.contains(result.name) ? 'Membre' : 'Rejoindre',
                    _ => null,
                  },
                  onAction: () => setState(() {
                    final stateSet = result.type == _SearchFilter.creators
                        ? _following
                        : _joined;
                    if (!stateSet.add(result.name)) {
                      stateSet.remove(result.name);
                    }
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _selectFilter(_SearchFilter filter) {
    setState(() => _selectedFilter = filter);
  }

  Future<void> _showFilters() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AreneColors.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AreneTokens.space16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Filtrer les résultats',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AreneTokens.space12),
              const Text('Choisis une catégorie pour affiner ta recherche.'),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final _SearchFilter value;
  final _SearchFilter selected;
  final ValueChanged<_SearchFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected = value == selected;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AreneTokens.space2),
        child: InkWell(
          borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
          onTap: () => onSelected(value),
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? AreneColors.action : AreneColors.surface,
              border: Border.all(
                color: isSelected ? AreneColors.action : AreneColors.line,
              ),
              borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AreneColors.ivory,
                  fontWeight: isSelected ? FontWeight.bold : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchResultRow extends StatelessWidget {
  const _SearchResultRow({
    required this.result,
    required this.actionLabel,
    required this.onAction,
  });

  final _SearchResult result;
  final String? actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AreneTokens.space8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 29,
            backgroundColor: result.color.withValues(alpha: .24),
            child: Icon(result.icon, color: result.color),
          ),
          const SizedBox(width: AreneTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        result.name,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    if (result.verified) ...[
                      const SizedBox(width: AreneTokens.space4),
                      const CreatorEmblem(rank: CreatorRank.creator, size: 14),
                    ],
                  ],
                ),
                const SizedBox(height: AreneTokens.space4),
                Text(
                  result.detail,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AreneColors.muted),
                ),
              ],
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(width: AreneTokens.space8),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor:
                    actionLabel == 'Suivre' || actionLabel == 'Rejoindre'
                    ? AreneColors.action
                    : AreneColors.raised,
              ),
              child: Text(actionLabel!),
            ),
          ] else
            const Icon(Icons.chevron_right, color: AreneColors.muted),
        ],
      ),
    );
  }
}
