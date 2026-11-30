# Arène — mémoire du projet

Le réseau social où le public décide : des défis et des votes qui comptent, des duels vidéo et photo, des grands directs entre créateurs dans une arène qui réagit au public, une cérémonie du verdict vécue par tous à la même seconde. Marché de départ : Bénin, Android d'abord.

## Comment on travaille

- Équipe : le fondateur (dev Next.js / Flutter / NestJS) + Claude Code. Pas de recrutement : Claude couvre le dev, la 3D par script, l'UI, la doc et les brouillons juridiques.
- Une session = une tâche de [docs/roadmap.md](docs/roadmap.md). En fin de tâche : cocher la roadmap, noter toute décision dans [docs/decisions.md](docs/decisions.md).
- Claude code et écrit les tests ; le fondateur valide sur un vrai téléphone et décide.
- Assistant de code : GitHub Copilot seul (Cursor, Qoder et OpenCode écartés le 29 octobre 2026) ; règles dans [AGENTS.md](AGENTS.md), une fiche de [taches/](taches/) chacun ; Claude coordonne et relit. Tout ce qui est décidé : [docs/ce-qui-est-decide.md](docs/ce-qui-est-decide.md) ; étapes du MVP à cocher après vérification : [docs/mvp-v1-etapes.txt](docs/mvp-v1-etapes.txt).
- Une branche par fonctionnalité, `main` toujours fonctionnel. Commits au format Conventional Commits (`feat:`, `fix:`…).
- Pas d'accents ni d'espaces dans les chemins du projet (Gradle, NDK et Unity les supportent mal).

## Ordre de priorité des documents

1. [docs/decisions.md](docs/decisions.md) : décisions prises, elles priment sur tout le reste.
2. [docs/regles-bataille.md](docs/regles-bataille.md) : règlement officiel d'une bataille.
3. [docs/specs/proposition-reseau-du-vote.md](docs/specs/proposition-reseau-du-vote.md) (D-023) : le produit, ses formats, ses moments forts, constats du marché et sources. Interface de référence : le prototype cliquable [docs/prototypes/arene-app.html](docs/prototypes/arene-app.html).
4. [docs/architecture.md](docs/architecture.md) (D-024) : architecture cible, qualité vidéo, robustesse, cibles de performance.
5. [docs/specs/vision-v1.1.md](docs/specs/vision-v1.1.md) : principes d'expérience (« le spectacle sert la bataille »).
6. [docs/specs/cahier-des-charges-v1.0.txt](docs/specs/cahier-des-charges-v1.0.txt) et [docs/specs/dossier-complet-v1.0.txt](docs/specs/dossier-complet-v1.0.txt) : spécifications d'origine, parfois contradictoires entre elles.

## Architecture

| Dossier | Techno | Rôle |
|---|---|---|
| `apps/api` | NestJS + PostgreSQL + Socket.IO | Règles métier, temps réel, jetons vidéo, paiements. Source de vérité. |
| `apps/regie` | Next.js | Régie live (lancer manches, votes, moments) + admin + modération |
| `apps/mobile` | Flutter | Toute l'application (D-024) : fil des duels, défis, saisons, grand direct en plein écran, cérémonie du verdict, concours, profil et flair, boutique |
| `apps/arena` | Unity (URP) | **En pause (D-024).** Arène 3D ; son intégration dans Flutter fonctionne. Gardée pour un futur mode 3D sur téléphones puissants |
| `packages/contracts` | TypeScript | Schéma unique des événements, généré vers Dart et C# |
| `art/blender` | Python (bpy) | Arène et décors générés par script |
| `docs/prototypes` | HTML | Prototypes cliquables : l'application (référence d'interface) et la proposition produit |

## Le produit en bref (D-022, D-023, D-024)

Le cœur : **des défis et des votes**. Chaque défi finit en vote, chaque vote compte, chaque verdict est un moment.

- **Formats** : Duels (vidéo ou photo, tous les jours, on touche ou on glisse vers son préféré) ; Grands directs (batailles entre créateurs, créateur en plein écran, l'arène en cadre, D-022) ; Flair (réputation gagnée par les bons pronostics, jamais d'argent en jeu) ; Concours (sur plusieurs jours, pour des organisateurs) ; Votes officiels (organisations, vote secret avec reçu).
- **Défis partout** : défi flash de 10 minutes, quêtes du jour, série de jours avec gel de série, rendez-vous photo du dimanche, « choisis ton camp » de la semaine.
- **Moments forts** :
  - Cérémonie du verdict façon Ballon d'Or : présentée par le sponsor, nominés, choix du Jury du Peuple, vote du public scellé ; les deux candidats dans l'ombre, la lumière passe de l'un à l'autre, s'emballe, ralentit, hésite ; une seconde de silence ; boum (éclair, nom, photo et réaction en direct du gagnant, confettis d'or). Le spectateur garde le doigt sur son favori, le téléphone vibre. Même seconde sur tous les écrans ; le verdict arrive chiffré, la clé au boum.
  - L'Heure du Verdict, chaque soir à 21 h : tous les duels du jour révélés d'un coup.
  - La voix décisive (« il a manqué 214 voix, la tienne a tenu »), le générique de fin de saison avec le nom de chaque votant, le Jury du Peuple (7 spectateurs tirés au sort parmi les meilleurs flairs), les cartes « J'y étais », « Crie avec l'arène ».
