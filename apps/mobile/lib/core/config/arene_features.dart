/// Drapeaux de fonctionnalités d'Arène (MVP vs V1).
///
/// Les modules V1 complets sont archivés hors compilation dans
/// `apps/mobile/v1_archive/` afin de garder le binaire MVP léger
/// et d'éviter le code mort ou commenté.
abstract final class AreneFeatures {
  static const bool socialPosts = false;
  static const bool challenges = false;
  static const bool communities = false;
  static const bool search = false;
  static const bool pronostics = false;
  static const bool loyaltyPass = false;
  static const bool advancedSettings = false;
  static const bool studio = false;
  static const bool helpCenter = false;
}
