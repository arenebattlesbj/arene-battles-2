# F-002 — Lancement, connexion et inscription

- **Statut :** Validée par Claude (29 octobre) ; à voir par le fondateur sur l'émulateur
- **Outil :** Copilot
- **Fichiers autorisés :** `apps/mobile/lib/features/auth/` (à créer), `apps/mobile/lib/app/router.dart` (ajout des routes seulement), `apps/mobile/lib/core/widgets/arene_logo.dart` (la couronne seulement), `apps/mobile/test/`.
- **À lire :** AGENTS.md, `docs/maquette/relecture-planches.md`, et dans `__Maquette__/planche-1-ecrans-corriges.png` les écrans **1 (lancement)** et **2 (connexion)**. Règle : D-028 (e-mail obligatoire, ou Facebook, ou Google ; téléphone facultatif).

## Objectif
Le premier écran que voit l'utilisateur, **reproduit fidèlement depuis la planche 1**. C'est l'écran témoin : le fondateur jugera sur son téléphone si l'application est aussi belle que les maquettes. Pour l'instant, c'est l'interface seulement : aucune vraie connexion.

## Contenu attendu
Utilise uniquement les composants et les couleurs du socle (F-001).

**1. Lancement** (`/lancement`)
- Le fond : l'image `AreneImages` du stade de lancement (`assets/images/fonds/lancement.webp`, faite en F-003), en plein écran, avec un dégradé sombre au centre pour que le logo et les boutons ressortent.
- Au centre, le grand `AreneLogo` couronné, puis le slogan « Le réseau social où le public décide ».
- **Corrige d'abord la couronne du logo** (reste de F-001) : elle doit faire environ 45 % de la hauteur des lettres, centrée au-dessus du A, avec une légère lueur orange, comme sur `__Maquette__/images/arene-icone-app.png` et la planche 1. Dans le golden actuel, elle est minuscule et décalée.
- `NeonButton` « Commencer » (vers `/inscription`), puis `OutlineNeonButton` « Se connecter » (vers `/connexion`).
- En bas, en petit : « Talents · Duels · Communautés ».

**2. Connexion** (`/connexion`), exactement comme la planche
- Une flèche retour, le `AreneLogo` centré, puis le titre « Se connecter ».
- Un `AreneTextField` avec une icône d'enveloppe, « E-mail ou numéro de téléphone », et un `AreneTextField` mot de passe, avec un cadenas et l'œil.
- `NeonButton` « Se connecter », puis « Mot de passe oublié ? » en petit, puis le séparateur « ou ».
- « Continuer avec Google » et « Continuer avec Facebook » : des pilules sombres avec le logo de la marque à gauche. Logos dans `assets/marques/google.png` et `facebook.png`, que le fondateur fournira ; en attendant, un rond blanc avec la lettre.
- En bas : « Pas encore de compte ? » suivi de « S'inscrire » en orange souligné, vers `/inscription`.

**3. Inscription** (`/inscription`), dans le même style
- Les champs « Pseudo », « E-mail » (obligatoire), « Mot de passe » et « Téléphone (facultatif) ».
- `NeonButton` « Créer mon compte », puis « ou », puis Google et Facebook.
- En bas : « Déjà un compte ? Se connecter ».

**4. Le comportement**
- Une validation simple : e-mail au bon format, mot de passe de 8 caractères au moins. Les erreurs s'affichent en rouge erreur, avec un texte.
- « Se connecter » et « Créer mon compte » ne font que mener à l'onglet Accueil (connexion simulée).

## Vérification
- `flutter analyze` sans problème ; `flutter test` avec des tests de widgets : les champs, la validation et la navigation entre les 3 écrans.
- **Trois tests golden** à 390 × 844, avec Poppins chargée : `test/goldens/lancement.png`, `connexion.png` et `inscription.png`. Claude les compare à la planche 1.
- Aucune construction Android ni émulateur.

## Compte rendu
Écrans de lancement, connexion et inscription ajoutés dans `features/auth/presentation/`, avec navigation depuis les routes et écrans existants. La couronne du logo a été agrandie à 45 % de la hauteur des lettres et recentrée au-dessus du A. Les formulaires valident e-mail ou téléphone à la connexion, e-mail et mot de passe à l’inscription, puis simulent la connexion en ouvrant Accueil. Les boutons Google/Facebook sont visuels et utilisent les initiales, les images de marque n’étant pas fournies.

Goldens produits à 390 × 844 : `test/goldens/lancement.png`, `connexion.png` et `inscription.png`. Le golden existant des composants a également été régénéré après la correction de la couronne.

Vérifications : `flutter analyze` — aucun problème ; `flutter test --update-goldens` — réussi ; `flutter test` — 12 tests réussis. Hot restart via DTD tenté, mais la requête a expiré. Aucune construction Android ni dépendance ajoutée.

Retouches de relecture du lancement : logo agrandi à environ 70 % de la largeur de l’écran ; voile sombre limité à un halo central derrière le logo et un dégradé inférieur, afin de laisser visibles les projecteurs et le stade sur les côtés. Golden `test/goldens/lancement.png` régénéré.

Vérifications de cette reprise : `flutter analyze` — aucun problème ; `flutter test --concurrency=1` — 12 tests réussis. Aucun `flutter run` ni construction Android. Aucun app n’étant connecté au DTD, aucun hot reload/restart n’a été lancé.

## Relecture de Claude (29 octobre)
Vérifié avec peu de mémoire (`flutter test --concurrency=1`) : aucun problème à l'analyse, 12 tests réussis. **La connexion et l'inscription sont conformes à la planche 1** : logo couronné, champs avec icônes, l'œil du mot de passe, bouton orange, « ou », Google et Facebook, lien « S'inscrire ». La couronne est maintenant à la bonne taille.

Deux retouches sur le **lancement**, le premier écran que l'on voit :
1. **Le logo est trop petit.** Sur la planche, il occupe environ 70 % de la largeur de l'écran, avec une grande couronne et une lueur orange. Agrandis-le.
2. **Le stade est presque invisible.** Le voile sombre est trop fort. Sur la planche, les projecteurs orange (à gauche) et bleus (à droite) éclatent. Garde un dégradé sombre seulement derrière le logo et en bas sous les boutons, et laisse les lumières du stade visibles sur les côtés.

Ensuite : régénère `test/goldens/lancement.png`, lance `flutter analyze` et `flutter test --concurrency=1`, puis passe la fiche à « À relire ».
(Les vrais logos Google et Facebook seront ajoutés quand le fondateur les fournira.)

**Seconde relecture de Claude :** le lancement est maintenant fidèle à la planche 1 : grand logo couronné, projecteurs orange à gauche et bleus à droite bien visibles, voile sombre seulement derrière le logo et en bas. (Golden relu ; tests non relancés pour économiser la mémoire : Copilot les a passés, 12 réussis.)
