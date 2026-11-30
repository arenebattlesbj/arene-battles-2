# F-004 — Le fil des duels et le vote (le cœur)

- **Statut :** Validée par Claude (29 octobre) ; à voir par le fondateur sur l'émulateur
- **Outil :** Copilot
- **Fichiers autorisés :** `apps/mobile/lib/features/duels/` et `apps/mobile/lib/features/home/` (création et modification), `apps/mobile/lib/core/widgets/` (nouveaux composants partagés seulement), `apps/mobile/test/`.
- **À lire :**
  - AGENTS.md ;
  - `docs/maquette/relecture-planches.md` (corrections de la planche 2) ;
  - `__Maquette__/planche-1-ecrans-corriges.png`, écran 3 (accueil) ;
  - `__Maquette__/planche-2-parcours-du-vote.png`, écrans 1 à 4.

## Objectif
Le vote est le cœur d'Arène : il doit être **simple, juste et fier**. Cette fiche couvre l'accueil, avec le fil des duels, et le parcours complet d'un vote : choisir, voter, voir sa voix enregistrée, puis la tendance. Il n'y a pas encore de serveur : les données sont simulées, mais le code est organisé pour qu'on branche le vrai serveur plus tard sans tout réécrire.

## Contenu attendu

**1. L'organisation**
- `features/duels/domain/` : les modèles `Duel` (question, catégorie, les deux candidats avec nom, camp A ou B et emblème, nombre de votants, heure du verdict) et `VoteState` (aucun choix → candidat choisi → envoi → voix enregistrée, avec l'heure, le numéro de reçu et la tendance). Ce sont des règles pures, sans Flutter.
- `features/duels/data/` : une interface `DuelRepository`, et pour l'instant un `FakeDuelRepository` en mémoire. Il renvoie 5 duels d'exemple, simule 400 ms de réseau et **refuse un second vote sur le même duel**.
- `features/duels/presentation/` : les widgets et l'état, avec Riverpod.
- `features/duels/duels.dart` : le seul fichier que les autres fonctionnalités ont le droit d'importer. L'accueil importe ce fichier, jamais l'intérieur du dossier.

**2. La carte duel (`DuelCard`)**, fidèle à la planche 2
- **Avant le vote** :
  - les deux candidats côte à côte, de même taille, avec le camp A orange à gauche, le camp B bleu à droite et le `VsBadge` au centre ;
  - sous chaque candidat, son nom, son emblème et « Camp Orange » ou « Camp Bleu » ;
  - « 12 418 votants · verdict à 21 h », puis la ligne « Gratuit · 1 voix par personne · le résultat ne s'achète pas » ;
  - le bouton neutre « Choisis ton favori ». **Aucun pourcentage.**
- **Le candidat choisi** : on touche une moitié. Elle s'illumine de la couleur de son camp, l'autre s'assombrit, et le bouton devient un `CampButton` **plein** : « Voter pour Nova » en bleu, ou « Voter pour Zenith » en orange. On peut encore changer d'avis en touchant l'autre moitié.
- **L'envoi** : le bouton affiche « Envoi… ». La confirmation n'arrive **qu'après** la réponse du dépôt : jamais avant.
- **La voix enregistrée** :
  - une coche verte, « Voix enregistrée · 20 h 41 · reçu n° 48 213 », et un badge « Tu as voté » sur la moitié choisie ;
  - puis la tendance enfin visible : une barre **orange à gauche, bleue à droite** avec les deux pourcentages, et « Résultat officiel à 21 h » ;
  - la carte est verrouillée : impossible de voter une seconde fois.
- **En cas d'erreur** du dépôt : un message en rouge erreur, avec un texte, et le bouton « Réessayer ».
- **Les photos des candidats :** il n'y a pas encore de photos. Utilise un composant `DuelMedia` qui affichera une image quand elle existera. En attendant, il montre un dégradé de la couleur du camp et l'initiale du candidat en grand, façon néon.

**3. Le pronostic (`PronosticCard`)**, planche 2, écran 4
- « Qui va gagner ? », avec les deux candidats, « +20 flair si tu as raison », « Jamais d'argent en jeu » et le bouton « Faire mon pronostic ».
- Une fois le pronostic fait : « Pronostic enregistré · verdict à 21 h ».

**4. L'accueil (`home_page`)**, planche 1, écran 3
- **En haut :** le petit `AreneLogo`, la loupe et la cloche ; puis les onglets « Pour toi · Tendances · Suivis », avec l'onglet actif en pilule orange.
- **La carte « L'Heure du Verdict »** : fond orange profond, le trophée `AreneImages` de l'Heure du Verdict avec sa lueur or, « Résultats officiels à 21 h » et un bouton « Voir les détails » (qui ne fait rien pour l'instant).
- **Le fil :** une liste verticale qui alterne des `DuelCard`, une `PronosticCard` et des publications simples. Une publication montre l'avatar, le nom avec son emblème, le texte, un `DuelMedia`, J'aime et Commentaires, et un bouton principal orange **« Défier »**.

**5. L'onglet Duels** : la liste des duels en cours, avec les mêmes `DuelCard`.

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Tests du domaine :**
  - aucun pourcentage n'est visible avant la voix enregistrée ;
  - un second vote est refusé ;
  - on peut changer de candidat avant d'envoyer, mais plus après.
- **Tests de widgets :**
  - toucher Nova rend le bouton bleu « Voter pour Nova » ;
  - la confirmation n'apparaît qu'après la réponse du dépôt ;
  - une erreur affiche « Réessayer ».
- **Goldens à 390 × 844**, dans `test/goldens/` : `accueil.png`, `duel-avant.png`, `duel-choix.png`, `duel-vote.png` et `pronostic.png`. Claude les compare aux planches 1 et 2.

## Compte rendu
- Fil d’accueil et onglet Duels réalisés avec le dépôt simulé, le parcours de vote et le pronostic.
- Tendance masquée avant l’enregistrement du vote ; choix modifiable avant l’envoi, puis verrouillé après confirmation. Les erreurs permettent de réessayer.
- Cinq goldens à 390 × 844 générés dans `apps/mobile/test/goldens/`.
- Tests de navigation et d’authentification adaptés à l’accueil F-004.
- Vérifications : `flutter analyze` réussi ; `flutter test --concurrency=1` réussi (21 tests).
- Aucune construction Android, aucun `flutter run` et aucune commande Git exécutés.

## Relecture de Claude (29 octobre)
Validée. Vérifié dans le code : l'accueil n'importe que `features/duels/duels.dart` ; la tendance n'est visible qu'une fois la voix enregistrée (`trendVisible`) ; le dépôt refuse un second vote ; aucune couleur en dur. Les 5 goldens sont conformes aux planches 1 et 2 : aucun pourcentage avant le vote, Nova qui s'illumine en bleu et bouton bleu plein « Voter pour Nova », reçu vert et « Tu as voté », tendance orange à gauche et bleue à droite, pronostic sans argent. Tests non relancés pour ménager la mémoire (Copilot : 21 réussis).
À reprendre dans une prochaine fiche : la ligne de règle passe à la ligne (« pas » tout seul). Raccourcir en « Gratuit · 1 voix · le résultat ne s'achète pas ».
