# F-009 — Saisons, classement et générique de fin de saison

- **Statut :** Validée par Claude (29 octobre)
- **Outil :** Copilot
- **Fichiers autorisés :**
  - `apps/mobile/lib/features/seasons/` (à créer) ;
  - l'onglet Duels (`features/duels/presentation/duels_page.dart`), pour ses sous-onglets ;
  - `apps/mobile/lib/core/` : un nouveau fichier de format des nombres, et des composants nouveaux ;
  - `features/live/presentation/live_page.dart` (point 5) ;
  - `apps/mobile/lib/app/router.dart` (ajout des routes) ;
  - `apps/mobile/test/`.
- **À lire :**
  - AGENTS.md ;
  - `docs/maquette/relecture-planches.md` (planche 3 : les tribus portent le nom de leur créateur) ;
  - `__Maquette__/planche-3-moments-et-gloire.png`, écran 9 ;
  - `__Maquette__/planche-1-ecrans-corriges.png`, écran 9 ;
  - la section 1 de `docs/ce-qui-est-decide.md` (« Le générique de fin de saison »).

## Objectif
Suivre la saison comme un tournoi, voir qui domine, et vivre **le générique de fin de saison**, où le nom de chaque votant défile. Les données sont simulées (`FakeSeasonRepository`).

## Contenu attendu

**1. L'onglet Duels** reçoit trois sous-onglets en pilules : **En cours** (la liste actuelle) · **Saison** · **Classement**.

**2. Saison** (planche 3, écran 9)
- **L'en-tête :** « Saison 1 · Les Voix de Cotonou », l'emplacement « Présentée par VOTRE MARQUE » et « Semaine 2 sur 8 ».
- **Le tableau à élimination :**
  - 8 créateurs, puis 4, puis 2, puis le trophée doré `AreneImages` du champion de saison ;
  - chaque créateur avec son avatar et son emblème ;
  - un match joué montre son vainqueur, avec une petite coupe ivoire ;
  - le match en cours porte la pastille « En direct », qui mène à `/direct/1` ;
  - le prochain match affiche « Samedi 20 h » et un bouton « Me le rappeler ».
- **Le classement des tribus :** « Tribu Zenith », « Tribu Nova »… (le nom de leur créateur), avec les supporters actifs et l'énergie de la saison. Il compte **la participation, pas seulement les dépenses**.
- **La saison précédente :** la championne de la Saison 0 en or, avec un bouton « Revoir le générique ».

**3. Classement** (planche 1, écran 9)
- Les filtres Général · Créateurs · Communautés, puis les talents : Danse · Musique · Humour · Mode · Cuisine.
- Les 10 premiers : le rang, l'avatar, le nom, l'emblème et les points. Seul le champion de saison porte la couronne dorée.

**4. Le générique de fin de saison** (`/generique/:saison`)
- Plein écran, sur le fond `AreneImages` de la cérémonie, avec un défilement lent et automatique, comme au cinéma.
- Dans l'ordre : « Une saison écrite par 48 213 voix », la championne (en or), les créateurs, le Jury du Peuple, les records (« Le plus grand cri : Tribu Nova »), puis « Ils ont voté » et une longue liste de pseudos.
- **Le pseudo de la personne connectée passe en or** quand il arrive.
- Un bouton « Partager : mon nom est dans le générique ». Pour l'instant, il affiche « Le partage arrive bientôt ».
- Si le téléphone demande moins d'animations : une liste fixe, sans défilement automatique.

**5. Les nombres en français** (reste de F-008)
- Crée `core/format/nombres.dart`, avec par exemple `formatCompact(3200)` qui donne « 3,2 k » et `formatCompact(1200000)` qui donne « 1,2 M », plus un format complet avec espaces (« 12 418 »).
- Utilise-le partout où un nombre est affiché, notamment dans le grand direct (« 3.2 K » devient « 3,2 k »).
- Dans `live_page.dart`, remplace les 4 couleurs écrites en dur (`Color(0x..01070F)`) par `AreneColors.abyss.withValues(alpha: …)`.

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Tests :**
  - `formatCompact` et le format complet, en français ;
  - le tableau avance bien d'un tour quand un match a un vainqueur ;
  - le classement des tribus trie d'abord par participation ;
  - le pseudo de la personne connectée est en or dans le générique.
