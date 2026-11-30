# Architecture cible : solide, légère, moderne

> 29 octobre 2026, suite à D-022 (créateur en plein écran), D-023 (réseau social du vote) et D-024 (Flutter partout).
> Référence d'interface : le prototype cliquable de l'application (fil, défis, saisons, direct, cérémonie).

## Quatre principes

1. **Le serveur décide de tout.** Votes, verdicts, flair, séries, paiements : l'application affiche, le serveur tranche et garde la trace.
2. **Une seule application Flutter, légère.** Le spectateur a un téléphone de 3 Go et peu de données : tout ce qui est lourd se calcule ailleurs.
3. **Le calcul lourd n'est jamais chez le spectateur.** La scène virtuelle se fait sur le téléphone du créateur (ou nos serveurs) ; les vidéos sont recompressées par nos serveurs ; le spectateur ne fait que lire.
4. **Tout se rejoue à l'identique.** Événements numérotés, cérémonies déterministes : même heure, même séquence, même verdict sur tous les écrans.

## Vue d'ensemble

```
Téléphones (Flutter)                         Serveur (NestJS, monolithe modulaire)        Services
 Fil · Défis · Saisons · Moi  ── HTTPS ────▶  API : comptes, contenus, défis, votes   ──▶  PostgreSQL (la vérité)
 Grand direct · cérémonie     ◀─ Socket.IO ─  Temps réel : événements, cérémonies     ──▶  Redis (présence, files) quand la charge l'exige
 Lecture des vidéos, photos   ◀─ CDN ───────  Stockage, recompression vidéo et photo  ──▶  Stockage S3 + CDN
 Caméra du créateur           ── vidéo ─────▶ Direct (Agora ou LiveKit, D-004)
 Régie (Next.js)              ── HTTPS ────▶  Commandes, modération
```

## Modules du serveur

| Module | Rôle |
|---|---|
| Comptes | Connexion par SMS, appareils, rôles |
| Profils et tribus | Créateurs, abonnements, tribus qui persistent |
| Contenus | Duels vidéo et photo, défis flash, rendez-vous photo, réponses |
| Votes | Le moteur existant : une voix par compte et par téléphone, fenêtre fixée par le serveur, journal en ajout seul |
| Saisons et batailles | Le moteur de bataille existant, tableaux à élimination |
| Cérémonies | Heure de départ, verdict scellé, Heure du Verdict quotidienne |
| Flair, quêtes, séries | Points, niveaux, gels de série, cartes « J'y étais » |
| Cadeaux et paiements | Journal comptable en ajout seul, vérification des achats (D-009) |
| Modération | Analyse automatique des vidéos et photos avant publication, signalements, décisions de la régie |
| Notifications | Rappels, défis flash, verdicts (Firebase Cloud Messaging) |
| Mesures | Temps de visionnage, votes, retours, plantages, coût vidéo |

## Application Flutter

- **Système de design « nuit de stade »** : jetons de couleur (D-017), composants partagés (carte de duel, bouton ivoire, pastille de camp, carte de verdict), règles de mouvement (durées, courbes) et retours haptiques communs.
- **Fil** : défilement vertical à 60 images/s ; les deux cartes suivantes sont préchargées ; vidéos courtes en 360p ou 540p selon le réseau ; photos compressées avec un aperçu flou instantané pendant le chargement.
- **Direct et cérémonie** : vidéo plein écran par le SDK du fournisseur ; animations (lumière, éclair, confettis, Lion royal) dessinées par Flutter (CustomPainter, shaders, animations Rive). Pas de Unity.
- **État et navigation** : Riverpod, go_router, contrats d'événements générés (`lib/contracts/events.g.dart`).
- **Mode léger** : photos d'abord, vidéos au toucher, préchargement seulement en Wi-Fi ; indicateur de données consommées.
- **Partage** : chaque verdict, carte ou duel se partage au format Statut WhatsApp, avec le lien vers l'application.

## Qualité vidéo : « tu filmes dans ta chambre, tu brilles dans l'arène »

