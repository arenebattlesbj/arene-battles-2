# B-001 — Les comptes : inscription, connexion, sessions, appareils

- **Statut :** Validée par Claude (30 octobre)
- **Outil :** Copilot
- **Fichiers autorisés :**
  - `apps/api/src/auth/` (à créer) et `apps/api/migrations/002_comptes.sql` (à créer) ;
  - `apps/api/src/app.module.ts` et `apps/api/src/config.ts` (brancher le module et ses réglages) ;
  - `apps/api/src/battle/` : seulement le point 5 ;
  - `.env.example` à la racine, le fichier d'exemple réellement utilisé par le projet ;
  - `apps/api/package.json` : **seulement** les dépendances `argon2` et `jose`, autorisées par Claude.
- **À lire :** AGENTS.md ; `docs/backend/plan.md` (sections 1, 2, 3 et 5) ; D-016, D-020 et D-028 dans `docs/decisions.md` ; le module `apps/api/src/battle/`, **le modèle à suivre** (règles pures, service, dépôt SQL, transport).

## Objectif
Remplacer l'identité de développement par de vrais comptes. On s'inscrit par **e-mail vérifié**, ou avec **Google** ou **Facebook** ; le téléphone est facultatif (D-028). Cette fiche ne concerne que le serveur : l'application se branchera en B-002.

## Contenu attendu

**1. La migration `002_comptes.sql`** (on ne modifie jamais `001_init.sql`)
- `users` : l'identifiant (uuid), l'e-mail (unique, sans tenir compte des majuscules), la date de vérification de l'e-mail, l'empreinte du mot de passe (vide pour un compte Google ou Facebook), le pseudo (unique), le téléphone (facultatif), la date de création et l'état (actif, suspendu).
- `auth_identities` : le compte, le fournisseur (`google` ou `facebook`) et l'identifiant chez ce fournisseur, avec unique (fournisseur, identifiant).
- `email_codes` : l'empreinte du code à 6 chiffres, son usage (vérification, mot de passe oublié), sa date d'expiration (15 min) et le nombre d'essais (5 au plus).
- `devices` : la clé de l'appareil, la plateforme, la date de première et de dernière connexion.
- `refresh_tokens` : l'empreinte du jeton, l'appareil, l'expiration (30 jours), la révocation, et le jeton qui l'a remplacé.
- `user_roles` : `membre`, `createur_verifie`, `regie`, `admin`.

**2. Les règles pures** (`auth/auth.ts`, sans NestJS ni base de données, testées seules)
- Le format de l'e-mail ; un mot de passe de 8 caractères au moins ; un pseudo de 3 à 24 caractères, lettres, chiffres, point et tiret bas.
- La validité d'un code : bon code, non expiré, essais restants.
- Le plafond de comptes par appareil : 3 comptes créés sur 30 jours au plus.
- Le refus des e-mails jetables, à partir d'une petite liste de domaines dans `auth/domaines-jetables.ts`.