- **Goldens à 390 × 844**, dans `test/goldens/` : `saison.png`, `classement.png` et `generique.png`.

## Compte rendu
- Ajout des sous-onglets « En cours », « Saison » et « Classement », du tableau à élimination directe, du classement des tribus par participation, du top 10 et du générique de fin de saison simulés.
- Les créateurs, les tribus, les points et les votants sont des données de démonstration ; le générique défile lentement et reste fixe si les animations sont réduites. Le pseudo MayaStyle est mis en or.
- Ajout de `formatCompact` et `formatNumber` en français ; les compteurs du grand direct utilisent désormais la notation compacte française. Les quatre nuances du fond du direct sont dérivées de `AreneColors.abyss`.
- Goldens produits à 390 × 844 : `saison.png`, `classement.png` et `generique.png`.
- Vérifications : `flutter analyze` réussi ; `flutter test --concurrency=1` réussi (51 tests). Les parcours ciblés saison, classement, générique et direct ont aussi réussi.
- Aucune commande Git, aucun `flutter run` ni construction Android.
- Reprise après relecture : les six corrections visuelles sont intégrées. Le classement a sa bannière de saison, ses lignes aérées avec rang orange et anneau lumineux, et ses filtres de talent défilent sur une seule ligne. La saison présente un arbre de tournoi dessiné avec `CustomPainter`, ses liaisons bleues, le trophée et le titre dans une pilule lumineuse ; le contenu tient à 390 px.
- Goldens `classement.png` et `saison.png` régénérés ; `flutter analyze` réussi ; `flutter test --concurrency=1` réussi (51 tests), ainsi que le test ciblé saison/classement/générique (5 tests).
- Différence visuelle restante : les avatars du classement et les nœuds du tournoi affichent des initiales plutôt que les portraits de la maquette ; les données simulées ne fournissent pas ces portraits.

## Relecture de Claude (29 octobre)
Le contenu et les règles sont bons : 51 tests réussis (selon Copilot), plus aucune couleur en dur, nombres en français, tribus au nom de leur créateur, générique avec le pseudo en or. **Mais le rendu n'est pas fidèle à la maquette.** Le fondateur te joint les images `__Maquette__/ecrans/p1-09-classement.png` et `__Maquette__/ecrans/p3-09-saisons.png` : reproduis-les à la lettre.

**Classement**, comparé à `p1-09-classement.png` :
1. En haut, la **bannière de saison** : une carte avec le trophée doré `AreneImages`, « Saison 1 · Les Voix de Cotonou » et les dates. Elle manque.
2. **Des lignes beaucoup plus grandes et aérées** : le rang en grand chiffre orange, un avatar rond d'environ 44 px **entouré d'un anneau lumineux**, le nom en gras plus grand, les points en dessous, et la couronne dorée à droite pour le premier.
3. Les puces de talent tiennent sur **une seule ligne qui défile horizontalement** : aujourd'hui, « Cuisine » passe à la ligne.

**Saison**, comparé à `p3-09-saisons.png` :
4. Le tableau est un **arbre visuel** : 8 avatars ronds en haut, reliés par des **lignes lumineuses bleues** à 4, puis à 2, puis au **trophée doré** en bas. Ce ne sont pas des cartes en colonnes. Dessine les lignes avec un `CustomPainter`.
5. **Rien ne doit dépasser** de l'écran à 390 px : aujourd'hui, la colonne « Demi-finales » est coupée à droite.
6. Le titre « Saison 1 · Les Voix de Cotonou » est dans une **pilule au contour lumineux**, comme sur l'image.

Ensuite, régénère `classement.png` et `saison.png`. Dans le compte rendu, liste les différences qui restent avec les images, puis passe la fiche à « À relire ».

**Seconde relecture de Claude :** fidèle aux images jointes (comparaison côte à côte) : bannière de saison avec trophée, rangs en grands chiffres orange, avatars à anneau lumineux, couronne du premier, talents sur une ligne ; arbre lumineux 8 → 4 → 2 → trophée, pilule de titre, plus rien ne dépasse. Seule différence : les photos (initiales en attendant).
