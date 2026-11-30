abstract final class AreneImages {
  static const logo = 'assets/images/logo/arene-logo.webp';
  static const googleBrand = 'assets/marques/google.png';
  static const facebookBrand = 'assets/marques/facebook.png';

  static const coupes = _Coupes(
    'assets/images/coupes/vainqueur-bataille.webp',
    'assets/images/coupes/coupe-supporters.webp',
    'assets/images/coupes/champion-saison.webp',
    'assets/images/coupes/heure-du-verdict.webp',
  );
  static const cadeaux = _Cadeaux(
    'assets/images/cadeaux/applaudissements.webp',
    'assets/images/cadeaux/tambour.webp',
    'assets/images/cadeaux/flamme-du-camp.webp',
    'assets/images/cadeaux/projecteur.webp',
    'assets/images/cadeaux/ola.webp',
    'assets/images/cadeaux/echarpe.webp',
    'assets/images/cadeaux/couronne.webp',
    'assets/images/cadeaux/trophee-or.webp',
    'assets/images/cadeaux/grande-arene.webp',
  );
  static const badges = _Badges(
    'assets/images/badges/createur-premiere-victoire.webp',
    'assets/images/badges/createur-remontee.webp',
    'assets/images/badges/createur-invaincu.webp',
    'assets/images/badges/votant-voix-decisive.webp',
    'assets/images/badges/votant-serie.webp',
    'assets/images/badges/votant-oracle.webp',
    'assets/images/badges/tribu-plus-grand-cri.webp',
    'assets/images/badges/tribu-championne.webp',
    'assets/images/badges/tribu-fidele.webp',
  );
  static const icones = _Icones(
    'assets/images/icones/piece-credit.webp',
    'assets/images/icones/vote.webp',
    'assets/images/icones/defi-flash.webp',
    'assets/images/icones/serie.webp',
    'assets/images/icones/gel-de-serie.webp',
    'assets/images/icones/flair.webp',
  );
  static const emblemes = _Emblemes(
    'assets/images/emblemes/createur.webp',
    'assets/images/emblemes/votant.webp',
    'assets/images/emblemes/champion.webp',
  );
  static const fonds = _Fonds(
    'assets/images/fonds/lancement.webp',
    'assets/images/fonds/ceremonie.webp',
  );

  static final all = List<String>.unmodifiable([
    logo,
    googleBrand,
    facebookBrand,
    coupes.vainqueurBataille,
    coupes.coupeSupporters,
    coupes.championSaison,
    coupes.heureDuVerdict,
    cadeaux.applaudissements,
    cadeaux.tambour,
    cadeaux.flammeDuCamp,
    cadeaux.projecteur,
    cadeaux.ola,
    cadeaux.echarpe,
    cadeaux.couronne,
    cadeaux.tropheeOr,
    cadeaux.grandeArene,
    badges.createurPremiereVictoire,
    badges.createurRemontee,
    badges.createurInvaincu,
    badges.votantVoixDecisive,
    badges.votantSerie,
    badges.votantOracle,
    badges.tribuPlusGrandCri,
    badges.tribuChampionne,
    badges.tribuFidele,
    icones.pieceCredit,
    icones.vote,
    icones.defiFlash,
    icones.serie,
    icones.gelDeSerie,
    icones.flair,
    emblemes.createur,
    emblemes.votant,
    emblemes.champion,
    fonds.lancement,
    fonds.ceremonie,
  ]);
}

final class _Coupes {
  const _Coupes(
    this.vainqueurBataille,
    this.coupeSupporters,
    this.championSaison,
    this.heureDuVerdict,
  );

  final String vainqueurBataille;
  final String coupeSupporters;
  final String championSaison;
  final String heureDuVerdict;
}

final class _Cadeaux {
  const _Cadeaux(
    this.applaudissements,
    this.tambour,
    this.flammeDuCamp,
    this.projecteur,
    this.ola,
    this.echarpe,
    this.couronne,
    this.tropheeOr,
    this.grandeArene,
  );

  final String applaudissements;
  final String tambour;
  final String flammeDuCamp;
  final String projecteur;
  final String ola;
  final String echarpe;
  final String couronne;
  final String tropheeOr;
  final String grandeArene;
}

final class _Badges {
  const _Badges(
    this.createurPremiereVictoire,
    this.createurRemontee,
    this.createurInvaincu,
    this.votantVoixDecisive,
    this.votantSerie,
    this.votantOracle,
    this.tribuPlusGrandCri,
    this.tribuChampionne,
    this.tribuFidele,
  );

  final String createurPremiereVictoire;
  final String createurRemontee;
  final String createurInvaincu;
  final String votantVoixDecisive;
  final String votantSerie;
  final String votantOracle;
  final String tribuPlusGrandCri;
  final String tribuChampionne;
  final String tribuFidele;
}

final class _Icones {
  const _Icones(
    this.pieceCredit,
    this.vote,
    this.defiFlash,
    this.serie,
    this.gelDeSerie,
    this.flair,
  );

  final String pieceCredit;
  final String vote;
  final String defiFlash;
  final String serie;
  final String gelDeSerie;
  final String flair;
}

final class _Emblemes {
  const _Emblemes(this.createur, this.votant, this.champion);

  final String createur;
  final String votant;
  final String champion;
}

final class _Fonds {
  const _Fonds(this.lancement, this.ceremonie);

  final String lancement;
  final String ceremonie;
}
