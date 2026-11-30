import '../domain/season.dart';

class FakeSeasonRepository {
  static const quarterFinals = [
    SeasonMatch(
      creatorA: SeasonCreator(
        name: 'Zenith',
        points: 12418,
        talent: SeasonTalent.dance,
      ),
      creatorB: SeasonCreator(
        name: 'Afi',
        points: 11820,
        talent: SeasonTalent.music,
      ),
      winner: SeasonCreator(
        name: 'Zenith',
        points: 12418,
        talent: SeasonTalent.dance,
      ),
    ),
    SeasonMatch(
      creatorA: SeasonCreator(
        name: 'Nova',
        points: 11940,
        talent: SeasonTalent.music,
      ),
      creatorB: SeasonCreator(
        name: 'Kenza',
        points: 11520,
        talent: SeasonTalent.fashion,
      ),
      isLive: true,
    ),
    SeasonMatch(
      creatorA: SeasonCreator(
        name: 'DakoStyle',
        points: 9900,
        talent: SeasonTalent.fashion,
      ),
      creatorB: SeasonCreator(
        name: 'Lina',
        points: 8760,
        talent: SeasonTalent.comedy,
      ),
      scheduledAt: 'Samedi 20 h',
    ),
    SeasonMatch(
      creatorA: SeasonCreator(
        name: 'Sora',
        points: 7420,
        talent: SeasonTalent.cooking,
      ),
      creatorB: SeasonCreator(
        name: 'Momo',
        points: 6900,
        talent: SeasonTalent.dance,
      ),
      scheduledAt: 'Samedi 20 h',
    ),
  ];

  static const semifinals = [
    SeasonMatch(
      creatorA: SeasonCreator(
        name: 'Zenith',
        points: 12418,
        talent: SeasonTalent.dance,
      ),
      creatorB: SeasonCreator(
        name: 'Nova',
        points: 11940,
        talent: SeasonTalent.music,
      ),
    ),
    SeasonMatch(
      creatorA: SeasonCreator(
        name: 'DakoStyle',
        points: 9900,
        talent: SeasonTalent.fashion,
      ),
      creatorB: SeasonCreator(
        name: 'Sora',
        points: 7420,
        talent: SeasonTalent.cooking,
      ),
    ),
  ];

  static const tribes = [
    SeasonTribe(creatorName: 'Zenith', activeSupporters: 12418, energy: 82),
    SeasonTribe(creatorName: 'Nova', activeSupporters: 10842, energy: 76),
    SeasonTribe(creatorName: 'DakoStyle', activeSupporters: 9410, energy: 61),
    SeasonTribe(creatorName: 'Afi', activeSupporters: 8820, energy: 58),
    SeasonTribe(creatorName: 'Kenza', activeSupporters: 8210, energy: 53),
    SeasonTribe(creatorName: 'Lina', activeSupporters: 7640, energy: 49),
    SeasonTribe(creatorName: 'Sora', activeSupporters: 7120, energy: 44),
    SeasonTribe(creatorName: 'Momo', activeSupporters: 6580, energy: 39),
    SeasonTribe(creatorName: 'Joël', activeSupporters: 5900, energy: 35),
    SeasonTribe(creatorName: 'Mina', activeSupporters: 5420, energy: 31),
  ];

  static const ranking = [
    SeasonRankingEntry(
      rank: 1,
      name: 'Zenith',
      points: 12418,
      talent: SeasonTalent.dance,
      isChampion: true,
    ),
    SeasonRankingEntry(
      rank: 2,
      name: 'Nova',
      points: 11940,
      talent: SeasonTalent.music,
    ),
    SeasonRankingEntry(
      rank: 3,
      name: 'Afi',
      points: 11820,
      talent: SeasonTalent.music,
    ),
    SeasonRankingEntry(
      rank: 4,
      name: 'Kenza',
      points: 11520,
      talent: SeasonTalent.fashion,
    ),
    SeasonRankingEntry(
      rank: 5,
      name: 'DakoStyle',
      points: 9900,
      talent: SeasonTalent.fashion,
    ),
    SeasonRankingEntry(
      rank: 6,
      name: 'Lina',
      points: 8760,
      talent: SeasonTalent.comedy,
    ),
    SeasonRankingEntry(
      rank: 7,
      name: 'Sora',
      points: 7420,
      talent: SeasonTalent.cooking,
    ),
    SeasonRankingEntry(
      rank: 8,
      name: 'Momo',
      points: 6900,
      talent: SeasonTalent.dance,
    ),
    SeasonRankingEntry(
      rank: 9,
      name: 'Joël',
      points: 6120,
      talent: SeasonTalent.comedy,
    ),
    SeasonRankingEntry(
      rank: 10,
      name: 'Mina',
      points: 5800,
      talent: SeasonTalent.cooking,
    ),
  ];

  static const jury = [
    'Sènami',
    'Yao',
    'Mireille',
    'Boris',
    'Aïcha',
    'Koffi',
    'Dossi',
  ];

  static const voters = [
    'MayaStyle',
    'Tunde',
    'AfiFan',
    'Lola',
    'Nana',
    'Kévin',
    'Sèna',
    'Mariam',
    'Jojo',
    'Didi',
    'Fafa',
    'Anani',
  ];
}
