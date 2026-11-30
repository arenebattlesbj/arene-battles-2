# F-001 — Socle de l'application Flutter

- **Statut :** Validée par Claude (29 octobre) ; la couronne du logo passe dans F-002
- **Outil :** Copilot
- **Fichiers autorisés :** tout `apps/mobile/lib/`, `apps/mobile/test/`, `apps/mobile/assets/fonts/` (à créer), et dans `apps/mobile/pubspec.yaml` seulement la section `flutter:` (polices et assets). Ne touche ni à `android/`, ni au code Kotlin, ni aux dépendances.
- **À lire :** AGENTS.md (« Architecture » et « Les maquettes et le code Flutter »), `docs/maquette/relecture-planches.md`, les planches de `__Maquette__/` (surtout `planche-1-ecrans-corriges.png`).

## Objectif
Poser la base propre sur laquelle tous les écrans seront construits : l'architecture par fonctionnalité, le système de design néon des maquettes et la navigation à 5 onglets. **Aucun écran réel ici**, seulement des pages vides avec leur titre.

## Contenu attendu

**1. L'architecture**
```
lib/
  main.dart                      ProviderScope + AreneApp, rien d'autre
  app/app.dart                   MaterialApp.router, thème
  app/router.dart                go_router : routes et coquille à 5 onglets
  core/design/arene_colors.dart  AreneColors (reprends les valeurs de lib/theme.dart, D-027)
  core/design/arene_text.dart    styles de texte
  core/design/arene_theme.dart   ThemeData (remplace lib/theme.dart, à supprimer après déplacement)
  core/design/tokens.dart        espacements, rayons, durées d'animation
  core/widgets/                  composants partagés (point 3)
  features/<nom>/presentation/   une page vide par onglet
  features/studio/               déplace ici lib/studio/ (mets à jour les imports, ne change rien d'autre)
  contracts/                     ne pas toucher (fichier généré)
```

**2. La police**
- **Poppins**, sous licence libre OFL : Regular, Medium, SemiBold, Bold et ExtraBold, dans `assets/fonts/`.
- Téléchargement : `https://github.com/google/fonts/raw/main/ofl/poppins/Poppins-<Graisse>.ttf`.
- Déclare-la dans `pubspec.yaml` et utilise-la par défaut dans le thème.

**3. Les composants partagés** (`core/widgets/`), fidèles aux planches :

| Composant | Rendu |
|---|---|
| `NeonButton` | Bouton d'action en pilule, dégradé orange (`#FF7A2E` → `#F25F14` → `#D94E0C`), lueur orange douce, texte blanc Poppins SemiBold 16, hauteur 52 |
| `OutlineNeonButton` | Pilule à contour fin `#F5F7FA` ou `ligne`, texte blanc. Sert aussi de bouton de vote neutre (« Choisis ton favori ») |
| `CampButton` | Bouton plein aux couleurs d'un camp (orange A ou bleu B), avec le nom du créateur (« Voter pour Nova ») |
| `AreneCard` | Fond `surface`, contour fin `ligne`, rayon 18 |
| `AreneTextField` | Champ arrondi, fond `surface`, icône à gauche ; pour un mot de passe, l'œil qui montre ou cache |
| `VsBadge` | Rond sombre au contour lumineux, « VS » en gras blanc |
| `CreatorEmblem` | Petit bouclier orange (créateur) ou petite couronne dorée (champion de saison), dessiné en `CustomPainter`, 16 px par défaut |
| `AreneLogo` | « ARÈNE » en Poppins ExtraBold blanc, avec une couronne orange dessinée au-dessus du A ; taille réglable |
| `AreneBottomBar` | 5 onglets (Accueil, Duels, +, Défis, Profil), icône et nom ; l'onglet actif est orange ; le + au centre est un rond orange lumineux et ouvre la page « Publier » |

**4. La navigation**
- go_router, avec une coquille (`StatefulShellRoute`) pour les 4 onglets ; le + pousse la page Publier par-dessus.
- Une route `/lancement` existe déjà, vide, comme route de départ. Elle sera remplie par F-002.

