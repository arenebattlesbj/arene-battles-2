# F-012 — Le fil sans fin : paquets, actualisation, mélange et sponsors

- **Statut :** Validée par Claude (30 octobre)
- **Outil :** Copilot
- **Fichiers autorisés :** `apps/mobile/lib/features/home/`, `apps/mobile/lib/features/duels/` (le fil plein écran et le dépôt), `apps/mobile/lib/core/widgets/` (nouveaux composants seulement), `apps/mobile/test/`.
- **À lire :** AGENTS.md, et dans `docs/ce-qui-est-decide.md` la section 5 (D-015 : les sponsors financent la saison ; jamais de publicité qui coupe un moment décisif).

## Objectif
Faire défiler Arène **comme Facebook (l'accueil) et TikTok (le fil des duels)**, sans jamais voir la fin ni attendre, avec un mélange vivant. Les données restent simulées, mais le contrat est celui qu'aura le serveur.

## Contenu attendu

**1. Le chargement par paquets**
- `FeedRepository.page(curseur)` renvoie un paquet de 10 éléments et le curseur suivant. Le `FakeFeedRepository` simule 300 ms de réseau et une liste longue, d'au moins 60 éléments.
- Le paquet suivant se charge **quand il reste 3 éléments à voir**, dans l'accueil comme dans le fil plein écran. Un élément ne s'affiche jamais deux fois.
- **En cas d'erreur réseau :** une carte « Impossible de charger la suite » avec le bouton « Réessayer ». Pas d'écran blanc.

**2. L'actualisation**
- **Tirer vers le bas** (`RefreshIndicator` aux couleurs d'Arène) recharge le début du fil.
- **Du nouveau pendant qu'on regarde** (simulé toutes les 45 s) : une pilule « Nouveaux duels ↑ » apparaît en haut. La toucher remonte en haut et affiche les nouveautés.

**3. Le mélange**, un type d'élément par sorte de carte
- Les types : `duel`, `publication`, `pronostic`, `defiFlash`, `choisisTonCamp`, `createursADecouvrir` (un carrousel horizontal) et `sponsorise`.
- **Le rythme :** après 4 à 6 duels ou publications, une carte d'un autre type (défi flash, pronostic, choisis ton camp, ou créateurs à découvrir).
- **La carte sponsorisée** est elle-même un vote : « Défi présenté par VOTRE MARQUE », avec un duel et l'étiquette visible « Sponsorisé ».
- **Les règles des sponsors, dans un `FeedComposer` pur et testé :**
  - au plus 1 carte sponsorisée sur 6 ;
  - jamais deux d'affilée ;
  - jamais en tout premier ;
  - jamais à côté d'une carte de direct ou de cérémonie.
- Le carrousel « Créateurs à découvrir » mêle des créateurs connus et des nouveaux, pas seulement les plus suivis.

**4. La performance**
- Les listes sont construites à la demande (`ListView.builder`, `PageView.builder`).
- Les éléments sortis de l'écran libèrent leurs médias.
- Le fil reste fluide même après avoir défilé 60 éléments.

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Tests du `FeedComposer` :**
  - les règles des sponsors sont respectées sur 200 éléments ;
  - aucun élément n'apparaît en double entre deux paquets.
- **Tests de widgets :**
  - le paquet suivant se charge à 3 éléments de la fin ;
  - tirer vers le bas recharge le fil ;
  - la pilule « Nouveaux duels » ramène en haut ;
  - une erreur affiche « Réessayer ».
- **Goldens à 390 × 844**, dans `test/goldens/` : `fil-melange.png` (l'accueil avec une carte sponsorisée et un carrousel de créateurs) et `fil-nouveaux.png` (avec la pilule).

## Compte rendu
- Fil paginé de 10 éléments avec 120 entrées simulées, chargement à trois éléments de la fin, déduplication, actualisation et erreurs récupérables.
- Mélange des cartes (duels, publications, pronostics, défis, choix de camp, carrousel, sponsor, direct et cérémonie). Les sponsors restent des votes, sont étiquetés, et le compositeur pur applique les limites de fréquence et les exclusions près des directs et cérémonies.
- Le carrousel présente des créateurs suivis et nouveaux. La pilule « Nouveaux duels » avec flèche reste visible en haut, recharge le fil et ramène à son début.
- Tests ajoutés pour le compositeur sur 200 entrées, les doublons entre paquets, le chargement à trois éléments, le geste d’actualisation, la pilule et la reprise après erreur.
- Goldens créés : `apps/mobile/test/goldens/fil-melange.png` et `apps/mobile/test/goldens/fil-nouveaux.png`. Goldens existants `accueil.png` et `fil-duels.png` actualisés pour les changements d’accueil et de route.
- Vérifications : `flutter analyze` réussi ; `flutter test --concurrency=1` réussi (73 tests). Aucun `flutter run`.

## Relecture de Claude (30 octobre)
Validée : carte « Défi présenté par VOTRE MARQUE · Sponsorisé » (un vote), carrousel « Créateurs à découvrir », pilule « Nouveaux duels » ; règles des sponsors dans un compositeur pur et testé. Tests non relancés pour ménager la mémoire (Copilot : 73 réussis).
