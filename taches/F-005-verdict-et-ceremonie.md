# F-005 — L'Heure du Verdict, la cérémonie et la voix décisive

- **Statut :** Validée par Claude (29 octobre) ; 2 retouches passent dans F-006
- **Outil :** Copilot
- **Fichiers autorisés :** `apps/mobile/lib/features/verdict/` (à créer), `apps/mobile/lib/app/router.dart` (ajout des routes seulement), le bouton « Voir les détails » de la carte « L'Heure du Verdict » dans `features/home/presentation/home_page.dart` (seulement sa navigation), `apps/mobile/lib/core/widgets/` (nouveaux composants seulement), `apps/mobile/test/`.
- **À lire :**
  - AGENTS.md ;
  - la section 1 de `docs/ce-qui-est-decide.md` (« Les moments forts ») ;
  - `__Maquette__/planche-3-moments-et-gloire.png`, écrans 3, 4 et 5 ;
  - `__Maquette__/planche-2-parcours-du-vote.png`, écrans 7 et 8.

## Objectif
**Le moment le plus fort d'Arène**, vécu par tous à la même seconde : on doit avoir le cœur qui bat et **crier**. Il n'y a pas encore de serveur : l'heure de départ et le verdict sont simulés. Mais la séquence est **déterministe** : avec la même heure de départ et le même verdict, tous les téléphones jouent exactement la même chose au même instant.

## Contenu attendu

**1. Le domaine**, dans `features/verdict/domain/`, en règles pures et testables
- `Verdict` : le gagnant, le perdant, l'écart de voix (par exemple 214) et le camp de chacun.
- `CeremonyTimeline` : une **fonction pure** qui, pour un temps écoulé en millisecondes, renvoie la phase (nominés, ombre, silence, boum, fin) et, pendant l'ombre, la position de la lumière (0 = candidat de gauche, 1 = celui de droite). La lumière va de l'un à l'autre, **s'emballe, ralentit, hésite**, s'attarde sur le perdant, puis **tombe sur le gagnant**. Elle ne dépend que du temps et du verdict : aucun hasard.
- Les durées sont dans `tokens.dart` : nominés 4 s, ombre 7 s, silence 1 s, puis le boum.

**2. La cérémonie** (`/ceremonie/:duelId`), en plein écran, sans barre du bas, sur le fond `AreneImages` de la cérémonie
1. **Les nominés :**
   - « Le verdict, présenté par » et un emplacement « VOTRE MARQUE » pour le sponsor ;
   - les deux finalistes (`DuelMedia`, nom, emblème, camp) ;
   - « Le Jury du Peuple a choisi », avec 7 petits avatars ronds.
2. **Dans l'ombre :**
   - les deux candidats assombris, et un faisceau de lumière dorée qui suit la `CeremonyTimeline` ;
   - la consigne « Garde le doigt sur ton favori ». Le spectateur appuie et garde le doigt sur l'un des deux.
   - À chaque passage de la lumière, le téléphone vibre (`HapticFeedback.selectionClick`, sans nouvelle dépendance).
3. **Le silence :** une seconde de noir complet.
4. **Le boum :**
   - un éclair blanc bref, puis le nom du gagnant en grand, en or, avec sa photo et l'étiquette « Réaction en direct » ;
   - des confettis dorés, 120 au plus, dessinés en `CustomPainter` dans un `RepaintBoundary`, sans flou ;
   - « Il a manqué 214 voix à Zenith ».
   - Si le spectateur a gardé le doigt sur le gagnant jusqu'au bout : « Tu y as cru jusqu'au bout · +40 flair », en or.
- **Le bouton « Continuer »** mène à la voix décisive si le spectateur avait voté pour le gagnant, sinon à l'Heure du Verdict.
- **Moins d'animations :** si le téléphone le demande (`MediaQuery.disableAnimations`), on passe directement au résultat, avec un simple fondu.

**3. L'Heure du Verdict** (`/verdict`), planche 2, écran 7. On y arrive par le bouton « Voir les détails » de l'accueil.
- Le trophée `AreneImages` de l'Heure du Verdict avec sa lueur or, et « Tous les duels du jour révélés · 21 h ».
- « Mes duels du jour » : chaque ligne montre la catégorie, les deux noms et une pastille du gagnant, à la couleur de son camp et avec son nom. Toucher une ligne ouvre sa cérémonie.
- En bas : « Tu avais vu juste 2 fois sur 3 · +40 flair ».

**4. La voix décisive** (`/voix-decisive/:duelId`), planche 2, écran 8
- Une couronne dorée, puis « Nova gagne avec 214 voix d'avance ! » et « Ta voix a tenu. ».
- Le badge `AreneImages` « Voix décisive », avec sa lueur or.
- Le bouton « Partager sur WhatsApp » : pour l'instant, il affiche « Le partage arrive bientôt ». Pas de nouvelle dépendance.

**5. Les données :** `FakeVerdictRepository`, avec les 3 duels du jour et leurs verdicts. L'heure de départ de la cérémonie, c'est maintenant plus 2 secondes.

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Tests de `CeremonyTimeline` :**
  - les phases arrivent dans l'ordre ;
  - la lumière finit sur le gagnant ;
  - deux appels avec le même temps donnent le même résultat (déterministe) ;
  - pendant l'ombre, elle passe au moins 6 fois d'un candidat à l'autre.
- **Tests de widgets :**
  - garder le doigt sur le gagnant affiche « +40 flair » ;
  - le bouton « Voir les détails » ouvre `/verdict`.
- **Goldens à 390 × 844** (on avance le temps avec `tester.pump`), dans `test/goldens/` : `verdict-heure.png`, `ceremonie-nomines.png`, `ceremonie-ombre.png`, `ceremonie-boum.png` et `voix-decisive.png`.

## Compte rendu
- Timeline pure et déterministe créée : nominés, ombre, silence, boum et fin ; lumière testée pour ses allers-retours et son arrivée sur le gagnant.
- Cérémonie plein écran réalisée avec maintien du favori, retours haptiques, confettis dessinés et mode animations réduites.
- Heure du Verdict, voix décisive, dépôt simulé de trois duels et navigation depuis le bouton d’accueil ajoutés.
- Cinq goldens à 390 × 844 générés dans `apps/mobile/test/goldens/`.
- Vérifications : `flutter analyze` réussi ; `flutter test --concurrency=1` réussi (30 tests).
- Aucune construction Android, aucun `flutter run` et aucune commande Git exécutés.

## Relecture de Claude (29 octobre)
Validée. Vérifié : la séquence ne dépend d'aucun hasard ni de l'horloge (`ceremony_timeline.dart`) ; vibration, mode « moins d'animations » et confettis dans un `RepaintBoundary` présents. Les goldens sont conformes aux planches : Heure du Verdict avec les gagnants aux couleurs de leur camp, nominés avec sponsor et Jury du Peuple, boum « NOVA » en or avec confettis et « Il a manqué 214 voix à Zenith », voix décisive avec le badge. Tests non relancés pour ménager la mémoire (Copilot : 30 réussis).
Deux retouches, confiées à F-006 : (1) dans l'ombre, les candidats doivent être vraiment assombris, seul celui que la lumière touche s'éclaire en or ; (2) trois couleurs écrites en dur (`Color(0x..FFC23D)`) dans `ceremony_page.dart` doivent passer par `AreneColors.gold.withValues(alpha: …)`.
