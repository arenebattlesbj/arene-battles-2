import 'package:flutter/material.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_card.dart';
import '../../../core/widgets/creator_emblem.dart';
import '../data/community_repository.dart';

class CommunitiesPage extends StatefulWidget {
  const CommunitiesPage({super.key});

  @override
  State<CommunitiesPage> createState() => _CommunitiesPageState();
}

class _CommunitiesPageState extends State<CommunitiesPage> {
  final _repository = CommunityRepository();
  var _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final communities = _selectedTab == 0
        ? CommunityRepository.communities.where(_repository.isJoined).toList()
        : CommunityRepository.communities;

    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Communautés'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AreneTokens.space16),
        children: [
          _CommunityTabs(
            selectedIndex: _selectedTab,
            onSelected: (index) => setState(() => _selectedTab = index),
          ),
          const SizedBox(height: AreneTokens.space16),
          Text('Les camps de la semaine', style: _sectionStyle(context)),
          const SizedBox(height: AreneTokens.space8),
          for (
            var index = 0;
            index < CommunityRepository.weeklyCamps.length;
            index++
          )
            Padding(
              padding: const EdgeInsets.only(bottom: AreneTokens.space8),
              child: _CommunityRow(
                community: CommunityRepository.weeklyCamps[index],
                joined: _repository.isJoined(
                  CommunityRepository.weeklyCamps[index],
                ),
                campColor: index == 0 ? AreneColors.campA : AreneColors.campB,
                actionLabel: 'Rejoindre ce camp',
                onTap: () => setState(
                  () => _repository.toggleMembership(
                    CommunityRepository.weeklyCamps[index],
                  ),
                ),
              ),
            ),
          const SizedBox(height: AreneTokens.space12),
          Text(
            _selectedTab == 0 ? 'Mes communautés' : 'Découvrir',
            style: _sectionStyle(context),
          ),
          const SizedBox(height: AreneTokens.space8),
          for (final community in communities)
            Padding(
              padding: const EdgeInsets.only(bottom: AreneTokens.space8),
              child: _CommunityRow(
                community: community,
                joined: _repository.isJoined(community),
                onTap: () =>
                    setState(() => _repository.toggleMembership(community)),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommunityTabs extends StatelessWidget {
  const _CommunityTabs({
    required this.selectedIndex,
    required this.onSelected,
    this.isFollowersTabs = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool isFollowersTabs;

  @override
  Widget build(BuildContext context) {
    final labels = isFollowersTabs
        ? const ['Abonnés', 'Abonnements']
        : const ['Mes communautés', 'Découvrir'];
    return Container(
      height: 46,
      padding: const EdgeInsets.all(AreneTokens.space4),
      decoration: BoxDecoration(
        color: AreneColors.surface,
        border: Border.all(color: AreneColors.line),
        borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                onTap: () => onSelected(index),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: index == selectedIndex
                        ? AreneColors.raised
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AreneTokens.radiusPill),
                    border: index == selectedIndex
                        ? const Border(
                            bottom: BorderSide(
                              color: AreneColors.action,
                              width: 2,
                            ),
                          )
                        : null,
                  ),
                  child: Text(
                    labels[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommunityRow extends StatelessWidget {
  const _CommunityRow({
    required this.community,
    required this.joined,
    required this.onTap,
    this.campColor,
    this.actionLabel = 'Rejoindre',
  });

  final Community community;
  final bool joined;
  final VoidCallback onTap;
  final Color? campColor;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final iconColor = campColor ?? _communityColor(community.colorIndex);
    return AreneCard(
      key: ValueKey('community-row-${community.id}'),
      padding: const EdgeInsets.all(AreneTokens.space12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: iconColor.withValues(alpha: .18),
            child: Icon(_communityIcon(community.id), color: iconColor),
          ),
          const SizedBox(width: AreneTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  community.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AreneTokens.space4),
                Text(
                  community.members,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AreneColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AreneTokens.space8),
          SizedBox(
            width: community.isWeeklyCamp ? 104 : null,
            child: OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: joined ? AreneColors.muted : AreneColors.ivory,
                side: BorderSide(color: campColor ?? AreneColors.line),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                joined ? 'Membre' : actionLabel,
                textAlign: TextAlign.center,
                maxLines: community.isWeeklyCamp ? 2 : 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FollowersPage extends StatefulWidget {
  const FollowersPage({super.key});

  @override
  State<FollowersPage> createState() => _FollowersPageState();
}

class _FollowersPageState extends State<FollowersPage> {
  final _repository = FakeFollowRepository();
  var _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final members = _selectedTab == 0
        ? _repository.followers
        : _repository.following;

    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Abonnés et abonnements'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AreneTokens.space16),
            child: _CommunityTabs(
              selectedIndex: _selectedTab,
              onSelected: (index) => setState(() => _selectedTab = index),
              isFollowersTabs: true,
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(
                horizontal: AreneTokens.space16,
              ),
              itemCount: members.length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 1, color: AreneColors.line),
              itemBuilder: (context, index) => _FollowRow(
                member: members[index],
                onTap: () =>
                    setState(() => _repository.toggleFollowing(members[index])),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FollowRow extends StatelessWidget {
  const _FollowRow({required this.member, required this.onTap});

  final FollowMember member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AreneTokens.space12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: _communityColor(member.id.length % 6),
            child: Text(
              member.name.substring(0, 1),
              style: Theme.of(context).textTheme.titleMedium,
            ),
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
                        member.name,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    if (member.isCreator) ...[
                      const SizedBox(width: AreneTokens.space4),
                      const CreatorEmblem(rank: CreatorRank.creator, size: 14),
                    ],
                  ],
                ),
                const SizedBox(height: AreneTokens.space4),
                Text(
                  member.commonFollowers,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AreneColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AreneTokens.space8),
          FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor: member.isFollowing
                  ? AreneColors.raised
                  : AreneColors.action,
              foregroundColor: AreneColors.ivory,
            ),
            child: Text(member.isFollowing ? 'Suivi' : 'Suivre'),
          ),
        ],
      ),
    );
  }
}

TextStyle? _sectionStyle(BuildContext context) =>
    Theme.of(context).textTheme.titleMedium;

Color _communityColor(int index) {
  const colors = [
    AreneColors.action,
    AreneColors.campB,
    AreneColors.gold,
    AreneColors.success,
    AreneColors.muted,
    AreneColors.campB,
  ];
  return colors[index % colors.length];
}

IconData _communityIcon(String id) => switch (id) {
  'creators' => Icons.video_library_outlined,
  'music' || 'afrobeats' => Icons.music_note,
  'humour' => Icons.theater_comedy_outlined,
  'gaming' => Icons.sports_esports_outlined,
  'dance' => Icons.directions_run,
  'tribu-zenith' => Icons.groups_outlined,
  'cuisine' => Icons.restaurant_outlined,
  'zinli' => Icons.graphic_eq,
  _ => Icons.groups_outlined,
};
