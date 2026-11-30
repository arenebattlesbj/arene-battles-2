import '../../../core/design/arene_images.dart';
import '../domain/profile.dart';
import 'profile_repository.dart';

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository() : _profile = _sampleProfile;

  UserProfile _profile;

  static final _sampleProfile = UserProfile(
    name: 'MayaStyle',
    initial: 'M',
    title: EarnedTitle(name: 'Oracle des batailles', isSeasonChampion: false),
    earnedTitles: [
      EarnedTitle(name: 'Oracle des batailles', isSeasonChampion: false),
      EarnedTitle(name: 'Voix du peuple', isSeasonChampion: false),
    ],
    followers: 2400,
    following: 128,
    flair: 3400,
    decidingVotes: 4,
    streakDays: 12,
    trophies: [
      ProfileTrophy(
        name: 'Vainqueur de bataille',
        image: AreneImages.coupes.vainqueurBataille,
        seasonDate: 'Saison 1 · mars 2027',
        earned: true,
      ),
      ProfileTrophy(
        name: 'Coupe des supporters',
        image: AreneImages.coupes.coupeSupporters,
        seasonDate: 'Saison 1 · mars 2027',
        earned: true,
      ),
      ProfileTrophy(
        name: 'Champion de saison',
        image: AreneImages.coupes.championSaison,
        seasonDate: 'Saison 1 · mars 2027',
        earned: false,
      ),
    ],
    badges: [
      ProfileBadge(
        name: 'Première victoire',
        image: AreneImages.badges.createurPremiereVictoire,
        family: BadgeFamily.creator,
        rarity: '8 % des créateurs',
        condition: 'Remporte ton premier duel.',
        earned: true,
      ),
      ProfileBadge(
        name: 'Remontée',
        image: AreneImages.badges.createurRemontee,
        family: BadgeFamily.creator,
        rarity: '3,4 % des créateurs',
        condition: 'Remporte un duel après avoir été mené.',
        earned: true,
      ),
      ProfileBadge(
        name: 'Invaincu',
        image: AreneImages.badges.createurInvaincu,
        family: BadgeFamily.creator,
        rarity: '1,2 % des créateurs',
        condition: 'Gagne cinq duels consécutifs.',
        earned: false,
      ),
      ProfileBadge(
        name: 'Voix décisive',
        image: AreneImages.badges.votantVoixDecisive,
        family: BadgeFamily.voter,
        rarity: '12 % des votants',
        condition: 'Ta voix est décisive dans un duel.',
        earned: true,
      ),
      ProfileBadge(
        name: 'Série',
        image: AreneImages.badges.votantSerie,
        family: BadgeFamily.voter,
        rarity: '8 % des votants',
        condition: 'Vote pendant 7 jours de suite.',
        earned: true,
      ),
      ProfileBadge(
        name: 'Oracle',
        image: AreneImages.badges.votantOracle,
        family: BadgeFamily.voter,
        rarity: '1,2 % des votants',
        condition: 'Réussis 10 pronostics consécutifs.',
        earned: false,
      ),
      ProfileBadge(
        name: 'Plus grand cri',
        image: AreneImages.badges.tribuPlusGrandCri,
        family: BadgeFamily.tribe,
        rarity: '5 % des tribus',
        condition: 'Fais partie de la tribu au plus grand cri.',
        earned: true,
      ),
      ProfileBadge(
        name: 'Tribu championne',
        image: AreneImages.badges.tribuChampionne,
        family: BadgeFamily.tribe,
        rarity: '2 % des tribus',
        condition: 'Fais partie de la tribu championne de saison.',
        earned: false,
      ),
      ProfileBadge(
        name: 'Fidèle',
        image: AreneImages.badges.tribuFidele,
        family: BadgeFamily.tribe,
        rarity: '18 % des tribus',
        condition: 'Soutiens ta tribu pendant une saison entière.',
        earned: true,
      ),
    ],
    votes: [
      ProfileVote(
        category: 'Danse',
        candidateA: 'Zenith',
        candidateB: 'Nova',
        result: 'Gagné · Nova',
      ),
      ProfileVote(
        category: 'Mode',
        candidateA: 'Style vs Style',
        candidateB: 'Mika vs Sena',
        result: 'Perdu · Zenith',
      ),
      ProfileVote(
        category: 'Chant',
        candidateA: 'Zenith',
        candidateB: 'Nova',
        result: 'En attente · verdict à 21 h',
        isPending: true,
      ),
    ],
    verified: true,
    tribeName: 'Tribu Zenith',
    tribeSupporters: 12418,
  );

  static final _creators = <String, CreatorProfile>{
    'maya': CreatorProfile(
      id: 'maya',
      name: 'MayaStyle',
      initial: 'M',
      category: 'Mode',
      followers: '2,4 K',
      publicationCount: 128,
      likes: '3,4 K',
      presentation: 'La mode est une expression de soi. Rejoins l’aventure !',
      publications: ['M', 'A', 'S', 'Z', 'N', 'M'],
      badges: _sampleProfile.badges,
      trophies: [
        ProfileTrophy(
          name: 'Vainqueur de bataille',
          image: AreneImages.coupes.vainqueurBataille,
          seasonDate: 'Saison 1 · mars 2027',
          earned: true,
        ),
        ProfileTrophy(
          name: 'Coupe des supporters',
          image: AreneImages.coupes.coupeSupporters,
          seasonDate: 'Saison 1 · mars 2027',
          earned: true,
        ),
      ],
      verified: true,
      tribeName: 'Tribu Zenith',
      tribeSupporters: 12418,
      duelCount: 142,
      seasons: 8,
    ),
    'nova': CreatorProfile(
      id: 'nova',
      name: 'Nova',
      initial: 'N',
      category: 'Danse',
      followers: '8,2 K',
      publicationCount: 96,
      likes: '12 K',
      presentation: 'Chaque mouvement raconte une histoire.',
      publications: ['N', 'D', 'A', 'Z', 'N', 'G'],
      verified: false,
      tribeName: 'Tribu Nova',
      tribeSupporters: 8200,
      duelCount: 96,
      seasons: 2,
    ),
  };

  @override
  Future<UserProfile> fetchMyProfile() async => _profile;

  @override
  Future<CreatorProfile?> fetchCreator(String id) async => _creators[id];

  @override
  Future<void> chooseTitle(EarnedTitle title) async {
    if (!_profile.earnedTitles.contains(title)) {
      throw ArgumentError.value(title, 'title', 'Ce titre n’a pas été gagné.');
    }
    _profile = UserProfile(
      name: _profile.name,
      initial: _profile.initial,
      title: title,
      earnedTitles: _profile.earnedTitles,
      followers: _profile.followers,
      following: _profile.following,
      flair: _profile.flair,
      decidingVotes: _profile.decidingVotes,
      streakDays: _profile.streakDays,
      trophies: _profile.trophies,
      badges: _profile.badges,
      votes: _profile.votes,
      verified: _profile.verified,
      tribeName: _profile.tribeName,
      tribeSupporters: _profile.tribeSupporters,
    );
  }
}