**3. Les routes** (`auth.controller.ts`, entrées validées avec class-validator, messages d'erreur en français)
- `POST /auth/inscription` (e-mail, mot de passe, pseudo, téléphone facultatif, clé d'appareil) : crée le compte et envoie un code.
- `POST /auth/verification` (e-mail, code) : marque l'e-mail comme vérifié et renvoie les jetons.
- `POST /auth/connexion` (e-mail ou téléphone, mot de passe, clé d'appareil) : renvoie les jetons. Après 5 échecs, un délai de 15 min.
- `POST /auth/google` (jeton d'identité) et `POST /auth/facebook` (jeton d'accès) : **le serveur vérifie lui-même** le jeton auprès du fournisseur, puis crée ou retrouve le compte. Google : vérification de la signature avec `jose` et les clés publiques de Google, contrôle de l'audience. Facebook : appel à `debug_token` de l'API Graph. La vérification passe par une interface `IdentityVerifier`, remplacée par une fausse dans les tests.
- `POST /auth/renouveler` : la **rotation** du jeton de renouvellement. Réutiliser un ancien jeton révoque toute la famille, pour qu'un jeton volé ne serve plus.
- `POST /auth/deconnexion`, `POST /auth/mot-de-passe-oublie` et `POST /auth/nouveau-mot-de-passe`.
- `GET /moi` : le compte connecté et ses rôles.
- **L'envoi des codes** passe par une interface `Mailer`. En développement, `ConsoleMailer` écrit le code dans le journal. Le vrai fournisseur viendra plus tard (choix du fondateur).

**4. La sécurité**
- Les mots de passe sont chiffrés avec **argon2id**, et les codes et jetons de renouvellement sont gardés **sous forme d'empreinte**, jamais en clair.
- Le jeton d'accès est un JWT signé de 15 min (`JWT_SECRET` dans `.env`). Un `AuthGuard` le vérifie, et un `RolesGuard` vérifie les rôles.
- Une limite de fréquence simple en mémoire sur les routes `/auth/*` (10 requêtes par minute et par adresse). Redis la remplacera en B-003.
- Rien dans les journaux : ni mot de passe, ni code, ni jeton.
- Les nouvelles clés vont dans `.env.example` (`JWT_SECRET`, `GOOGLE_CLIENT_IDS`, `FACEBOOK_APP_ID`, `FACEBOOK_APP_SECRET`), **jamais** dans `.env` ni dans le code.

**5. Brancher les grands directs** (`battle/`)
- Le Socket.IO des batailles lit le JWT dans `handshake.auth.token`, et en tire le compte, l'appareil et l'ancienneté.
- Dans le moteur, le champ `Voter.phoneVerified` devient `accountVerified` (e-mail vérifié, Google ou Facebook), avec ses tests mis à jour.
- L'identité de développement (`ARENE_DEV_IDENTITY=1`) reste **seulement pour les tests**, et ne s'active jamais en production.
- La régie demande le rôle `regie` (JWT) à la place du jeton partagé `REGIE_TOKEN`. Garde `REGIE_TOKEN` en secours seulement si `NODE_ENV` vaut `development`.

## Vérification
- `docker compose up -d --wait db`, puis `pnpm --filter @arene/api build`.
- `DATABASE_URL_TEST=postgres://arene:arene@localhost:5435/arene pnpm --filter @arene/api test` : tout passe, **les 33 tests existants compris**.
- **Nouveaux tests de bout en bout**, contre PostgreSQL :
  - inscription, code, vérification, connexion, puis `/moi` ;
  - un e-mail ou un pseudo déjà pris est refusé ;
  - un e-mail jetable est refusé ;
  - un mauvais code 5 fois bloque ;
  - après 5 mauvais mots de passe, il faut attendre ;
  - la rotation du jeton de renouvellement, et la réutilisation d'un ancien jeton qui révoque la famille ;
  - Google et Facebook avec un `IdentityVerifier` simulé ;
  - un 4e compte sur le même appareil est refusé ;
  - un vote de bataille sans jeton est refusé, et accepté avec un jeton.
- Une seule chose lourde à la fois (le PC a 14 Go). Aucune commande Git.

## Compte rendu

- Comptes par e-mail vérifié, connexion par e-mail ou téléphone, OAuth Google/Facebook vérifié côté serveur, renouvellement rotatif, déconnexion, mot de passe oublié/réinitialisé et consultation de `/moi` implémentés.
- Migration `002_comptes.sql`, règles pures, dépôts PostgreSQL, contrôleurs et gardes ajoutés. Les directs utilisent désormais les comptes vérifiés ; les commandes de régie exigent le rôle `regie` ou `admin`. Le jeton partagé reste limité au développement.
- Sécurité : mots de passe Argon2id ; codes et jetons de renouvellement stockés sous forme d’empreintes ; limitation des tentatives et des requêtes d’authentification ; le statut et les rôles sont revérifiés en base à l’authentification.
- Configuration ajoutée au `.env.example` racine, utilisé par le projet. Aucun secret réel n’a été ajouté.
- Vérification finale : `DATABASE_URL_TEST=postgres://arene:arene@localhost:5435/arene pnpm --filter @arene/api test` — compilation réussie, **49 tests réussis, 0 échec, 0 test ignoré**.
- Point à arbitrer : le point 3 demande à `ConsoleMailer` de journaliser le code, alors que le point 4 interdit explicitement tout code dans les journaux. La règle de sécurité a prévalu : `ConsoleMailer` n’écrit qu’un message générique. Un vrai fournisseur d’e-mail sera nécessaire pour permettre la vérification hors tests.

**Relecture de Claude (30 octobre) :** validée. Sécurité relue dans le code (argon2id, empreintes HMAC, rotation avec révocation de famille, vérification Google et Facebook côté serveur, clé de 32 caractères au moins). Vérifié par Claude : contrats 12/12, serveur 59/59 contre PostgreSQL, application 103 tests, analyse sans problème.
