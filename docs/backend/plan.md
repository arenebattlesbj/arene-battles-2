# Plan du backend Arène

> Version 1 du 30 octobre 2026, conçue par Claude (D-034). Le front est fini avec des données simulées. Chaque « faux dépôt » du front (`FakeDuelRepository`, `FakeFeedRepository`, `FakeWalletRepository`…) est le **contrat** que le serveur doit remplir. On les remplace un par un, sans toucher aux écrans.

## 1. Les principes (non négociables)
1. **Le serveur décide de tout** : votes, verdicts, flair, badges, coupes, séries, argent. L'application affiche ce qu'il dit.
2. **Un verdict = une seule opération** (une transaction PostgreSQL), entièrement ou pas du tout. Le résultat, l'avancée dans le tableau, la coupe, le titre, les badges « Voix décisive », le flair des pronostics et le classement des tribus changent **en même temps**, puis tout est diffusé en direct.
3. **Rien ne s'efface.** Le journal des événements, celui de l'argent (crédits) et celui du flair sont en ajout seul. On corrige par une écriture compensatoire.
4. **Idempotence.** Un vote, un achat ou un cadeau rejoué avec la même clé n'est compté qu'une fois. Les contraintes d'unicité de la base sont le dernier rempart.
5. **Les montants sont des entiers** : 1 crédit = 1 FCFA (D-030).
6. **Le vote reste secret avant le verdict** : pendant un direct, la tendance n'est jamais diffusée ; dans un duel, chacun voit la tendance seulement après son propre vote.
7. **La même seconde partout :** le verdict part **chiffré à l'avance**, et la clé n'arrive qu'à l'instant du boum.

## 2. L'architecture
- **Un monolithe modulaire NestJS** (`apps/api`). C'est un seul service à déployer, découpé en modules par domaine aux frontières strictes : un module n'appelle un autre que par son service public, jamais par ses tables. On pourra en sortir un module plus tard si l'audience l'exige.
- **PostgreSQL 17**, la source de vérité. Migrations SQL numérotées (`apps/api/migrations/NNN_nom.sql`), requêtes paramétrées avec `pg`, comme le module `battle` existant (règles pures, service, dépôt SQL, transport).
- **Redis**, à partir de l'étape B-003 :
  - la limite de fréquence (anti-robots) ;
  - plusieurs serveurs Socket.IO reliés entre eux (D-020) ;
  - les files de tâches avec BullMQ (transcodage, notifications, travaux de 21 h).
