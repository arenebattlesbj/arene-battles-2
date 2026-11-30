# F-015 — Les vrais logos Google et Facebook, boutons alignés

- **Statut :** Validée par Claude (30 octobre)
- **Outil :** Copilot
- **Fichiers autorisés :** `apps/mobile/lib/features/auth/presentation/` (les boutons de connexion), `apps/mobile/lib/core/design/arene_images.dart`, `apps/mobile/pubspec.yaml` (section `assets` seulement) et `apps/mobile/test/`.
- **Ne modifie pas** `apps/mobile/assets/marques/` : Claude y a déposé les logos officiels.

## Objectif
Sur les écrans de connexion et d'inscription, les boutons « Continuer avec Google » et « Continuer avec Facebook » utilisent **les vrais logos**, à la place du rond blanc avec une lettre. Les deux boutons sont **strictement identiques** : même taille, même place pour le logo, même alignement du texte.

## Contenu attendu
1. **Les logos :**
   - `assets/marques/google.png` (le « G » en quatre couleurs) et `assets/marques/facebook.png` (le « f » blanc dans un rond bleu), en PNG transparent de 144 px ;
   - déclare `assets/marques/` dans `pubspec.yaml` et ajoute les deux chemins à `AreneImages` ;
   - affiche-les **sans les modifier** (ni couleur ni déformation), à 24 px, sans rond blanc derrière.
2. **Un seul composant `BrandSignInButton`**, utilisé par les deux boutons :
   - la même pilule, la même hauteur de 52 px, toute la largeur, et le même fond et contour que les autres boutons secondaires ;
   - le logo **toujours au même endroit**, à 20 px du bord gauche, centré en hauteur ;
   - le texte **centré dans le bouton**, à la même position dans les deux boutons, quelle que soit sa longueur : « Continuer avec Google » et « Continuer avec Facebook » sont centrés sur le même axe ;
   - le texte en 16 px, semi-gras, ivoire, identique pour les deux.
3. Les mêmes boutons sur la connexion et sur l'inscription.

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Un test :** les deux boutons ont la même taille, leur logo est à la même position horizontale, et leur texte est centré.
- **Régénère** `connexion.png` et `inscription.png`.

## Compte rendu
- Boutons Google/Facebook regroupés dans `BrandSignInButton`, avec les logos officiels inchangés à 24 px, placés à 20 px du bord gauche ; libellés centrés, hauteur de 52 px sur connexion et inscription.
- Ajout du test d’égalité des dimensions et d’alignement des logos et textes. Mise à jour du décompte du test d’inventaire des assets (36, après ajout des deux logos).
- Goldens `connexion.png` et `inscription.png` régénérés et vérifiés.
- Vérifications : `flutter analyze` réussi ; `flutter test --update-goldens --concurrency=1 test/auth_test.dart` réussi (5 tests) ; `flutter test --concurrency=1` réussi (94 tests).
- Aucun changement apporté aux règles de connexion ni aux logos sources.
