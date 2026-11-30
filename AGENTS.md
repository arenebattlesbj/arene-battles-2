# Règles pour les assistants de code (GitHub Copilot)

Lis ce fichier en entier avant toute action. Il complète [CLAUDE.md](CLAUDE.md), la mémoire du projet. En cas de contradiction, [docs/decisions.md](docs/decisions.md) l'emporte sur tout le reste.

## Le projet

Arène est le réseau social où le public décide : des défis et des votes qui comptent, des duels vidéo et photo, des grands directs entre créateurs, une cérémonie du verdict vécue par tous à la même seconde. Marché de départ : le Bénin, sur des téléphones Android modestes. Responsable du projet : le fondateur. Claude coordonne, conçoit l'architecture et relit le travail des autres assistants.

## Comment tu travailles

1. Avant ta première tâche, lis [docs/ce-qui-est-decide.md](docs/ce-qui-est-decide.md) : tout ce qui est décidé, point par point. Ensuite, tu ne travailles que sur **une fiche** du dossier [taches/](taches/) qu'on t'a confiée. Lis-la, puis seulement les fichiers qu'elle cite. Ne relis pas tout le projet.
2. Tu ne modifies **que les fichiers listés** dans « Fichiers autorisés », plus ta propre fiche, seulement pour son statut et son compte rendu. S'il t'en faut un autre, arrête-toi et demande.
3. Au début, mets le statut de la fiche à « En cours (nom de l'outil) ». À la fin, remplis sa section « Compte rendu » et mets le statut à « À relire ». Claude relit, le fondateur valide.
4. S'il te manque une information, écris la question dans le compte rendu au lieu d'inventer.
5. Ne coche jamais toi-même une étape de [docs/mvp-v1-etapes.txt](docs/mvp-v1-etapes.txt) : propose-le dans ton compte rendu.
6. Réponds en français, simplement et brièvement.

## Interdit

- **Git en écriture** : pas de `commit`, `push`, `reset`, `checkout`, `restore`, `stash`, `rebase`, `merge` ni `clean`. Seuls `git status` et `git diff` sont permis. Le fondateur décide quand on enregistre.
- Supprimer ou renommer un fichier, une table, une migration ou une décision existante.
- Changer une règle métier ou une décision `D-xxx`. Si une fiche semble en contredire une, signale-le.
- Ajouter une dépendance (npm, pub, script externe) sans accord.
- Lancer une construction Android ou Gradle, l'émulateur, ou plusieurs commandes lourdes à la fois : le PC a 14 Go de mémoire et il a déjà planté.
- Lancer les tests Flutter sans limite : utilise toujours `flutter test --concurrency=1` (un seul test à la fois, moins de mémoire). Pas de `flutter run` ni de redémarrage à chaud (hot reload, hot restart) : le fondateur lance l'application lui-même.
- Dire qu'un test ou une vérification a réussi sans l'avoir lancé.
- Copier l'interface, les noms ou les cadeaux d'une autre application (TikTok, Facebook, Instagram…).

## Règles du produit (non négociables)

- Le serveur décide de tout : votes, scores, résultats, paiements. Les applications ne font qu'afficher.
- Le vote est gratuit. Aucun vote payant. L'énergie et les cadeaux ne touchent jamais le résultat (D-007, D-012).
- Grands directs : le vote reste caché jusqu'au moment de vérité (D-010). On peut montrer le nombre de votants, jamais qui mène.
- Duels du quotidien : on ne voit la tendance qu'après avoir voté, et le verdict officiel tombe à l'Heure du Verdict, à 21 h (D-023).
- La gloire ne s'achète pas : badges, coupes, titres et emblèmes se gagnent. La boutique vend du style, jamais de la gloire.
- Pas d'argent dans les pronostics. Jamais de duel sur le physique d'une personne, ni pays, ethnie ou religion (D-013). Le perdant sort la tête haute.
- Pas de fausse urgence : aucun compte à rebours inventé, aucune fenêtre qui pousse à acheter. Les prix sont affichés en FCFA.

## Charte graphique « néon de Cotonou » (D-027)

| Rôle | Code | Classe Tailwind de la maquette |
|---|---|---|
| Fond (nuit bleu marine) | `#020C18` | `bg-nuit` |
| Fond profond | `#01070F` | `bg-abysse` |
| Surface (cartes) | `#071A2C` | `bg-surface` |
| Surface en relief | `#0D2540` | `bg-relief` |
| Ligne | `#173352` | `border-ligne` |
| Texte principal (presque blanc) | `#F5F7FA` | `text-ivoire` |
| Texte secondaire | `#93A4B8` | `text-gris` |
| Orange d'Arène (actions) | `#F25F14` | `bg-action`, `text-action`, `neon-action` |
| Camp A (orange) | `#F25F14` | `text-camp-a`, `bg-camp-a` |
| Camp B (bleu) | `#2489E8` | `text-camp-b`, `bg-camp-b` |
| Or | `#FFC23D` | `text-or` |
| Succès | `#3FBF8F` | `text-succes` |
| Erreur | `#FF5A4E` | `text-erreur` |

- L'orange est la couleur d'Arène : boutons d'action, onglet actif, bouton +. Texte blanc sur orange ou sur bleu seulement en gras et en grand (boutons) ; ailleurs, texte foncé.
- **Équité au moment du vote :** sur un écran de vote, les deux candidats ont le même poids visuel ; le bouton reste neutre (« Choisis ton favori ») tant qu'on n'a pas choisi, puis prend la couleur du camp choisi et nomme le créateur (« Voter pour Nova », en bleu).
- Une couleur n'est jamais seule : un camp, c'est une couleur plus le nom et la photo du créateur ; un état, c'est une couleur plus un texte ou une icône.
- L'or est rare, réservé à la gloire : coupes, verdict, titres de champion.
- Contraste du texte : 4,5:1 au minimum. Un seul thème, sombre.

## Architecture : propre et prête à grandir

| Dossier | Rôle |
|---|---|
| `apps/api` | NestJS, PostgreSQL, Socket.IO. Les règles métier, la source de vérité. |
| `apps/mobile` | Flutter : toute l'application MVP (le code V1 reporté est archivé dans `apps/mobile/v1_archive/`). |
| `apps/regie` | Next.js : la régie des directs, tournois, admin et modération. |
| `packages/contracts` | Le schéma unique des événements, généré vers TypeScript et Dart. |
| `docs/maquette` | La maquette HTML et Tailwind de toute l'application (référence historique). |

> **Règle MVP / V1 (non négociable pour les agents) :**
> - Le projet Unity (`apps/arena`) a été définitivement supprimé.
> - Les modules V1 reportés (`posts`, `publishing`, `communities`, `search`, `challenges`, `studio`, `help`, `pronostic_card`) sont archivés hors compilation dans `apps/mobile/v1_archive/` (voir `apps/mobile/v1_archive/README.md`) et pilotés par `AreneFeatures` (`apps/mobile/lib/core/config/arene_features.dart`). **Ne jamais les mettre en commentaires dans `lib/` et ne pas les réactiver avant la phase V1.**

### Serveur (NestJS) : un module par domaine

Le modèle à suivre est déjà en place dans `apps/api/src/battle/` :

- `<domaine>.ts` : les règles pures, sans NestJS, sans base de données ni réseau, testées seules ;
- `<domaine>.service.ts` : l'orchestration (base de données, temps réel) ;
- `<domaine>.repository.ts` : le SQL seulement, avec des requêtes paramétrées ;
- `<domaine>.controller.ts` ou `.gateway.ts` : le transport (HTTP, Socket.IO) et la validation des entrées.

Autres règles :
- Une modification de la base passe par une nouvelle migration numérotée (`apps/api/migrations/NNN_nom.sql`). On ne modifie jamais une migration existante.
- Les montants sont en entiers (unités mineures). Le journal comptable est en ajout seul, et chaque paiement est idempotent.

### Application (Flutter) : rangée par fonctionnalité

Outils déjà choisis : `flutter_riverpod` (état), `go_router` (navigation), `dio` (HTTP), `socket_io_client` (temps réel).

```
lib/
  app/              démarrage, routes, thème
  core/             système de design (couleurs, textes, composants), réseau, erreurs, contrats générés
  features/<nom>/
    data/           appels au serveur, modèles de transport
    domain/         modèles et règles d'affichage, sans Flutter
    presentation/   écrans et widgets ; l'état passe par Riverpod
```

- Une fonctionnalité n'importe jamais l'intérieur d'une autre. Ce qui est partagé va dans `core/`.
- Aucune couleur, police ou taille en dur dans un écran : tout passe par le système de design.
- Les fichiers `*.g.dart` sont générés : ne jamais les modifier à la main.
- Performances : l'application fait moins de 40 Mo, s'ouvre en moins de 3 s, tourne à 60 images/s (30 au minimum) et utilise moins de 300 Mo de mémoire, sur un téléphone de 3 Go. Les effets lourds se calculent chez le créateur, jamais chez le spectateur.

### Code

- Les identifiants et les commits sont en anglais. Les textes de l'interface, les commentaires et la documentation sont en français. Pas d'accents ni d'espaces dans les chemins.
- Des fonctions courtes et claires, aucun code mort, aucun état global modifiable. Suis le style du fichier voisin.
- Les règles pures ont leurs tests. Les commandes de test sont dans la section « Commandes » de CLAUDE.md.

## Les maquettes et le code Flutter

- Les maquettes sont faites par le fondateur avec GPT : les images sont dans `__Maquette__/`, les prompts dans [docs/maquette/prompt-gpt.md](docs/maquette/prompt-gpt.md). Les assistants ne font plus de maquette HTML.
- Une fois les maquettes validées, les assistants codent l'application Flutter **en respectant fidèlement les maquettes**, corrigées par les règles d'Arène : sections « La référence visuelle » et « Mettre le vote en avant » de [docs/maquette/GUIDE.md](docs/maquette/GUIDE.md). Si une image contredit une règle, la règle gagne ; signale-le dans le compte rendu.
- **Chaque écran des planches existe en image séparée et agrandie** dans `__Maquette__/ecrans/` (`p1-09-classement.png`, `p3-09-saisons.png`…). Le fondateur la joint dans la discussion avec la fiche : **regarde-la attentivement et reproduis-la à la lettre** (tailles, espacements, grandeur des avatars et des photos, lueurs, dégradés, éléments signature comme l'arbre du tournoi ou la bannière de saison). Une fiche ne décrit que le contenu et les règles : le rendu, c'est l'image. Dans ton compte rendu, liste les différences visuelles qui restent avec l'image.
- Les erreurs repérées dans chaque planche sont listées dans [docs/maquette/relecture-planches.md](docs/maquette/relecture-planches.md) : applique ces corrections, pas l'image.
- Couleurs : uniquement `AreneColors` (`apps/mobile/lib/core/design/`, après F-001 ; avant : `lib/theme.dart`), jamais un code couleur en dur dans un écran.
- Chaque écran a son test golden à 390 × 844 (`test/goldens/`), pour que Claude compare le rendu à la planche.
