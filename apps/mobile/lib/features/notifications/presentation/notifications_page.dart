import 'package:flutter/material.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_card.dart';

enum _NotificationFilter { all, duels, communities, system }

class _NotificationItem {
  const _NotificationItem({
    required this.title,
    required this.time,
    required this.filter,
    required this.icon,
    this.unread = false,
  });

  final String title;
  final String time;
  final _NotificationFilter filter;
  final IconData icon;
  final bool unread;
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  var _selectedFilter = _NotificationFilter.all;

  static const _notifications = [
    _NotificationItem(
      title: 'L’Heure du Verdict commence à 21 h',
      time: 'Il y a 5 min',
      filter: _NotificationFilter.duels,
      icon: Icons.emoji_events_outlined,
      unread: true,
    ),
    _NotificationItem(
      title: 'Ta voix a été décisive dans le duel de Maya',
      time: 'Il y a 12 min',
      filter: _NotificationFilter.duels,
      icon: Icons.bolt,
    ),
    _NotificationItem(
      title: 'Tu as gagné le badge Première victoire',
      time: 'Il y a 28 min',
      filter: _NotificationFilter.system,
      icon: Icons.military_tech_outlined,
    ),
    _NotificationItem(
      title: 'Un nouveau défi t’attend dans ta communauté',
      time: 'Il y a 1 h',
      filter: _NotificationFilter.communities,
      icon: Icons.groups_outlined,
      unread: true,
    ),
    _NotificationItem(
      title: 'Zenith_Officiel a commencé à te suivre',
      time: 'Il y a 2 h',
      filter: _NotificationFilter.communities,
      icon: Icons.person_add_alt_1,
    ),
    _NotificationItem(
      title: 'Lina a commenté ta publication',
      time: 'Il y a 3 h',
      filter: _NotificationFilter.system,
      icon: Icons.chat_bubble_outline,
    ),
    _NotificationItem(
      title: 'Le duel de ce soir est en ligne',
      time: 'Il y a 4 h',
      filter: _NotificationFilter.duels,
      icon: Icons.play_circle_outline,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedFilter == _NotificationFilter.all
        ? _notifications
        : _notifications
              .where((item) => item.filter == _selectedFilter)
              .toList();

    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Notifications'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AreneTokens.space12,
              ),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'Toutes',
                    value: _NotificationFilter.all,
                    selected: _selectedFilter,
                    onSelected: _select,
                  ),
                  _FilterChip(
                    label: 'Duels',
                    value: _NotificationFilter.duels,
                    selected: _selectedFilter,
                    onSelected: _select,
                  ),
                  _FilterChip(
                    label: 'Communautés',
                    value: _NotificationFilter.communities,
                    selected: _selectedFilter,
                    onSelected: _select,
                  ),
                  _FilterChip(
                    label: 'Système',
                    value: _NotificationFilter.system,
                    selected: _selectedFilter,
                    onSelected: _select,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(AreneTokens.space12),
              itemCount: filtered.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AreneTokens.space8),
              itemBuilder: (context, index) =>
                  _NotificationRow(item: filtered[index]),
            ),
          ),
        ],
      ),
    );
  }

  void _select(_NotificationFilter filter) {
    setState(() => _selectedFilter = filter);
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
  final _NotificationFilter value;
  final _NotificationFilter selected;
  final ValueChanged<_NotificationFilter> onSelected;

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
            height: 38,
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

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.item});

  final _NotificationItem item;

  @override
  Widget build(BuildContext context) {
    return AreneCard(
      padding: const EdgeInsets.all(AreneTokens.space12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: AreneColors.raised,
            child: Icon(item.icon, color: AreneColors.action),
          ),
          const SizedBox(width: AreneTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: item.unread ? FontWeight.bold : null,
                  ),
                ),
                const SizedBox(height: AreneTokens.space4),
                Text(
                  item.time,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AreneColors.muted),
                ),
              ],
            ),
          ),
          if (item.unread) ...[
            const SizedBox(width: AreneTokens.space8),
            const Icon(Icons.circle, size: 9, color: AreneColors.action),
          ],
          const Icon(Icons.chevron_right, color: AreneColors.muted),
        ],
      ),
    );
  }
}