- **Le stockage d'objets**, compatible S3, derrière un CDN, pour les photos et les vidéos. Le téléphone envoie ses fichiers **directement** au stockage par une URL signée : le serveur ne transporte jamais les vidéos.
- **Un processus « ouvrier »** (le même code, un autre point d'entrée) : FFmpeg en 360p, 540p et 720p, une vignette et un aperçu flou, la correction de la lumière et le nettoyage du son.
- **Le temps réel :** Socket.IO, pour les directs, la cérémonie, les compteurs de votants et les notifications en direct. Les notifications hors de l'application passent par Firebase Cloud Messaging.
- **Le contrat de l'API :**
  - les routes REST sont décrites en OpenAPI, généré automatiquement par `@nestjs/swagger` ;
  - le client Dart est **généré** à partir de cette description, ce qui donne zéro écart entre le serveur et l'application ;
  - les événements temps réel restent dans `packages/contracts`.

## 3. Les modules et leurs tables principales

| Module | Rôle | Tables |
|---|---|---|
| `auth` | Inscription par e-mail vérifié, Google ou Facebook (D-028) ; sessions ; appareils ; Play Integrity | `users`, `auth_identities`, `email_codes`, `devices`, `refresh_tokens` |
| `profiles` | Profils, couverture, bouclier vérifié (D-032), tribus (D-033), abonnements | `profiles`, `follows`, `tribes`, `tribe_members` |
| `posts` | Publications libres (D-031), médias, J'aime, commentaires, enregistrements, stories (24 h) | `posts`, `post_media`, `likes`, `comments`, `saves`, `stories` |
| `media` | URL signées, file de transcodage, états (envoyé, en vérification, prêt, refusé) | `media_assets` |
| `duels` | Duels du quotidien, votes, tendance après son vote, Heure du Verdict à 21 h | `duels`, `duel_votes` (unique par compte, par appareil et par duel), `pronostics` |
| `verdict` | Verdicts scellés (chiffrés, clé à l'heure), la transaction du verdict | `verdicts`, `verdict_keys` |
| `glory` | Flair, badges, coupes, titres, séries, gels de série | `flair_ledger`, `badges`, `user_badges`, `trophies`, `titles`, `streaks` |
| `challenges` | Défi flash, quêtes du jour, rendez-vous du dimanche, camps de la semaine | `challenges`, `quest_progress`, `weekly_camps`, `camp_members` |
| `seasons` | Saisons, tableau à élimination, classement des tribus, générique | `seasons`, `season_matches`, `credits_roll` |
| `battle` | **Existe déjà** : grands directs, manches, vote caché, énergie | `battles`, `battle_events`, `votes`, `jury_scores` |
| `wallet` | Crédits (1 = 1 FCFA), journal comptable, plafond des recharges (D-029), Google Play, Mobile Money (D-009) | `wallet_ledger`, `purchases` (référence du fournisseur unique), `gifts_sent` |
| `feed` | Le fil « Pour toi » par curseur, le mélange et les sponsors (règles de F-012, côté serveur) | aucune ; il lit les autres modules |
| `notifications` | Notifications en direct et push, préférences | `notifications`, `push_tokens`, `notification_prefs` |
| `moderation` | Vérification avant publication, signalements, blocages, décisions, journal d'audit | `reports`, `blocks`, `moderation_actions`, `audit_log` |

## 4. La transaction du verdict (règle centrale)
À la fermeture d'un duel ou d'une manche, dans **une seule transaction** :
1. Compter les voix valides (comptes vérifiés, une voix par appareil, aucune en quarantaine).
2. Écrire le verdict : le gagnant, l'écart, et la liste des voix décisives (les votants du gagnant, quand l'écart est faible).
3. **La saison :** faire avancer le gagnant dans `season_matches`, marquer le perdant éliminé, et pour la finale, donner le titre de champion et la couronne.
4. **La gloire :** la coupe « Vainqueur de bataille », le badge « Voix décisive » et le flair des pronostics justes, en ajout seul.
5. **Les tribus :** mettre à jour le classement par participation.
6. **Le sceau :** chiffrer le verdict (AES-GCM) et préparer la clé, à libérer à l'heure de la cérémonie.

Après la validation de la transaction : envoyer le verdict chiffré à tous ; **à la seconde du boum**, envoyer la clé. Les profils, les vitrines et le tableau se mettent à jour en direct.

**Pour l'Heure du Verdict :** le vote des duels du jour ferme à 20 h 55. La transaction s'exécute, le paquet chiffré part à 20 h 58, et la clé à 21 h 00.

## 5. La sécurité
- **Mots de passe :** argon2id. Codes de vérification par e-mail, limités en nombre d'essais.
- **Google et Facebook :** le serveur vérifie lui-même le jeton d'identité ; il ne fait jamais confiance au téléphone.
- **Les sessions :**
  - un jeton d'accès court (15 min), puis un jeton de renouvellement à rotation, gardé chiffré en base ;
  - un appareil enregistré à chaque connexion ;
  - Google Play Integrity vérifié par session.
- **Les rôles :** membre, créateur vérifié, régie, admin, juré invité. Les routes de la régie et de l'administration ont leurs propres gardes. Le jeton partagé et l'identité de développement de D-020 disparaissent.
- **Contre la triche :**
  - une voix par compte et par appareil ;
  - un compte d'au moins 3 jours ;
  - un plafond de comptes par appareil ;
  - les e-mails jetables refusés ;
  - la détection des rafales, avec quarantaine ;
  - un bilan publié après chaque bataille.
- **Les secrets** sont dans `.env`, jamais dans le code. Les journaux ne contiennent ni mot de passe, ni jeton, ni contenu de message.

## 6. L'ordre des fiches (Copilot code, Claude relit, le fondateur valide)

| Fiche | Contenu | Le front qui se branche |
|---|---|---|
| **B-001** | Comptes : inscription par e-mail avec code, connexion, sessions, appareils, rôles. Google et Facebook (vérification du jeton). | Connexion, inscription |
| **B-002** | Contrat d'API : OpenAPI, client Dart généré, intercepteur de jetons, erreurs en français | Tous |
| **B-003** | Profils, tribus, abonnements, bouclier vérifié ; Redis et la limite de fréquence | Profils, communautés, abonnés |
| **B-004** | Médias : URL signées, ouvrier FFmpeg, aperçu flou, modération avant mise en ligne | Publier, publications, stories |
| **B-005** | Publications, J'aime, commentaires, enregistrements, stories | Fil, détail, stories |
| **B-006** | Duels du quotidien, votes, pronostics, fil « Pour toi » par curseur, cartes sponsorisées | Accueil, fil des duels |
| **B-007** | Le verdict : la transaction, le sceau chiffré, l'Heure du Verdict, la voix décisive | Verdict, cérémonie |
| **B-008** | La gloire : flair, badges, coupes, titres, séries ; **le Jury du Peuple** (tirage au sort vérifiable de 7 spectateurs parmi les meilleurs flairs, invitation, acceptation ou refus, remplacement ; une voix chacun, seulement plus visible) | Profil, vitrine, badges, cérémonie |
| **B-009** | Défis, quêtes, camps de la semaine ; saisons, tableau, tribus, générique | Défis, saisons |
| **B-010** | Le portefeuille : journal, Google Play vérifié, recharge Mobile Money (site web), plafond, cadeaux | Boutique, portefeuille |
| **B-011** | Les grands directs branchés : moteur existant, fournisseur vidéo, régie réelle | Grand direct |
| **B-012** | Notifications (FCM), modération, signalements, blocages, journal d'audit | Notifications, réglages |

Chaque fiche livre des règles pures testées, des tests de bout en bout contre PostgreSQL, et le faux dépôt du front remplacé par le vrai.

## 7. Ce qui revient au fondateur (au moment venu)
- **L'hébergement** (avant B-004) : un serveur en Europe de l'Ouest, proche des câbles sous-marins vers Cotonou, ou en Afrique. Avec la base gérée et ses sauvegardes.
- **Le stockage et le CDN** (avant B-004).
- **L'envoi d'e-mails** (avant B-001 en production), pour les codes de vérification.
- **Le fournisseur vidéo en direct** (avant B-011) : Agora ou LiveKit (D-004).
- **Le juriste** (avant B-010 en production) : la recharge hors application (D-009), les données personnelles (APDP), les conditions d'utilisation.