Une chaîne en cinq étapes, pour qu'un créateur filmé avec un téléphone ordinaire, dans une pièce sombre, paraisse sur scène :

1. **Coach studio** avant chaque direct : l'application analyse quelques secondes d'image (lumière, cadrage, bruit) et guide (« tourne-toi vers la fenêtre », « recule d'un pas »). Kit lampe annulaire et trépied pour les créateurs de saison.
2. **Correction automatique** : éclaircissement des vidéos sous-exposées, réduction du grain, couleurs ; Agora le propose, en mode adaptatif ([amélioration vidéo](https://docs.agora.io/en/help/integration-issues/video_enhancement), [image sous-exposée](https://docs.agora.io/en/api-reference/faq/integration/video_enhancement)) ; à couper sur les petits téléphones si besoin. **Exposition réglée sur le visage, juste pour les peaux foncées** : les appareils photo se trompent davantage sur ces peaux ([Imatest](https://www.imatest.com/equity)) ; on corrige l'exposition sans jamais éclaircir la peau ([principes Real Tone](https://store.google.com/intl/en/ideas/real-tone/)).
3. **Détourage et scène virtuelle** : la personne est détourée en temps réel ([ML Kit, environ 20 images/s sur la plupart des téléphones récents](https://developers.google.com/ml-kit/vision/selfie-segmentation/android?authuser=8), paquet Flutter [google_mlkit_selfie_segmentation](https://pub.dev/packages/google_mlkit_selfie_segmentation)), posée sur la scène, avec un liseré lumineux à la couleur de son camp, un projecteur et le reflet de la scène. Calcul chez le créateur ou sur nos serveurs, jamais chez le spectateur. Plus tard, vrai rééclairage par IA pour les grands créateurs ([Qualcomm EdgeRelight360](https://arxiv.org/abs/2404.09918v1), [RRNet, 2026](https://arxiv.org/html/2601.01865v1)).
4. **Son nettoyé** : suppression des bruits de fond ; un bon son compte autant qu'une belle image.
5. **Diffusion adaptée** : chaque spectateur reçoit la qualité que permet son réseau (360p à 720p).

Les **vidéos courtes** (duels, défis) ne sont pas en direct : nos serveurs les nettoient, les stabilisent, règlent les couleurs et la lumière, pour une qualité studio.

**Preuve à faire** : le test « Studio Arène », une petite application Flutter qui ouvre la caméra, détoure la personne, la place sur la scène avec les lumières du camp et mesure les images par seconde, sur un vrai téléphone.

## Robustesse

- **Votes** : clé d'idempotence par vote, contraintes d'unicité en base, fenêtre fixée par l'horloge du serveur ; un vote n'est confirmé qu'une fois écrit.
- **Cérémonie sans fuite** : le verdict part chiffré au début de la cérémonie, la clé arrive à la seconde du boum. Personne ne peut lire le résultat en avance, et tous les téléphones le révèlent au même instant.
- **Direct qui ne tombe pas** : reprise d'une bataille à partir du journal après un redémarrage ; si la vidéo d'un créateur coupe, la régie met en pause et la cérémonie reste possible.
- **Pics synchronisés** : la cérémonie et l'Heure du Verdict font arriver tout le monde à la même seconde. Test de charge à 10 000 connexions avant la Saison 1.
- **Suivi** : rapports de plantage (Sentry ou Crashlytics), journaux, alertes sur les erreurs de vote et de paiement.

## Cibles de performance (téléphone de 3 Go)

| Mesure | Cible |
|---|---|
| Taille de l'application installée | Moins de 40 Mo (un APK par architecture) |
| Ouverture jusqu'au fil | Moins de 3 secondes |
| Défilement du fil | 60 images/s ; 30 au minimum sur le téléphone de référence |
| Mémoire | Moins de 300 Mo |
| Données, mode léger | Moins de 5 Mo pour une minute de fil |

## Unity

Mis en pause (D-024). Le code reste dans `apps/arena` : l'intégration dans Flutter fonctionne (sprint 1) et pourra servir plus tard à un mode « arène 3D » pour les téléphones puissants.
