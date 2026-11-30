# F-010 — La boutique de cadeaux et le portefeuille

- **Statut :** Validée par Claude (30 octobre)
- **Outil :** Copilot
- **Fichiers autorisés :**
  - `apps/mobile/lib/features/shop/` (à créer) ;
  - `features/live/presentation/` (point 4 seulement) ;
  - un bouton portefeuille dans l'en-tête de `features/profile/presentation/` ;
  - `apps/mobile/lib/app/router.dart` (ajout des routes) ;
  - `apps/mobile/test/`.
- **Images à joindre dans la discussion :** `__Maquette__/ecrans/p3-10-boutique.png` et `__Maquette__/ecrans/p1-10-portefeuille.png`. Reproduis-les à la lettre.
- **À lire :**
  - AGENTS.md ;
  - la section 5 de `docs/ce-qui-est-decide.md` (D-009, D-012, D-013) ;
  - `docs/maquette/relecture-planches.md` (planche 3 : le plafond du jour) ;
  - `__Maquette__/planche-3-moments-et-gloire.png`, écran 10 ;
  - `__Maquette__/planche-1-ecrans-corriges.png`, écran 10.

## Objectif
Soutenir son créateur **en toute transparence**. Les cadeaux font vibrer l'arène, **jamais gagner**. **Aucune pression pour acheter :** pas de fenêtre qui s'ouvre toute seule, pas de « vite », pas de « dernière chance ». Le paiement est simulé, mais les règles d'argent sont déjà respectées.

## Contenu attendu

**1. Les règles d'argent, dans `features/shop/domain/`**
- Tous les montants sont des **entiers** : des crédits, et des francs CFA sans décimales. Aucun `double` pour de l'argent, nulle part.
- **Le catalogue unique des cadeaux**, avec des prix provisoires en FCFA :

  | Cadeau | Prix |
  |---|---|
  | Applaudissements | gratuit (offert par le sponsor) |
  | Tambour | 50 |
  | Flamme du camp | 100 |
  | Projecteur | 200 |
  | Ola | 500 |
  | Écharpe du supporter | 1 000 |
  | Couronne d'Arène | 2 000 |
  | Trophée d'or | 5 000 |
  | La Grande Arène | 10 000 |

  Chaque cadeau indique aussi son effet sur l'énergie.
- **Le plafond de dépense du jour** (5 000 FCFA, provisoire) : un achat qui le dépasserait est refusé, avec une explication claire.
- Le `FakeWalletRepository` tient un solde, un historique en **ajout seul** (chaque opération reçoit un numéro de reçu, jamais modifiée) et un plafond. Un même achat envoyé deux fois avec la même clé n'est compté qu'une fois (**idempotence**).

**2. Le portefeuille** (`/portefeuille`, planche 1, écran 10). On y accède par une icône dans l'en-tête du profil.
- **Le solde :** l'icône `AreneImages` de la pièce, « 4 250 crédits » et son équivalent « ≈ 2 500 FCFA ».
- Le bouton « Recharger » ouvre des packs (par exemple 500 crédits pour 300 FCFA) payés par **Google Play**, ici simulé. **Ne jamais mentionner de recharge en dehors de l'application** (D-009).
- « Historique et reçus » (chaque ligne avec sa date, son montant et son numéro de reçu), puis « Mes cadeaux envoyés ».
- **« Plafond du jour » :** une barre de progression avec « 500 / 5 000 FCFA ».
- En petit : la commission d'Arène, annoncée clairement. Pas de « Mes revenus ».

**3. La boutique** (`/boutique`, planche 3, écran 10)
- Le solde en haut, puis une grille de 9 cadeaux en `GlowImage`, chacun avec son nom et son prix en FCFA.
- **Toucher un cadeau ouvre une confirmation :** le prix, l'effet sur l'énergie, le solde après l'achat, puis « Confirmer » (bouton principal) et « Annuler ».
- En bas : « Les cadeaux font vibrer l'arène, jamais gagner ».

**4. Le grand direct utilise ce catalogue :** le panneau des cadeaux de `live_page` lit le catalogue unique, au lieu de ses propres prix, et sa confirmation passe par le même portefeuille. Importe seulement `features/shop/shop.dart`.

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Tests :**
  - aucun `double` dans `features/shop/domain` ;
  - un achat au-delà du plafond est refusé ;
  - un même achat rejoué n'est compté qu'une fois ;
  - l'historique ne fait que grandir ;
  - aucun achat ne se fait sans confirmation.
- **Goldens à 390 × 844**, dans `test/goldens/` : `portefeuille.png`, `boutique.png` et `achat-confirmation.png`.

