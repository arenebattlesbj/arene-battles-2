# Roadmap

Sprints de 2 semaines. Chaque sprint se termine par une démo sur un vrai téléphone.
Le but, le périmètre, les dates et les risques sont dans [plan-mvp.md](plan-mvp.md) (D-021).

## À faire ensuite (29 octobre 2026)

Le produit s'est élargi (D-022, D-023, D-024) : le plan D-021 et les sprints ci-dessous sont à refaire avec le nouveau périmètre.

- [ ] Test « Studio Arène » sur un vrai téléphone : caméra, détourage, scène virtuelle et lumières du camp, images par seconde (preuve de la qualité vidéo, voir [architecture.md](architecture.md))
- [ ] Refaire le plan du MVP (D-021) : défis et votes, duels vidéo et photo, cérémonie du verdict, Flutter partout, Unity en pause
- [ ] Construire la vraie application à partir du prototype ([prototypes/arene-app.html](prototypes/arene-app.html)) : d'abord le fil des duels et le vote

## Sprint 0 — Mise en place (2 à 3 jours)

- [x] Créer le dépôt `~/arene`, `CLAUDE.md`, docs, décisions, brouillon du règlement
- [x] Installer pnpm (`corepack enable pnpm`)
- [x] Installer Git LFS
- [x] Installer Unity Hub + Unity 6.6 avec le module Android (SDK 36, NDK r27, OpenJDK 17) (D-018)
- [x] Installer Unity 6.3 LTS (6000.3.27f1) avec le module Android, en solution de repli
- [x] Installer Blender (5.2.2 LTS)
- [x] Vérifier `flutter doctor` : aucun problème
- [x] Créer le dépôt GitHub privé et pousser (arenebattlesbj/arene)
- [ ] Brancher un téléphone Android d'entrée de gamme (3 Go de RAM) en débogage USB
- [x] Ouvrir un compte développeur Agora (et LiveKit Cloud) pour le test (clés dans `.env`)

## Sprint 1 — Test décisif Unity (jusqu'au 11 novembre)

