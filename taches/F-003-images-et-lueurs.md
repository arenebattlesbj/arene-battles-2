# F-003 — Brancher les images et leurs lueurs

- **Statut :** Validée par Claude (29 octobre) ; les animations « respire » et « reflet » passent dans la fiche de la vitrine
- **Outil :** Copilot
- **Fichiers autorisés :** `apps/mobile/lib/core/design/arene_images.dart` (à créer), `apps/mobile/lib/core/widgets/glow_image.dart` (à créer), `apps/mobile/pubspec.yaml` (section `flutter:` → `assets:` seulement), `apps/mobile/test/`.
- **Ne modifie pas** `apps/mobile/assets/images/` : ces fichiers sont produits par le script `art/images/preparer.py`.
- **À lire :** AGENTS.md, la planche `__Maquette__/planche-3-moments-et-gloire.png` (vitrine, badges, boutique).

## Objectif
Rendre disponibles dans le code toutes les images déjà préparées (coupes, cadeaux, badges, icônes, emblèmes, fonds), et leur donner la **lueur néon** des maquettes. Cette lueur est dessinée par Flutter : les images n'en ont plus.

## Contenu attendu

**1. Les assets.** Déclare dans `pubspec.yaml` les dossiers `assets/images/coupes/`, `cadeaux/`, `badges/`, `icones/`, `emblemes/` et `fonds/`. Le dossier `logo/` sert seulement à l'icône Android, plus tard.

**2. `AreneImages`** (`core/design/arene_images.dart`) : une classe de constantes, un chemin par fichier. Elle est regroupée par famille (`AreneImages.cadeaux.tambour`, `AreneImages.coupes.championSaison`…), ou bien en constantes simples, au choix. Les fichiers existants :
- `coupes/` : `vainqueur-bataille`, `coupe-supporters`, `champion-saison`, `heure-du-verdict` ;
- `cadeaux/` : `applaudissements`, `tambour`, `flamme-du-camp`, `projecteur`, `ola`, `echarpe`, `couronne`, `trophee-or`, `grande-arene` ;
- `badges/` : `createur-premiere-victoire`, `createur-remontee`, `createur-invaincu`, `votant-voix-decisive`, `votant-serie`, `votant-oracle`, `tribu-plus-grand-cri`, `tribu-championne`, `tribu-fidele` ;
- `icones/` : `piece-credit`, `vote`, `defi-flash`, `serie`, `gel-de-serie`, `flair` ;
- `emblemes/` : `createur`, `votant`, `champion` ;
- `fonds/` : `lancement`, `ceremonie`.

Tous sont au format `.webp`.

**3. `GlowImage`** (`core/widgets/glow_image.dart`) : affiche une de ces images avec sa lueur.
- **Paramètres :** l'image, la taille, la couleur de la lueur (or par défaut ; orange ou bleu pour un camp), l'intensité, et `verrouille` pour un badge pas encore gagné (gris, sans lueur, légèrement transparent).
- **La lueur :** un `RadialGradient` doux derrière l'image, de la couleur choisie. Pas de `ImageFilter.blur` sur de grandes surfaces : trop lourd pour un téléphone de 3 Go.
- **L'animation (facultative, désactivée par défaut) :** `respire` (la lueur pulse doucement) et `reflet` (une bande de lumière balaie l'image toutes les 3 s). Durées dans `tokens.dart`. Tout s'arrête si le téléphone demande moins d'animations (`MediaQuery.disableAnimations`).
- Utilise `cacheWidth` et `cacheHeight` sur l'image, pour ne pas charger en mémoire plus grand que l'affichage.

## Vérification
- `flutter analyze` sans problème ; un test vérifie que chaque chemin de `AreneImages` existe dans `assets/`.
- **Un test golden** à 390 × 844, `test/goldens/images.png` : une vitrine avec les 3 coupes en lueur or, une grille avec les 9 cadeaux, une rangée de badges dont 3 verrouillés, et les 6 icônes. Claude le compare à la planche 3.

## Compte rendu
Les 33 images WebP des six familles sont déclarées dans les assets Flutter et accessibles par constantes regroupées dans `AreneImages`. `GlowImage` applique une lueur radiale légère avec couleur et intensité configurables, réduit les images verrouillées en niveaux de gris et en opacité, et limite leur décodage à la taille d’affichage. Les animations facultatives ne sont pas activées ni ajoutées.

Le test vérifie que chaque chemin est chargeable depuis `rootBundle`. Le golden `test/goldens/images.png` présente les trois coupes, les neuf cadeaux, neuf badges dont trois verrouillés et les six icônes à 390 × 844.

Vérifications : `flutter analyze` — aucun problème ; `flutter test --update-goldens` — réussi ; `flutter test` — 8 tests réussis. Aucun build Android ni dépendance ajoutée. Le hot restart et le hot reload via DTD ont été tentés, mais ont expiré sans réponse.

## Relecture de Claude (29 octobre)
Validée : analyse sans problème, 8 tests réussis (vérifiés), golden conforme (coupes en lueur or, 9 cadeaux, badges verrouillés en gris, icônes). Les animations « respire » et « reflet » n'ont pas été écrites. Elles seront demandées dans la fiche de la vitrine et du badge gagné, où elles servent.
