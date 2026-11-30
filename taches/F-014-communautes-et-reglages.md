# F-014 — Communautés, abonnés, notifications, recherche, réglages, centre d'aide

- **Statut :** Validée par Claude (30 octobre)
- **Outil :** Copilot
- **Fichiers autorisés :** `apps/mobile/lib/features/` (nouveaux dossiers `communities`, `notifications`, `search`, `settings`, `help`), `apps/mobile/lib/core/widgets/` (nouveaux composants seulement), `apps/mobile/lib/app/router.dart` (ajout des routes), et l'en-tête de l'accueil (la loupe et la cloche ouvrent leurs écrans), plus `apps/mobile/test/`.
- **Images à joindre dans la discussion :** `__Maquette__/ecrans/o1-08-communautes.png`, `o3-06-abonnes.png`, `o2-10-notifications.png`, `o3-03-recherche.png`, `o2-11-parametres.png`, `o3-07-centre-aide.png`. Reproduis-les à la lettre, avec les règles d'Arène.
- **À lire :** AGENTS.md ; dans `docs/ce-qui-est-decide.md`, D-013 (protection du public) et D-028 (le compte).

## Objectif
Les derniers écrans du front. Après cette fiche, toute l'application existe, avec des données simulées, prête à être branchée sur le serveur.

## Contenu attendu
1. **Communautés** (`o1-08-communautes.png`)
   - Les onglets « Mes communautés » · « Découvrir ».
   - Chaque ligne : l'image, le nom, le nombre de membres, et « Rejoindre » ou « Membre ».
   - Les communautés sont des talents (Danse, Musique, Humour, Mode, Cuisine, Créateurs Bénin) et des tribus de créateurs (« Tribu Zenith »). **Jamais de pays contre pays, d'ethnie ni de religion** (D-013).
   - **En tête, les deux camps de la semaine** (D-033) : « Team Afrobeats » en orange contre « Team Zinli » en bleu, à la place du « Camp Orange » et du « Camp Bleu » de la maquette. Avec le nombre de membres et « Rejoindre ce camp » ; on peut en changer la semaine suivante.
2. **Abonnés et abonnements** (`o3-06-abonnes.png`)
   - Les deux onglets, chaque ligne avec l'avatar, le nom, l'emblème et « 1,2 k abonnés en commun ».
   - Le bouton « Suivre », orange, ou « Suivi », sobre.
3. **Notifications** (`o2-10-notifications.png`)
   - Les filtres Toutes · Duels · Communautés · Système.
   - Les notifications utiles : Heure du Verdict, voix décisive, nouveau badge, défi reçu, nouvel abonné, commentaire, duel en ligne.
   - Une notification non lue est marquée par un point et un texte en gras. Aucune ne pousse à acheter.
   - La cloche de l'accueil ouvre cet écran.
4. **Recherche** (`o3-03-recherche.png`)
   - Le champ « Créateur, publication, communauté… » et les filtres Tout · Créateurs · Publications · Communautés.
   - Les résultats avec l'emblème, et « Suivre » ou « Rejoindre ».
   - La loupe de l'accueil ouvre cet écran.
5. **Paramètres** (`o2-11-parametres.png`)
   - « Mon profil » avec « Modifier », puis Compte et sécurité, Notifications, Confidentialité (qui peut voir mes votes : personne par défaut), Paiements et portefeuille, Données mobiles (mode léger), Aide et support, À propos d'Arène.
   - En bas, « Se déconnecter » en rouge, avec une confirmation.
   - Dans Confidentialité : bloquer un compte, voir ses signalements.
6. **Centre d'aide** (`o3-07-centre-aide.png`)
   - « Rechercher une réponse » et les rubriques : Votes et compétitions, Cadeaux et paiements, Signaler un contenu, Compte et sécurité, Contacter l'assistance.
   - Le bouton orange « Nous contacter ».
   - **Le signalement :** une fenêtre avec les motifs (harcèlement, contenu choquant, moquerie sur le physique, triche au vote, autre) et « Envoyer ».

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Tests :**
  - Rejoindre ou quitter une communauté ;
  - Suivre ou ne plus suivre ;
  - un signalement exige un motif ;
  - « Se déconnecter » demande une confirmation.
- **Goldens à 390 × 844**, dans `test/goldens/` : `communautes.png`, `abonnes.png`, `notifications.png`, `recherche.png`, `parametres.png` et `centre-aide.png`.

## Compte rendu
- Écrans simulés ajoutés pour les communautés, les abonnés/abonnements, les notifications, la recherche, les paramètres et le centre d’aide ; routes intégrées au shell.
- L’accueil ouvre la recherche et les notifications depuis la loupe et la cloche. Les communautés hebdomadaires sont « Team Afrobeats » et « Team Zinli » ; aucune appartenance permanente « Camp Orange/Bleu » ni communauté liée à un pays, une ethnie ou une religion.
- D-028 : les votes sont privés par défaut dans les paramètres. Le signalement ne peut être envoyé sans motif ; la déconnexion demande confirmation.
- Vérifications : `flutter analyze` sans problème ; `flutter test --concurrency=1` réussi (93 tests).
- Goldens 390 × 844 générés dans `apps/mobile/test/goldens/` : `communautes.png`, `abonnes.png`, `notifications.png`, `recherche.png`, `parametres.png` et `centre-aide.png`.
- Différences visuelles restantes : les avatars et les illustrations des communautés sont des initiales et icônes de remplacement, pas les images de la maquette ; les en-têtes de recherche et d’aide n’utilisent pas le logo couronné ARÈNE des références. La navigation basse reste celle déjà décidée pour l’application (Accueil, Duels, +, Défis, Profil), et ne reprend donc pas l’onglet « Communautés » visible sur certaines images.

**Relecture finale de Claude (30 octobre) :** validée. Vérifié par Claude : `flutter analyze` sans problème, `flutter test --concurrency=1` avec 93 tests réussis ; goldens fidèles aux images jointes.
