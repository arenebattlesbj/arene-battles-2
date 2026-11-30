# B-001b — Mettre le moteur des directs à jour : le public décide seul (D-025)

- **Statut :** Validée par Claude (30 octobre)
- **Outil :** Copilot
- **Fichiers autorisés :** `apps/api/src/battle/`, `apps/api/migrations/003_jury_facultatif.sql` (à créer), `packages/contracts/src/schema.ts` (un champ, point 4) et les fichiers qu'il génère, et les tests.
- **À lire :** D-025 dans `docs/decisions.md` (le public décide seul ; le jury seulement pour un événement spécial) et `docs/regles-bataille.md`.

## Objectif
Le moteur des grands directs date d'avant D-025 : il **exige** encore 2 ou 3 jurés, et le jury pèse 50 %. On le met en accord avec la décision : **sans jury par défaut, le public décide seul** ; un jury de 2 ou 3 personnes reste possible pour un événement spécial. On ne supprime rien : la table `jury_scores` est gardée.

## Contenu attendu
1. **Les règles** (`rules.ts`, `battle.ts`)
   - Une bataille se crée **sans juré**, ou avec 2 ou 3 jurés différents. Aucune autre taille n'est acceptée (erreur `JURY_SIZE`).
   - Sans jury, `submitJuryScore` refuse avec l'erreur `NO_JURY`, et le message « Cette bataille se joue au vote du public seul. ».
   - Au moment de vérité, le jury compte seulement s'il existe et si la manche n'est pas la manche décisive. Sinon, le calcul « public seul » existant est utilisé (il sert déjà pour la manche décisive). À égalité de voix, la manche est nulle (D-019).
2. **La base :** la migration `003_jury_facultatif.sql` remplace la contrainte `cardinality(jurors) between 2 and 3` par « 0, ou entre 2 et 3 ». **Ne modifie jamais `001_init.sql`.**
3. **L'API :** dans `battles.controller.ts`, les jurés deviennent **facultatifs** (`@IsOptional`, au plus 3), avec une liste vide par défaut.
4. **Le contrat :** `ROUND_REVEALED` reçoit le champ `juryCounted` (vrai ou faux), pour que l'écran sache s'il doit montrer la part du jury. Ensuite :
   - `pnpm --filter @arene/contracts generate`,
   - `pnpm --filter @arene/contracts test`,
   - `pnpm --filter @arene/contracts check`.

## Vérification
- Les tests existants passent, adaptés au besoin. Ceux du jury restent, comme cas d'un événement spécial.
- **Nouveaux tests :**
  - une bataille sans jury se joue de bout en bout au vote du public seul, avec `juryCounted` faux et `submitJuryScore` refusé ;
  - avec 1 seul juré, la bataille est refusée ;
  - les tests de bout en bout créent une bataille sans juré.
- `DATABASE_URL_TEST=postgres://arene:arene@localhost:5435/arene pnpm --filter @arene/api test` : tout passe. Aucune commande Git.

## Compte rendu

- Le moteur accepte désormais zéro juré ou 2 à 3 jurés distincts. Sans jury, une manche normale est calculée au vote du public seul ; une égalité des voix reste nulle. L'envoi d'une note est refusé avec `NO_JURY` et le message demandé.
- La migration `003_jury_facultatif.sql` remplace la contrainte de taille sans modifier `001_init.sql`. L'API accepte l'absence de `jurors` (liste vide par défaut) et refuse un seul juré.
- `ROUND_REVEALED` transporte `juryCounted`, faux sans jury ou pour une manche décisive, vrai lorsque le jury d'un événement spécial est compté. Le contrat TypeScript, Dart et C# a été régénéré.
- Tests réussis :
  - `pnpm --filter @arene/contracts generate`
  - `pnpm --filter @arene/contracts test` — 12 réussis ;
  - `pnpm --filter @arene/contracts check` — réussi ;
  - `DATABASE_URL_TEST=postgres://arene:arene@localhost:5435/arene pnpm --filter @arene/api test` — compilation réussie, **53 tests réussis, 0 échec, 0 test ignoré**, contre PostgreSQL.
- À relire : `docs/regles-bataille.md` conserve une ancienne règle de score 50 % public / 50 % jury ; D-025 la remplace pour les batailles ordinaires. Ce document n'est pas dans les fichiers autorisés et n'a pas été modifié.

**Relecture de Claude (30 octobre) :** validée. Sécurité relue dans le code (argon2id, empreintes HMAC, rotation avec révocation de famille, vérification Google et Facebook côté serveur, clé de 32 caractères au moins). Vérifié par Claude : contrats 12/12, serveur 59/59 contre PostgreSQL, application 103 tests, analyse sans problème.
