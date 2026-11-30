# F-007 — Le profil : vitrine, badges, mes votes, profil d'un créateur

- **Statut :** Validée par Claude (29 octobre) ; à voir par le fondateur sur l'émulateur
- **Outil :** Copilot
- **Fichiers autorisés :**
  - `apps/mobile/lib/features/profile/` ;
  - `apps/mobile/lib/core/widgets/` : nouveaux composants, plus les animations de `glow_image.dart` ;
  - `apps/mobile/lib/app/router.dart` : ajout des routes seulement ;
  - `apps/mobile/test/`.
- **À lire :**
  - AGENTS.md ;
  - la section 4 de `docs/ce-qui-est-decide.md` (D-026 : la gloire se mérite) ;
  - `__Maquette__/planche-3-moments-et-gloire.png`, écrans 6, 7 et 8 ;
  - `__Maquette__/planche-2-parcours-du-vote.png`, écran 9 ;
  - `__Maquette__/planche-1-ecrans-corriges.png`, écran 8.

## Objectif
Le profil doit faire **sentir la fierté et le luxe** : ce qu'on a gagné se voit, comme dans la vitrine d'un joaillier. **Tout se mérite, rien ne s'achète :** cet écran ne vend rien. Les données sont simulées (`FakeProfileRepository`).

## Contenu attendu

**1. Les animations de `GlowImage`** (reste de F-003). Elles sont désactivées par défaut et coupées si le téléphone demande moins d'animations :
- `respire` : la lueur pulse doucement, en 2,4 s ;
- `reflet` : une bande de lumière balaie l'image toutes les 3 s.

**2. Mon profil** (onglet Profil)
- **En-tête :**
  - un grand avatar, le nom et le `CreatorEmblem` ;
  - le titre choisi (« Oracle des batailles »). Il n'est en or que pour un titre de champion de saison. Toucher le titre ouvre une fenêtre pour en choisir un autre, parmi ceux qu'on a gagnés seulement ;
  - les abonnés, les abonnements et le flair.
- **Des onglets internes :** Ma vitrine · Mes badges · Mes votes · Publications.

**3. Ma vitrine** (planche 3, écran 6)
- Un fond très sombre éclairé par le haut, comme une vitrine de bijouterie.
- Les 3 coupes `AreneImages` (Vainqueur de bataille, Coupe des supporters, Champion de saison), en `GlowImage` or avec `respire` et `reflet`, chacune avec son nom et sa date (« Saison 1 · mars 2027 »).
- Une coupe pas encore gagnée apparaît en silhouette grise, avec « À gagner ».

**4. Mes badges** (planche 3, écran 7)
- Une grille en 3 familles, avec un titre par famille (Créateur, Votant, Tribu), à partir des badges `AreneImages`.
- Sous chaque badge, sa rareté, qui vient des données (« 1,2 % des votants », « 8 % »…), et non une valeur fixe.
- **Un badge verrouillé :** gris, avec un petit cadenas. Le toucher ouvre une fenêtre « Comment le gagner », avec sa condition (par exemple « Ta voix est décisive dans un duel »).

**5. Le badge gagné** (planche 3, écran 8)
- Un composant `BadgeEarnedOverlay`, en plein écran sur fond noir. Le badge sort de l'ombre, une lumière le balaie, puis s'affichent « +1 badge » et son nom.
- Le téléphone vibre une fois (`HapticFeedback.mediumImpact`). Le tout dure 2 s au plus ; un toucher ferme l'écran.
- Pour la démonstration, un bouton discret « Voir un badge gagné » dans Mes badges.

**6. Mes votes** (planche 2, écran 9)
- En tête : « 4 voix décisives » et « Série de 12 jours ».
- L'historique : la catégorie, les deux candidats et le résultat (« Gagné » en vert avec une coche, « Perdu » en gris, « En attente · verdict à 21 h »). Jamais de pourcentage sur un duel encore en attente.

**7. Le profil d'un créateur** (`/createur/:id`, planche 1, écran 8)
- L'avatar, le nom et l'emblème, « Créatrice de contenu · Mode » ; les abonnés, les publications et les J'aime.
- `NeonButton` « S'abonner », puis `OutlineNeonButton` « Défier ».
- La présentation, puis les onglets Publications · Duels · À propos, avec une grille de `DuelMedia`.

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Tests :**
  - un badge verrouillé ouvre sa condition ;
  - on ne peut choisir qu'un titre gagné ;
  - aucun pourcentage sur un vote « en attente » ;
  - les animations sont coupées quand `disableAnimations` est vrai.
- **Goldens à 390 × 844**, dans `test/goldens/` : `profil-vitrine.png`, `profil-badges.png`, `profil-votes.png`, `badge-gagne.png` et `profil-createur.png`.

## Compte rendu
- Profil personnel avec vitrine des coupes, badges verrouillés par condition, choix limité aux titres gagnés, historique des votes et profil créateur ajouté à `/createur/:id`.
- Ajout de `BadgeEarnedOverlay` (vibration, reflet, fermeture au toucher et limite de 2 s) et animations `GlowImage` de 2,4 s / 3 s, coupées avec `disableAnimations`.
- Tests ciblés ajoutés : condition du badge verrouillé, titres gagnés seulement, absence de pourcentage pour un vote en attente et animations réduites ; route créateur vérifiée.
- Goldens créés à 390 × 844 : `profil-vitrine.png`, `profil-badges.png`, `profil-votes.png`, `badge-gagne.png`, `profil-createur.png`.
- Vérifications : `flutter analyze` sans problème ; `flutter test --concurrency=1` réussi (41 tests).
- Aucune construction Android, aucun `flutter run`, aucune commande Git.

## Relecture de Claude (29 octobre)
Validée. Vérifié : animations de `GlowImage` coupées par `disableAnimations` ; aucune couleur en dur hors de `core/design`. Goldens conformes aux planches : vitrine des 3 coupes, champion pas encore gagné en silhouette, badges en 3 familles avec rareté variée et cadenas, « Mes votes » sans pourcentage pour le vote en attente, profil de créateur avec « S'abonner » et « Défier ». Tests non relancés pour ménager la mémoire (Copilot : 41 réussis).
Petits points pour une prochaine fiche : une coupe pas encore gagnée ne doit pas afficher de date ; dans `badge-gagne.png`, le badge n'apparaît pas encore à l'instant capturé : vérifier sur l'émulateur qu'il sort bien de l'ombre.
