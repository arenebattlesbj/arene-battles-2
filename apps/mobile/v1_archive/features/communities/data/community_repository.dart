class Community {
  const Community({
    required this.id,
    required this.name,
    required this.members,
    required this.colorIndex,
    this.isWeeklyCamp = false,
  });

  final String id;
  final String name;
  final String members;
  final int colorIndex;
  final bool isWeeklyCamp;
}

class CommunityRepository {
  final Set<String> _joined = {'music', 'tribu-zenith'};
  String? _weeklyCamp;

  static const communities = [
    Community(
      id: 'creators',
      name: 'Créateurs Bénin',
      members: '42,3 k membres',
      colorIndex: 0,
    ),
    Community(
      id: 'music',
      name: 'Musique & Talent',
      members: '28,6 k membres',
      colorIndex: 1,
    ),
    Community(
      id: 'humour',
      name: 'Humour & Détente',
      members: '19,4 k membres',
      colorIndex: 2,
    ),
    Community(
      id: 'gaming',
      name: 'Gaming',
      members: '16,8 k membres',
      colorIndex: 3,
    ),
    Community(
      id: 'dance',
      name: 'Danse & Talent',
      members: '8,7 k membres',
      colorIndex: 4,
    ),
    Community(
      id: 'tribu-zenith',
      name: 'Tribu Zenith',
      members: '12,4 k membres',
      colorIndex: 5,
    ),
    Community(
      id: 'cuisine',
      name: 'Cuisine',
      members: '6,2 k membres',
      colorIndex: 0,
    ),
  ];

  static const weeklyCamps = [
    Community(
      id: 'afrobeats',
      name: 'Team Afrobeats',
      members: '152,4 k membres',
      colorIndex: 1,
      isWeeklyCamp: true,
    ),
    Community(
      id: 'zinli',
      name: 'Team Zinli',
      members: '143,7 k membres',
      colorIndex: 3,
      isWeeklyCamp: true,
    ),
  ];

  bool isJoined(Community community) => community.isWeeklyCamp
      ? _weeklyCamp == community.id
      : _joined.contains(community.id);

  bool toggleMembership(Community community) {
    if (community.isWeeklyCamp) {
      if (_weeklyCamp == community.id) {
        _weeklyCamp = null;
        return false;
      }
      _weeklyCamp = community.id;
      return true;
    }

    if (_joined.remove(community.id)) return false;
    _joined.add(community.id);
    return true;
  }
}

class FollowMember {
  const FollowMember({
    required this.id,
    required this.name,
    required this.commonFollowers,
    required this.isCreator,
    this.isFollowing = false,
  });

  final String id;
  final String name;
  final String commonFollowers;
  final bool isCreator;
  final bool isFollowing;

  FollowMember copyWith({bool? isFollowing}) => FollowMember(
    id: id,
    name: name,
    commonFollowers: commonFollowers,
    isCreator: isCreator,
    isFollowing: isFollowing ?? this.isFollowing,
  );
}

class FakeFollowRepository {
  final List<FollowMember> followers = [
    const FollowMember(
      id: 'koffi',
      name: 'Koffi_Style',
      commonFollowers: '1,2 k abonnés en commun',
      isCreator: true,
      isFollowing: true,
    ),
    const FollowMember(
      id: 'lina',
      name: 'Lina_Off',
      commonFollowers: '892 abonnés en commun',
      isCreator: false,
    ),
    const FollowMember(
      id: 'zenith',
      name: 'Zenith_Officiel',
      commonFollowers: '765 abonnés en commun',
      isCreator: true,
    ),
    const FollowMember(
      id: 'aicha',
      name: 'Aicha_Danse',
      commonFollowers: '654 abonnés en commun',
      isCreator: false,
    ),
    const FollowMember(
      id: 'solo',
      name: 'Solo_Talent',
      commonFollowers: '521 abonnés en commun',
      isCreator: false,
    ),
  ];

  final List<FollowMember> following = [
    const FollowMember(
      id: 'maya',
      name: 'MayaStyle',
      commonFollowers: '1,2 k abonnés en commun',
      isCreator: true,
      isFollowing: true,
    ),
    const FollowMember(
      id: 'zenith',
      name: 'Zenith_Officiel',
      commonFollowers: '765 abonnés en commun',
      isCreator: true,
      isFollowing: true,
    ),
    const FollowMember(
      id: 'aicha',
      name: 'Aicha_Danse',
      commonFollowers: '654 abonnés en commun',
      isCreator: false,
      isFollowing: true,
    ),
  ];

  void toggleFollowing(FollowMember member) {
    final index = followers.indexWhere((item) => item.id == member.id);
    if (index >= 0) {
      followers[index] = followers[index].copyWith(
        isFollowing: !followers[index].isFollowing,
      );
    }
    final followingIndex = following.indexWhere((item) => item.id == member.id);
    if (followingIndex >= 0) {
      following.removeAt(followingIndex);
    } else {
      following.add(member.copyWith(isFollowing: true));
    }
  }
}
