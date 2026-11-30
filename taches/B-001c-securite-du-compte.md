# B-001c — La sécurité du compte : paramètres, appareils, vérifications

- **Statut :** Validée par Claude (30 octobre)
- **Outil :** Copilot
- **Fichiers autorisés :**
  - `apps/api/src/auth/` et une nouvelle migration `apps/api/migrations/004_securite.sql` ;
  - `apps/mobile/lib/features/settings/` ;
  - `apps/mobile/lib/features/profile/presentation/creator_profile_page.dart` et son test (le bouton « Demander la vérification ») ;
  - `apps/mobile/lib/app/router.dart` (ajout des routes) ;
  - les tests du serveur et de l'application.
- **À lire :** AGENTS.md ; `docs/backend/plan.md` (section 5) ; D-028 et D-032 dans `docs/decisions.md` ; l'écran `o2-11-parametres.png` à joindre.

## Objectif
Chacun garde la main sur la sécurité de son compte, simplement. Les créateurs, plus exposés (faux comptes, piratage), sont mieux protégés. Côté serveur, ce sont de vraies routes protégées par le jeton de B-001. Côté application, ce sont de vrais écrans, branchés sur des données simulées tant que B-002 n'a pas relié l'application au serveur.

## Contenu attendu

**1. La page « Compte et sécurité »** (ouverte par la ligne des paramètres)
- **Mon e-mail :** affiché avec « Vérifié » et une coche, ou « Renvoyer le code ». « Changer d'e-mail » envoie un code à la nouvelle adresse.
- **Mon téléphone :** facultatif ; « Ajouter » ou « Changer ».
- **Mot de passe :** « Changer », qui demande l'ancien et le nouveau. Si le compte vient de Google ou de Facebook, « Créer un mot de passe ».
- **Comptes liés :** Google et Facebook, chacun avec « Lier » ou « Délier ». **Il reste toujours au moins un moyen de se connecter** : on ne peut pas tout délier.
- **Appareils connectés :** la liste des appareils (le modèle, « cet appareil », la dernière connexion), avec « Déconnecter » pour chacun et « Déconnecter tous les autres appareils ». Cela révoque leurs jetons de renouvellement.
- **Vérification en deux étapes :** à la connexion sur un **nouvel appareil**, un code est envoyé par e-mail. Elle est **activée d'office pour les créateurs vérifiés, la régie et les administrateurs**, et facultative pour les membres.
- **Les alertes :** une notification « Nouvelle connexion sur un Tecno… : est-ce toi ? », avec « Ce n'est pas moi », qui déconnecte l'appareil et demande de changer le mot de passe.

**2. La vérification des créateurs (le bouclier, D-032)**
- Le bouton « Demander la vérification » apparaît dans le profil d'un créateur. Il ouvre un petit formulaire : les liens vers ses autres réseaux, le nombre d'abonnés, une phrase de présentation.
- **On ne demande et on ne garde aucune pièce d'identité dans l'application** (données sensibles, loi APDP). Arène vérifie l'identité en dehors de l'application : lors de la signature du contrat, ou par un appel vidéo avec l'équipe.
- Après vérification, un administrateur donne le rôle `createur_verifie`, et le bouclier apparaît. Côté serveur, il faut la route d'administration protégée par le rôle `admin`. L'écran de la régie viendra plus tard.
- Les états visibles par le créateur : « Demande envoyée », « Vérifié », ou « Refusée », avec la raison.

**3. Supprimer mon compte** (droit prévu par la loi sur les données personnelles)
- Il faut une confirmation : retaper son pseudo, puis le mot de passe ou un code.
- Le compte est désactivé tout de suite, puis supprimé définitivement après **30 jours** (on peut revenir avant).
- **Ce qui est gardé et rendu anonyme :** les voix déjà comptées dans les verdicts et le journal de l'argent. Les règles de l'argent et des votes l'exigent : on ne réécrit jamais l'histoire.

**4. Côté serveur**
- Les routes, sous `/moi/securite/...` : changer l'e-mail, le téléphone et le mot de passe ; lier et délier ; la liste et la déconnexion des appareils ; la vérification en deux étapes ; la demande de vérification ; la suppression.
- Chacune exige le jeton. Les actions sensibles (mot de passe, e-mail, délier, supprimer) redemandent le mot de passe ou un code.
- **Chaque action de sécurité est inscrite** dans un journal d'audit en ajout seul : qui, quoi, quand, depuis quel appareil.

## Vérification
- **Serveur :** les tests de bout en bout passent contre PostgreSQL. On vérifie en particulier :
  - délier le dernier moyen de connexion est refusé ;
  - « Déconnecter » rend le jeton de l'appareil inutilisable ;
  - un nouvel appareil d'un créateur vérifié exige le code ;
  - un compte supprimé ne peut plus se connecter, et ses voix passées restent comptées ;
  - seul un administrateur peut donner le bouclier.
- **Application :** `flutter test --concurrency=1`, plus les goldens `securite.png` et `verification-createur.png`.
- Une seule chose lourde à la fois. Aucune commande Git.

## Compte rendu
- Migration `004_securite.sql` et routes protégées de sécurité : coordonnées et mot de passe, comptes liés avec garde du dernier moyen de connexion, double vérification, appareils et alertes, demande de bouclier, suppression différée et restauration. Les actions sont inscrites dans le journal d'audit, y compris la restauration.
- L'application ouvre la page « Compte et sécurité » depuis les paramètres. Les données restent simulées jusqu'à B-002. Le profil créateur non vérifié ouvre le formulaire de demande ; les états « Demande envoyée », « Vérifié » et « Refusée » sont affichables, avec le motif de refus. Aucun document d'identité n'est demandé dans l'application.
- Goldens ajoutés : `apps/mobile/test/goldens/securite.png` et `apps/mobile/test/goldens/verification-createur.png` (390 × 844). L'image `o2-11-parametres.png` montre le menu des paramètres, pas l'écran intérieur de sécurité ; il n'existe donc pas de référence visuelle dédiée pour comparer ce nouvel écran.
- Vérifications : `DATABASE_URL_TEST=postgres://arene:arene@localhost:5435/arene pnpm --filter @arene/api test` — 59 réussis, 0 échec ; `cd apps/mobile && flutter analyze` — aucun diagnostic ; `cd apps/mobile && flutter test --concurrency=1` — 103 réussis.
- Limite à traiter avant livraison réelle : aucun fournisseur d'e-mail n'est configuré. Le mailer de production renvoie une indisponibilité, et le mailer de développement ne livre pas les codes. Les écrans Flutter sont simulés conformément à la fiche, en attente du raccordement prévu en B-002.

**Relecture de Claude (30 octobre) :** validée. Sécurité relue dans le code (argon2id, empreintes HMAC, rotation avec révocation de famille, vérification Google et Facebook côté serveur, clé de 32 caractères au moins). Vérifié par Claude : contrats 12/12, serveur 59/59 contre PostgreSQL, application 103 tests, analyse sans problème.
Reste pour une prochaine fiche : à côté de « Vérifié », un caractère s'affiche en carré vide (symbole absent de la police) ; utiliser une icône. Les lignes Google et Facebook pourraient montrer leurs logos officiels.
