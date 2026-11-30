# F-008 — Le grand direct

- **Statut :** Validée par Claude (29 octobre) ; à voir par le fondateur sur l'émulateur
- **Outil :** Copilot
- **Fichiers autorisés :** `apps/mobile/lib/features/live/` (à créer), `apps/mobile/lib/app/router.dart` (ajout des routes seulement), la carte « grand direct » de l'accueil (seulement sa navigation), `apps/mobile/lib/core/widgets/` (nouveaux composants seulement), `apps/mobile/test/`, et deux petits points du profil (point 6).
- **À lire :**
  - AGENTS.md ;
  - la section 3 de `docs/ce-qui-est-decide.md` (le format en 3 manches, l'énergie, D-010, D-012, D-022) ;
  - `docs/maquette/relecture-planches.md` (planche 2, écran 5 : les jauges d'énergie et la barre du bas masquée) ;
  - `__Maquette__/planche-2-parcours-du-vote.png`, écrans 5 et 6.

## Objectif
Une bataille en direct entre Zenith (camp A, orange) et Nova (camp B, bleu). **Le créateur occupe tout l'écran, l'arène est le cadre** (D-022). On doit sentir la foule. **Le vote reste caché jusqu'au moment de vérité** (D-010). L'énergie et les cadeaux font vibrer l'arène, mais ne touchent **jamais** le résultat (D-012).

Il n'y a pas encore de vidéo ni de serveur. Le déroulé est simulé par un `FakeLiveRepository` : un flux d'événements qui imite ceux du serveur (début de passage, ouverture du vote, ticks d'énergie, cadeau confirmé, fermeture du vote). L'écran ne fait **que réagir à ces événements**, comme il le fera avec le vrai serveur.

## Contenu attendu

**1. L'écran du direct** (`/direct/:id`), en plein écran, **sans barre du bas**
- **Le fond :** la vidéo du créateur qui passe. Pour l'instant, c'est un `DuelMedia` en plein écran, de la couleur de son camp.
- **En haut :**
  - une flèche retour et la pastille « EN DIRECT » ;
  - « Manche 2 sur 3 » et le chrono du passage ;
  - le nombre de spectateurs ;
  - les points des deux créateurs, chacun avec son nom.
- **Les jauges d'énergie**, sur les bords gauche et droit : « Camp Zenith » en orange, « Camp Nova » en bleu, avec leurs paliers à 25, 50, 75 et 100 %. Quand un palier est franchi, la tribune de ce camp s'illumine un court instant.
- **Le bouton tambour**, en orange lumineux : chaque toucher fait monter l'énergie de son camp, avec une petite vibration. On choisit son camp une fois, au début.
- **Les réactions rapides**, une rangée d'icônes. Pas de discussion libre.
- **Le bouton « Cadeaux »** ouvre un panneau avec les cadeaux `AreneImages` et leur prix en FCFA. Pour chaque cadeau, son effet sur l'énergie est affiché avant l'achat (« +5 % d'énergie pour ton camp »), avec la phrase « Les cadeaux font vibrer l'arène, jamais gagner ». Le cadeau gratuit offert par le sponsor est en premier.
- **Un cadeau confirmé** s'envole vers le créateur en `GlowImage`. La Grande Arène déclenche en plus un court éclat de lumière sur tout l'écran.

**2. Le vote pendant le direct** (planche 2, écran 6), à l'ouverture du vote
- « Vote ouvert · 60 s », avec le vrai temps restant, et deux grands boutons **de même taille** : « Voter pour Zenith » (orange) et « Voter pour Nova » (bleu).
- **Seulement le nombre de votants**, jamais qui mène. La ligne « Le résultat reste secret jusqu'au moment de vérité ».
- Après le vote : « Voix enregistrée », et les boutons verrouillés. À la fermeture : « Moment de vérité », avec un bouton qui mène à la cérémonie de F-005.

**3. L'entrée :** la carte « grand direct » de l'accueil, ou un nouvel élément « En direct » dans l'onglet Duels, mène à `/direct/1`.

**4. Les règles dans le code**
- L'énergie et les points sont deux états séparés. Aucun code de l'énergie ou des cadeaux ne touche les points.
- Le tambour est limité à 10 coups par seconde, comme sur le serveur.

**5. La performance :** la jauge et le tambour se redessinent sans reconstruire tout l'écran (`RepaintBoundary`, `ValueListenableBuilder`). Les ticks d'énergie arrivent plusieurs fois par seconde.

**6. Deux petits points du profil** (relecture de F-007)
- Une coupe pas encore gagnée n'affiche pas de date.
- Dans `BadgeEarnedOverlay`, le badge doit être visible et sortir de l'ombre dès la première demi-seconde. Régénère `badge-gagne.png` au moment où il est visible.

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Tests :**
  - un cadeau ne change jamais les points ;
  - le tambour ne dépasse pas 10 coups par seconde ;
  - aucun pourcentage de vote pendant le direct ;
  - on ne peut voter qu'une fois par manche ;
  - le vote est fermé hors de la fenêtre.
- **Goldens à 390 × 844**, dans `test/goldens/` : `direct-passage.png`, `direct-cadeaux.png` et `direct-vote.png`.

## Compte rendu
- Grand direct simulé ajouté avec route `/direct/1`, entrée depuis l’accueil, flux d’événements, jauges d’énergie, tambour limité, réactions, cadeaux et vote secret jusqu’au moment de vérité.
- Vérifié que les cadeaux et l’énergie ne modifient pas les points ; vote limité à une voix par manche et refusé hors fenêtre.
- Retouches profil : coupe non gagnée sans date et badge visible dans la première demi-seconde. Goldens produits pour les trois écrans du direct et mis à jour pour le badge.
- Goldens directs : `direct-passage.png`, `direct-cadeaux.png`, `direct-vote.png` à 390 × 844. Golden de l’accueil actualisé pour la nouvelle carte d’accès au direct.
- Vérifications : `flutter analyze` réussi ; `flutter test --concurrency=1` réussi (46 tests). Tests ciblés live/profil réussis (11 tests).
- Aucun lancement de l’application, aucune construction Android et aucune commande Git.

## Relecture de Claude (29 octobre)
Validée. Goldens conformes à la planche 2 (écrans 5 et 6) et à la relecture : plein écran sans barre du bas, jauges d'énergie à paliers des deux camps, cadeau du sponsor en premier, effet sur l'énergie affiché, « jamais gagner », vote « 60 s » avec deux boutons égaux et seulement le nombre de votants ; badge gagné visible. Tests non relancés pour ménager la mémoire (Copilot : 46 réussis).
À reprendre en F-009 : les nombres s'écrivent à l'anglaise (« 3.2 K », « 48.2 K ») au lieu de « 3,2 k » ; quatre couleurs écrites en dur dans `live_page.dart` (`Color(0x..01070F)`) ; les prix des cadeaux diffèrent du catalogue (à unifier en F-010).