- **Saisons** : tableau à élimination directe, une élimination par semaine, classement des tribus.
- **Garde-fous** : jamais de duel sur le physique d'une personne, jamais d'argent dans les pronostics (jeux d'argent interdits au Bénin hors Loterie nationale), jamais pays, ethnie ni religion (D-013), le perdant sort la tête haute.
- **Qualité vidéo, « tu filmes dans ta chambre, tu brilles dans l'arène »** : coach studio avant le direct (lumière, cadrage) et kit lampe et trépied pour les créateurs de saison ; correction automatique (exposition réglée sur le visage, juste pour les peaux foncées, grain, couleurs) ; détourage et scène virtuelle avec liseré lumineux du camp et projecteur, calculés chez le créateur, jamais chez le spectateur ; son nettoyé ; diffusion adaptée au réseau ; vidéos courtes traitées en qualité studio par nos serveurs. Détails : [docs/architecture.md](docs/architecture.md).

## Règles non négociables

- Le serveur décide de tout : statut des batailles, votes, scores, résultats, paiements. Unity et Flutter ne font qu'afficher.
- Score officiel, énergie et cadeaux sont trois systèmes séparés. L'énergie et les cadeaux ne modifient jamais le score.
- Pas de votes payants.
- Le public décide seul du résultat ; un jury n'existe que pour un événement spécial, avec un poids annoncé avant (D-025). Emblèmes, badges, coupes et titres se gagnent, jamais ne s'achètent (D-026).
- Événements officiels numérotés (`seq` unique par bataille) et enregistrés en base ; un client qui voit un trou se resynchronise. Les ticks d'énergie sont éphémères, sans `seq`.
- Votes : contrainte `unique(battle_id, round, user_id)`, fenêtre contrôlée par l'horloge serveur.
- Argent : montants en entiers (unités mineures), jamais en flottants. Journal comptable en ajout seul, corrections par écritures compensatoires. Toute opération de paiement est idempotente.
- Un achat n'est crédité qu'après vérification serveur auprès de son fournisseur (Google Play ou agrégateur Mobile Money, voir D-009).

## Charte graphique : palette « néon de Cotonou » (D-027, remplace les couleurs de D-017)

L'interface reste sombre et neutre ; la couleur appartient aux camps.

| Rôle | Code | Usage |
|---|---|---|
| Fond (nuit bleu marine) | `#020C18` | Fond de l'app |
| Surface | `#071A2C` | Cartes, panneaux, fenêtres (relief : `#0D2540`) |
| Ligne | `#173352` | Séparateurs, contours |
| Texte principal | `#F5F7FA` | Presque blanc |
| Texte secondaire | `#93A4B8` | Informations moins importantes |
| Orange d'Arène | `#F25F14` | Boutons d'action, onglet actif, bouton +, et camp A |
| Camp B | `#2489E8` | Bleu, uniquement ce qui concerne le camp B |
| Or | `#FFC23D` | Trophées, cadeaux légendaires, moment de vérité |
| Succès | `#3FBF8F` | Confirmations (vote enregistré, paiement réussi) |
| Erreur | `#FF5A4E` | Erreurs, toujours avec un texte |

- Boutons d'action en orange d'Arène, texte blanc en gras et en grand (contraste 3,3:1) ; ailleurs, texte foncé sur orange.
- **Équité au moment du vote :** sur un écran de vote, les deux candidats ont le même poids visuel ; le bouton reste neutre (« Choisis ton favori ») tant qu'on n'a pas choisi, puis prend la couleur du camp choisi et nomme le créateur (« Voter pour Nova », en bleu).
- Référence visuelle : les maquettes de `__Maquette__/`, corrigées par les règles d'Arène (`docs/maquette/GUIDE.md`).
- L'or est rare, réservé aux moments de gloire.
- Une couleur n'est jamais seule : un camp = couleur + nom et photo du créateur ; un état = couleur + texte ou icône.
- Le sponsor garde ses couleurs, seulement dans ses emplacements (panneau, cadeau gratuit, carte de légende).
- Contraste du texte : 4,5:1 minimum. Un seul thème (sombre) pour le MVP.

## Cibles techniques

- Téléphone de référence : Android d'entrée de gamme, 3 Go de RAM. Application de moins de 40 Mo, ouverture en moins de 3 s, fil à 60 images/s (30 au minimum), moins de 300 Mo de mémoire, mode léger pour les données mobiles.
- Trois niveaux graphiques, mêmes événements et mêmes règles pour tous.
- Langue : interface et docs en français ; code (identifiants, commits) en anglais.

## Commandes

À compléter à la création de chaque app.

- Arène Blender (génère la scène et un rendu d'aperçu dans `art/blender/out/`, ignoré par Git) :
  `blender -b --factory-startup -P art/blender/arena.py -- --out art/blender/out/arena.png`
- Halo lumineux sur le rendu : `python3 art/blender/postfx.py art/blender/out/arena.png`
- Les commandes Unity ci-dessous concernent l'arène mise en pause (D-024).
- Exporter l'arène vers Unity :
  `blender -b --factory-startup -P art/blender/arena.py -- --no-render --fbx apps/arena/Assets/Arena/Models/Arena.fbx`
- Construire la scène Unity et capturer les 3 niveaux graphiques dans `apps/arena/Captures/` (ignoré par Git) :
  `~/Unity/Hub/Editor/6000.6.7f1/Editor/Unity -batchmode -projectPath apps/arena -executeMethod Arene.Arena.EditorTools.ArenaSetup.BuildAndCapture -quit -logFile -`
- APK de test de l'arène (`apps/arena/Builds/arena-test.apk`, ignoré par Git) :
  `~/Unity/Hub/Editor/6000.6.7f1/Editor/Unity -batchmode -buildTarget Android -projectPath apps/arena -executeMethod Arene.Arena.EditorTools.ArenaBuild.SceneAndAndroid -quit -logFile -`
- Exporter l'arène pour l'application Flutter (flutter_embed_unity, dans `apps/mobile/android/unityLibrary`, ignoré par Git ; à refaire après chaque changement Unity) :
  `~/Unity/Hub/Editor/6000.6.7f1/Editor/Unity -batchmode -buildTarget Android -projectPath apps/arena -executeMethod Arene.Arena.EditorTools.ArenaBuild.FlutterLibrary -exportPath $PWD/apps/mobile/android/unityLibrary -quit -logFile -`
- Application Flutter avec l'arène sur le téléphone : `cd apps/mobile && flutter run --release` (ou `flutter build apk --release`).
- Émulateur Android (déjà installé, AVD `phone`) : `~/Android/Sdk/emulator/emulator -avd phone -no-snapshot-save -gpu host &`,
  puis `adb -e install -r apps/arena/Builds/arena-test.apk` et
  `adb -e shell am start -n com.arene.arena/com.unity3d.player.UnityPlayerGameActivity -e unity "-force-gles"`
  (Vulkan bloque dans l'émulateur ; ses images/s ne valent pas une mesure sur téléphone).
- Mesures sur téléphone : `adb logcat -s Unity | grep ARENE_PERF` ; écran du téléphone sur le PC : `scrcpy`.
- Contrats d'événements (après modification de `packages/contracts/src/schema.ts`) :
  `pnpm --filter @arene/contracts generate`, puis `pnpm --filter @arene/contracts test` et `pnpm --filter @arene/contracts check`.
- Base PostgreSQL de développement (port 5435 ; 5433 et 5434 sont pris par d'autres projets) : `docker compose up -d --wait db`
- Serveur : `pnpm --filter @arene/api build`, puis `pnpm --filter @arene/api start` (migrations, puis API et Socket.IO sur le port 3000 ; lit `.env`).
- Tests du serveur (moteur + bout en bout contre PostgreSQL) :
  `DATABASE_URL_TEST=postgres://arene:arene@localhost:5435/arene pnpm --filter @arene/api test` (sans la variable, le bout en bout est ignoré).
- Régie (Next.js 16, port 3001) : `pnpm --filter @arene/regie dev` ; vérification complète : `pnpm --filter @arene/regie build`.
- PC de développement : 14 Go de RAM. Une seule construction Gradle à la fois ; pour l'émulateur, une seule architecture : `flutter build apk --release --target-platform android-x64` (téléphone : `android-arm64`). Gradle est plafonné à 3 Go (`apps/mobile/android/gradle.properties`) et les extensions Java, Gradle et C# de VS Code n'importent plus les projets (`.vscode/settings.json`, non versionné) : elles faisaient planter le PC.
- Studio Arène (test caméra) sur l'émulateur avec la webcam du PC : `~/Android/Sdk/emulator/emulator -avd phone -no-snapshot-save -gpu host -camera-front webcam0 &`, puis `adb -e install -r apps/mobile/build/app/outputs/flutter-apk/app-release.apk` ; mesures : `adb logcat | grep STUDIO_PERF`.
- Hors connexion : `pnpm install --offline` et `flutter pub get --offline` utilisent les caches déjà remplis.
