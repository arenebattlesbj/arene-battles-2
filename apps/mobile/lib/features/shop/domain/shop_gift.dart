enum GiftGlowColor { orange, blue, gold }

class ShopGift {
  const ShopGift({
    required this.id,
    required this.name,
    required this.image,
    required this.priceFcfa,
    required this.energyGain,
    required this.glowColor,
    required this.offerLabel,
    this.isSponsorGift = false,
    this.lightsUpArena = false,
    this.shortName,
  });

  final String id;
  final String name;
  final String image;
  final int priceFcfa;
  final int energyGain;
  final GiftGlowColor glowColor;
  final String offerLabel;
  final bool isSponsorGift;
  final bool lightsUpArena;
  final String? shortName;

  int get creditCost => priceFcfa;
  String get shopLabel => shortName ?? name;
}