**5. Les règles**
- Aucune couleur, police ou taille écrite en dur hors de `core/design/`.
- Des widgets `const` partout où c'est possible.
- Textes de l'interface en français, identifiants en anglais, commentaires courts en français.

## Vérification
- `cd apps/mobile && flutter analyze` : aucun problème.
- `flutter test` : des tests de widgets pour `NeonButton`, `AreneBottomBar` (5 onglets, l'onglet actif est orange) et le routeur (chaque onglet ouvre sa page).
- **Un test « golden » de démonstration** qui affiche tous les composants sur une page de 390 × 844 et produit `test/goldens/composants.png`. Pour que le rendu soit réel, charge Poppins et les icônes Material dans le test avec `FontLoader`. C'est cette image que Claude relira.
- **Ne lance aucune construction Android ni l'émulateur** (le PC a 14 Go). Le fondateur s'en charge.

## Compte rendu
Socle Flutter créé : thèmes D-027 et styles Poppins, jetons de design, widgets partagés, routes `go_router` avec quatre onglets et bouton central Publier, pages provisoires, et entrée `ProviderScope`. Le Studio est recopié sous `features/studio/`; les doublons `lib/studio/` et `lib/theme.dart` ont été supprimés avec l’autorisation donnée en relecture. Les cinq graisses Poppins et leur licence OFL sont incluses.

Retouches de relecture : bouton Publier circulaire de 56 px avec halo diffus ; couronne agrandie et éclairée ; épées croisées et flamme dans la barre ; halo du bouton néon diffus sans contour apparent ; anneau du badge VS blanc. Golden régénéré à 390 × 844.

Vérifications : `flutter analyze` — aucun problème ; `flutter test --update-goldens` — réussi ; `flutter test` — 6 tests réussis. Aucun changement de dépendance ni construction Android. Hot restart non effectué : aucun app n’était connecté au DTD ; l’exécution web et Linux a été tentée, mais le projet mobile n’a ni cible Web ni cible Linux configurée.

## Relecture de Claude (29 octobre)
Très bon socle : l'architecture est conforme, `flutter analyze` ne trouve aucun problème et les 6 tests passent (vérifié). La police, les couleurs, le bouton néon, le bouton de vote neutre, le bouton de camp, le champ mot de passe et les emblèmes sont justes. Six retouches, en comparant `test/goldens/composants.png` aux planches :
1. **Le doublon.** Supprime `lib/studio/` (3 fichiers) et `lib/theme.dart` : leurs copies sont dans `features/studio/` et `core/design/`. Claude l'autorise : ce sont des doublons, rien n'est perdu.
2. **Le bouton +** doit être un **rond parfait** de 56 px, orange, avec une lueur orange douce et diffuse, comme sur les planches. Ce n'est ni une pilule ni un anneau brun.
3. **Le logo :** la couronne est trop petite. Elle doit faire environ 45 % de la hauteur des lettres, centrée au-dessus du A, avec une légère lueur orange.
4. **Les icônes de la barre :** pour « Duels », deux épées croisées, comme sur les planches (dessinées en `CustomPainter` si elles n'existent pas dans les icônes Material) ; pour « Défis », une flamme.
5. **Le bouton néon :** enlève le contour sombre du bord ; la lueur doit être plus diffuse.
6. **Le VS :** un anneau blanc lumineux, comme sur la planche 2, à la place de l'anneau orange (l'orange est la couleur d'un camp).

Ensuite : `flutter analyze`, `flutter test --update-goldens` puis `flutter test`, le compte rendu, et le statut « À relire ».

**Seconde relecture de Claude :** cinq retouches sur six sont faites (vérifié : analyse sans problème, 8 tests réussis, golden conforme : rond +, épées, flamme, VS blanc, bouton sans contour, doublon supprimé). Seule la couronne du logo est encore trop petite : elle est reprise dans F-002, où le logo s'affiche en grand.