## Compte rendu
- Seconde relecture : noms et prix des cadeaux agrandis, solde du portefeuille mis en grand avec une pièce plus grande ; le golden de confirmation montre bien la fenêtre ouverte après sélection du Tambour.
- D-029 appliquée : le plafond journalier suit uniquement les recharges ; les cadeaux ne l’incrémentent pas et restent achetables lorsque le plafond de recharge est atteint. Le domaine expose maintenant `dailyRechargedFcfa`, avec tests de dépassement et d’achat cadeau au plafond.
- La mention de commission est remplacée par « Prix tout compris, en FCFA » dans la boutique, le portefeuille et la confirmation.
- Goldens régénérés à 390 × 844 : `portefeuille.png`, `boutique.png` et `achat-confirmation.png`.
- Vérifications : `flutter analyze` réussi ; `flutter test --concurrency=1` réussi (58 tests).
- Différence visuelle restante : le logo Google Play de la maquette reste représenté par un pictogramme simplifié accompagné de « Google Play · simulation ».
- Troisième relecture appliquée : « Applaudissements » reste sur une ligne grâce à une réduction adaptée, et D-030 fixe le taux à 1 crédit pour 1 FCFA. Les prix cadeaux, la recharge, l’affichage du solde et la confirmation suivent cette parité ; test ajouté pour tout le catalogue et pour une recharge incohérente.
- Goldens boutique, portefeuille et confirmation régénérés à 390 × 844.
- Vérifications : `flutter analyze` réussi ; `flutter test --concurrency=1` réussi (60 tests).

## Relecture de Claude (29 octobre), avec le fondateur
La boutique est bonne (catalogue, prix en FCFA, plafond du jour, phrase « jamais gagner »). Le fondateur la veut **plus moderne, comme la maquette d'origine** : chaque cadeau y est grand et baigné d'une lueur de sa propre couleur.
1. **Des icônes beaucoup plus grandes :** environ 65 % de la largeur de la carte, au lieu d'une petite icône perdue au milieu.
2. **Une lueur propre à chaque cadeau**, derrière l'icône : un halo radial large et doux, nettement visible. On ajoute au catalogue une `couleurLueur` par cadeau, prise dans la palette :
   - **orange** pour Applaudissements, Tambour et Flamme du camp ;
   - **bleu** pour Projecteur, Ola et Écharpe du supporter ;
   - **or** pour Couronne d'Arène, Trophée d'or et La Grande Arène.
3. **La Grande Arène, légendaire**, a en plus les animations `respire` et `reflet`, et un contour or lumineux sur sa carte.
4. **Les cartes :** un léger dégradé du relief vers la surface, et un contour fin teinté de la couleur de lueur du cadeau.
5. **L'image de La Grande Arène était coupée** (à gauche et en bas). Claude l'a redécoupée en entier dans `assets/images/cadeaux/grande-arene.webp` : régénère les goldens.
Les mêmes règles de lueur serviront ensuite à tous les symboles 3D de l'application (passe de fidélité, F-011).

**Seconde relecture de Claude (30 octobre) :** les lueurs, la taille des icônes, les contours et La Grande Arène sont réussis. Trois écarts avec `p3-10-boutique.png` et `p1-10-portefeuille.png` :
1. **Les textes sont trop petits.** Sur la maquette, le nom du cadeau fait environ 14 px en semi-gras et le prix environ 14 px en gras, en or. Agrandis-les ; « Applaudissements » peut passer sur deux lignes.
2. **`achat-confirmation.png` est identique à `boutique.png`** : la fenêtre de confirmation n'est pas ouverte dans le test. Touche un cadeau dans le test avant de capturer l'image.
3. **Le portefeuille :** le solde doit être grand, comme sur la maquette (environ 34 px en gras), avec la pièce plus grande.
**Décision du fondateur (D-029) :** le plafond du jour porte sur les **recharges** (l'argent réel mis dans l'application dans la journée), pas sur les cadeaux. La ligne sur la commission devient « Prix tout compris, en FCFA ». Adapte le domaine et ses tests.

**Troisième relecture de Claude (30 octobre) :** textes, confirmation, solde et D-029 sont faits. Deux points :
1. **« Applaudissements » est coupé au milieu du mot** (« Applaudissem / ents »). Un mot ne se coupe jamais : réduis-le pour qu'il tienne sur sa ligne (`FittedBox` avec `BoxFit.scaleDown`), ou garde la même taille que les autres sur une ligne.
2. **Décision du fondateur (D-030) : 1 crédit = 1 FCFA.**
   - Les prix du catalogue en crédits sont **les mêmes nombres** qu'en FCFA : Tambour 50, Flamme 100, Projecteur 200, Ola 500, Écharpe 1 000, Couronne 2 000, Trophée d'or 5 000, La Grande Arène 10 000.
   - Une recharge de 1 000 FCFA donne 1 000 crédits. Supprime le taux de conversion et la ligne « ≈ … FCFA » du solde.
   - La grille affiche « 50 crédits ». La confirmation affiche « Offrir un Tambour : 50 crédits. Il te restera 4 200 crédits. »
   - Garde la mention « Prix tout compris : 1 crédit = 1 FCFA », en petit.
   - Ajoute un test : le débit est égal au prix affiché, pour tout le catalogue.

**Relecture finale de Claude (30 octobre) :** validée. « Applaudissements » tient sur sa ligne ; 1 crédit = 1 FCFA partout (grille en crédits, confirmation « Offrir un Tambour : 50 crédits. Il te restera 4 200 crédits. », solde « 4 250 crédits ») ; plus aucun taux de conversion dans le code.