Sur le téléphone de référence :
- [x] Arène simple générée par script, URP, 3 niveaux de qualité (Blender → FBX → Unity, captures sur PC)
- [ ] 2 flux vidéo 360p affichés en textures dans la scène
- [x] Un cadeau légendaire (particules + caméra) — Lion royal provisoire, sans modèle 3D (D-002)
- [x] Unity intégré dans Flutter, messages dans les deux sens : validé sur l'émulateur le 29 octobre (flutter_embed_unity 2.0 accepte Unity 6.6, pas besoin de la 6.3). Reste : test sur téléphone, temps d'ouverture réel, état de l'arène dans un service de l'application (l'écran Flutter a été reconstruit une fois)
- [ ] Mesures : images/s, RAM, chauffe après 30 min, temps d'ouverture (< 4 s)
- [ ] Décisions D-003, D-004 et D-018 confirmées ou révisées

## Sprint 2 — Fondations serveur (12 → 25 novembre)

- [x] `packages/contracts` : schéma des événements, génération Dart et C# (vérificateur et 12 tests)
- [x] Moteur de bataille : états, manches, événements numérotés, resynchronisation (moteur en mémoire et 25 tests)
- [x] Votes (fenêtre serveur, unicité) et jury : contraintes `unique(battle_id, round, user_id)` et `unique(battle_id, round, device_id)` en base
- [x] Moteur branché dans NestJS : régie en HTTP (jeton), spectateurs en Socket.IO, journal officiel en ajout seul dans PostgreSQL, diffusion seulement après enregistrement (4 tests de bout en bout, D-020)
- [ ] Connexion par code SMS, comptes, rôles (spectateur, créateur, juré, régie, admin)
- [ ] Profils des créateurs et équipes de supporters (D-016)
- [ ] Reprise d'une bataille en direct après un redémarrage du serveur (relire le journal en base)
- [ ] Jetons vidéo : les créateurs publient, les spectateurs regardent
- [ ] `apps/regie` v0 : créer une bataille, inviter créateurs et jurés, piloter manches, votes et moments (squelette Next.js 16 en place ; maquette interactive validée)

## Sprint 3 — Une bataille de bout en bout (26 novembre → 9 décembre)

- [ ] `apps/mobile` : connexion par SMS, accueil, liste des batailles, profil
- [ ] Mode créateur : caméra, passage en direct au signal de la régie, état de la connexion
- [ ] Vue juré (page web) : noter A et B sur 10
- [ ] Arène Unity branchée aux événements : score, chrono, vote, résultat
- [ ] Vote depuis l'application et moment de vérité simple
- [ ] Réactions prédéfinies du public (pas de chat libre dans le MVP)
- [ ] Démo : une vraie bataille, 2 créateurs sur leurs téléphones, 3 jurés, 10 spectateurs

## Sprint 4 — L'arène vivante (10 → 23 décembre)

- [ ] Arène v1 générée dans Blender, importée dans Unity
- [ ] Tribunes vivantes (une lumière par spectateur, ola)
- [ ] Tambour collectif et énergie par équipe, paliers d'arène, Coupe des supporters (D-012)
- [ ] Son de stade piloté par l'activité réelle

Pause des fêtes du 24 décembre au 3 janvier : elle sert aussi de réserve.

## Sprint 5 — Les moments (4 → 17 janvier)

- [ ] Cadeaux gratuits (dont celui du sponsor) et file d'attente des animations
- [ ] Lion royal avec le modèle 3D acheté
- [ ] Entrée des créateurs, moment de vérité complet, célébration finale
- [ ] Gage du perdant choisi par le public dans une liste validée par la régie (D-013)
- [ ] Carte de légende personnelle et partage WhatsApp

## Sprint 6 — L'argent (18 → 31 janvier)

- [ ] Catalogue : 3 cadeaux de base et le Lion royal, prix en FCFA, effet sur l'énergie affiché avant l'achat
- [ ] Portefeuille de crédits et journal comptable en ajout seul
- [ ] Achat de crédits par Google Play, vérifié par le serveur
- [ ] Recharge Mobile Money sur le web (FedaPay ou KkiaPay), confirmations idempotentes (D-009)
- [ ] Plafond de dépense par jour et reçus (D-013)

## Sprint 7 — Prêt pour le public (1er → 14 février)

- [ ] Signalement, blocage, coupure d'un direct depuis la régie, journal d'audit
- [ ] Rappel avant chaque bataille (notification)
- [ ] Mesures : temps de visionnage, votes, retours, plantages, coût de la vidéo
- [ ] Test de charge k6 : 1 000 connexions
- [ ] Tests sur téléphones d'entrée de gamme et réseau instable, mode Accessible
- [ ] Serveur de production : HTTPS, sauvegardes quotidiennes de la base
- [ ] Conditions d'utilisation et politique de confidentialité (brouillons pour le juriste)
- [ ] Fiche Play Store

## Répétition et test fermé (15 février → 5 mars)

- [ ] Test fermé Google Play (pour un compte personnel : 12 testeurs pendant 14 jours)
- [ ] 2 batailles de répétition avec les fans de la Saison 0
- [ ] Publication en production sur le Play Store

## Saison 1 (6 mars → 17 avril 2027)

- [ ] 7 batailles le samedi soir : quarts de finale, demi-finales, finale
- [ ] Bilan des mesures chaque semaine, petites corrections seulement
- [ ] Bilan de fin de saison et décision pour la suite

## Piste business (fondateur, en parallèle, dates limites dans le plan)

- [ ] Acheter un téléphone Android de 3 Go de RAM (5 novembre)
- [ ] Créer la société et demander le numéro D-U-N-S, pour le compte Google Play organisation (à démarrer maintenant)
- [ ] Choisir le fournisseur de SMS (18 novembre)
- [ ] Faire un vrai achat test Google Play depuis le Bénin, payé avec la MoMo Card (\*880#) (25 novembre)
- [ ] Acheter le modèle 3D du lion (licence commerciale) et une banque de sons (10 décembre)
- [ ] Saison 0 sans l'application : une bataille en direct sur TikTok ou Facebook, jury et vote gratuit par WhatsApp (12 ou 19 décembre)
- [ ] Obtenir par écrit les grilles tarifaires de FedaPay et KkiaPay, ouvrir le compte marchand (4 janvier)
- [ ] Choisir le nom définitif (15 janvier)
- [ ] Trouver un sponsor principal (31 janvier)
- [ ] Recruter les 8 créateurs et les 3 jurés de la Saison 1, signer les contrats (15 février)
- [ ] Consultation juridique avant le lancement public, dont la recharge Mobile Money hors application (D-009) (15 février)
