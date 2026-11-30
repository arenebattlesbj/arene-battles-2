# F-006 — L'onglet Défis

- **Statut :** Validée par Claude (29 octobre) ; à voir par le fondateur sur l'émulateur
- **Outil :** Copilot
- **Fichiers autorisés :** `apps/mobile/lib/features/challenges/`, `apps/mobile/lib/core/widgets/` (nouveaux composants seulement), `apps/mobile/test/`, une seule ligne de `features/duels/presentation/duel_card.dart` (point 5), et `features/verdict/presentation/ceremony_page.dart` (point 6).
- **À lire :** AGENTS.md, la section 1 de `docs/ce-qui-est-decide.md` (« Des défis partout »), et les écrans 1 et 2 de `__Maquette__/planche-3-moments-et-gloire.png`.

## Objectif
L'endroit où l'on trouve **des défis partout** : chaque défi finit en vote. On revient chaque jour parce que c'est vivant, **pas parce qu'on nous presse** : aucun compte à rebours inventé.

## Contenu attendu
Les données sont simulées : un `FakeChallengeRepository`, et des modèles dans `domain/`.

**1. Le défi flash**
- Une carte avec un `DuelMedia` et l'étiquette « Défi flash · 7 min ». Le temps restant est un **vrai** compte à rebours, calculé à partir de l'heure de fin.
- Le thème « Ta meilleure danse sur Gbê », le bouton orange « Relever le défi » (vers la page Publier), et en petit : « Les 3 meilleures réponses passent au vote du grand direct ».
- Quand le temps est écoulé : « Défi terminé · vote en cours ».

**2. Les quêtes du jour**
- 3 lignes, chacune avec son icône et sa barre de progression : « Voter 3/3 », « Pronostiquer 1/2 », « Partager 0/1 ».
- Une quête finie montre une coche verte.
- La récompense est annoncée : « +flair et 1 gel de série ».

**3. La série**
- L'icône `AreneImages` de la série, avec une lueur orange, et « Série : 12 jours ».
- Les 7 derniers jours en pastilles.
- L'icône du gel de série et « 2 gels », avec une explication d'une ligne : « Un gel protège ta série un jour d'absence ».

**4. La suite**, plus bas dans le même écran, comme sur la planche 3, écran 2
- **Le rendez-vous du dimanche :** une carte photo avec un `DuelMedia`, « Rendez-vous du dimanche · 18 h » et le thème de la semaine, « Ton plus beau coucher de soleil ».
- **« Choisis ton camp » :**
  - une carte coupée en deux, « Team Afrobeats » en orange contre « Team Zinli » en bleu, avec le `VsBadge` ;
  - toucher un côté le sélectionne, puis « Rejoindre Team Zinli » confirme le choix ;
  - en petit : « Tes votes de la semaine comptent pour ton camp ». **Jamais de pays, d'ethnie ni de religion** : c'est déjà le cas des thèmes simulés.

**5. Petite correction du fil** (reste de F-004) : dans `duel_card.dart`, la ligne de règle passe à la ligne. Remplace-la par « Gratuit · 1 voix · le résultat ne s’achète pas ».

**6. Deux retouches de la cérémonie** (relecture de F-005), dans `ceremony_page.dart` :
- **Dans l'ombre**, les deux candidats doivent être **vraiment assombris** (environ 25 % de luminosité). Seul celui que la lumière touche s'éclaire, baigné d'une lueur or. Aujourd'hui, les deux restent presque normaux.
- Les trois couleurs écrites en dur (`Color(0xAAFFC23D)`, `Color(0x44FFC23D)`, `Color(0x00FFC23D)`) passent par `AreneColors.gold.withValues(alpha: …)`. Régénère `ceremonie-ombre.png`.

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Tests :**
  - le compte à rebours affiche le bon temps restant pour une heure de fin donnée ;
  - une quête finie affiche sa coche ;
  - le choix du camp n'est enregistré qu'après « Rejoindre ».
- **Goldens à 390 × 844**, dans `test/goldens/` : `defis.png` (le haut de l'écran) et `defis-suite.png` (le bas, après défilement).

## Compte rendu
- Onglet Défis réalisé avec défi flash et compte à rebours calculé depuis l’échéance, quêtes avec progression, série, rendez-vous du dimanche et choix Team Afrobeats / Team Zinli confirmé explicitement.
- Retouche 5 appliquée : libellé de la règle du vote raccourci à « Gratuit · 1 voix · le résultat ne s’achète pas ».
- Retouche 6 appliquée : candidats assombris à 25 % dans l’ombre, lumière dorée sur le candidat éclairé, couleurs du halo via `AreneColors.gold`.
- Goldens `defis.png` et `defis-suite.png` produits ; `ceremonie-ombre.png` régénéré. Goldens de duel actualisés pour le nouveau libellé.
- Vérifications : `flutter analyze` réussi ; `flutter test --concurrency=1` réussi (34 tests).
- Aucune construction Android, aucun `flutter run` et aucune commande Git exécutés.

## Relecture de Claude (29 octobre)
Validée. Les goldens sont conformes à la planche 3, écrans 1 et 2. Les retouches 5 et 6 sont faites (ligne de règle raccourcie ; candidats à 25 % dans l'ombre ; plus de couleur en dur dans la cérémonie). À juger sur l'émulateur : l'assombrissement de l'ombre paraît encore léger dans l'image fixe.
