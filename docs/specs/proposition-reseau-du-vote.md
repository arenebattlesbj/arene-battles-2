# Proposition : le réseau social où le public décide

> Proposée le 29 octobre 2026 (D-023), à valider par le fondateur. Version visuelle et interactive partagée avec lui.
> Ce document garde l'essentiel pour les prochaines sessions.

## L'idée

TikTok te fait regarder ; ici, chaque vidéo pose une question et ta réponse compte. Une voix par personne, un reçu pour chaque voix, un verdict révélé en direct. La personne filmée prend tout l'écran (D-022) ; l'arène 3D est la foule rendue visible.

## Ce que le marché dit (recherche du 29 octobre 2026)

| Constat | Le manque | Source |
|---|---|---|
| 58 % des cadeaux TikTok LIVE sont offerts pendant les batailles en tête-à-tête | Chez TikTok, l'argent décide du vainqueur | [Voxbooster, données Sensor Tower](https://voxbooster.com/de/blog/virtual-gifting-statistics-2026/) |
| 1,53 milliard de votes en une saison de Big Brother Naija | Totaux ni publiés à chaque saison ni vérifiés de façon indépendante | [MarketingEdge](https://marketingedge.com.ng/multichoice-invests-n5-5bn-gets-1-53bn-votes-in-bbn-allstars-season-8/), [Techeconomy](https://techeconomy.ng/bbnaija-153-billion-votes-160m-prize-and-a-reputation-question-that-remains-unanswered) |
| 32 % des comptes Kalshi (pronostics) sont de la génération Z | Au Bénin, les jeux d'argent sont interdits hors Loterie nationale | [Sigma](https://sigma.world/news/young-adults-trade-5b-kalshi/), [loi béninoise](https://sgg.gouv.bj/doc/loi-2002-28/download) |
| Aucune application de sondage « à la TikTok » n'a percé à grande échelle (Zoplo, Polly, Loop) | Un vote sans spectacle ni enjeu ne retient personne | [Zoplo](https://app.welcometothejungle.com/companies/Zoplo), [Polly](https://www.ycombinator.com/companies/polly) |

Ce qui n'existe nulle part : vidéo courte, grands directs, vote infalsifiable et Mobile Money dans une seule application.

## Les cinq formats

| Format | Rythme | Principe |
|---|---|---|
| Duels | Chaque jour | Fil vertical ; chaque publication oppose deux vidéos autour d'une question ; résultat visible après son vote ; les créateurs se défient |
| Grands directs | Chaque semaine | Les batailles déjà construites (moteur, temps réel, régie, arène), créateur en plein écran |
| Flair | Permanent | Pronostic avant chaque verdict ; points, badges, classements, invitation à être juré ; jamais d'argent en jeu |
| Concours | Plusieurs jours | Créés par des organisateurs (Miss, artistes, maquis, écoles) ; vote gratuit quotidien ; classement masqué les 48 dernières heures ; finale en direct |
| Votes officiels | À la demande | Organisations seulement ; liste de votants vérifiée ; vote secret ; reçu pour vérifier que sa voix a compté |

## Règles d'or

1. Une personne, une voix (SMS, un vote par téléphone, présence).
2. L'argent fait vibrer l'arène, jamais gagner (D-007, D-012).
3. Chaque voix a son reçu (journal en ajout seul, déjà en place pour les batailles).
4. L'humain d'abord (D-022).

## Argent

Saison 1 : cadeaux et soutiens pendant les directs, sponsors. Phase 2 : concours clés en main pour organisateurs, duels et sondages de marque avec tableau des résultats. Phase 3 : votes officiels, abonnement super-fan (jamais de voix en plus).
Jamais : voix à acheter, paris d'argent, publicité qui coupe un moment décisif.

## Étapes

- **Saison 1, printemps 2027, Bénin** : grands directs, duels lancés par les créateurs invités, flair, sondages pendant les directs.
- **Phase 2, été 2027** : duels ouverts à tous avec modération, concours, duels de marque.
- **Phase 3, fin 2027** : votes officiels, Togo, Côte d'Ivoire, Nigeria, abonnement.

## Garde-fous

Jamais de duel sur le physique d'une personne ; jamais d'argent dans les pronostics ; jamais de politique (D-013) ; votes officiels réservés aux organisations, pas aux élections publiques ; avis juridique sur les concours avec prix et les données d'opinion (APDP).

## Impact sur le plan (si validé)

Duels et Flair dans la Saison 1 : environ deux sprints de plus, début de saison vers début avril 2027 au lieu du 6 mars. Le moteur de vote, le serveur temps réel, la régie et l'arène sont réutilisés tels quels.

## Idées ajoutées le 29 octobre 2026 (après le prototype de l'interface)

Le fondateur valide la direction ; le prototype cliquable de l'application sert de référence pour l'interface.

| Idée | Principe | Appui |
|---|---|---|
| **La Cérémonie du verdict** (façon Ballon d'Or) | Présentée par le sponsor ; les nominés ; le jury montre ses notes ; le vote du public reste scellé ; décompte 3-2-1 avec le téléphone qui vibre ; le nom et la photo du vainqueur surgissent à la même seconde sur tous les écrans (heure fixée par l'horloge du serveur), confettis d'or, clameur | Le rendez-vous partagé rassemble : HQ Trivia a réuni 2,38 millions de joueurs en même temps ([TechCrunch](https://techcrunch.com/2020/02/14/hq-trivia-shuts-down)) |
| **« Crie avec l'arène »** | Pendant la révélation, chacun tape pour faire monter le cri collectif ; record de la saison | |
| **La Scène virtuelle** | Le créateur filme depuis chez lui ; son téléphone détoure la personne et la place sur la scène de l'arène. Le calcul se fait chez le créateur (ou sur nos serveurs), jamais chez le spectateur : un téléphone de 3 Go reçoit une vidéo déjà enrichie | Agora propose le fond virtuel en Flutter, avec vérification de l'appareil ([doc Agora](https://docs.agora.io/en/realtime-media/video/build/apply-video-effects/virtual-background/flutter.md)) ; les téléphones d'entrée de gamme ne le gèrent pas tous ([Zego](https://www.zegocloud.com/docs/live-streaming-ios/video/object-segmentation)) |
| **L'Heure du Verdict** | Chaque soir à 21 h, tous les duels du jour sont révélés d'un coup, en une minute de cérémonie : un rituel quotidien | Rituel quotidien de BeReal, 40 millions d'utilisateurs par mois, 85 % de génération Z ([TechCrunch](https://techcrunch.com/2025/04/10/bereal-which-says-it-has-40m-monthly-users-is-rolling-out-ads-in-the-u-s)) |
| **Cartes « J'y étais »** | Les spectateurs présents en direct reçoivent une carte à collectionner (match, siège dans l'arène) ; impossible à obtenir après coup | |
| **Regarder en tribu** | Salon de tribu : on voit les réactions de ses amis pendant le direct | Les 18-24 ans sont ceux qui regardent le plus à plusieurs ([StreamTV Insider](https://www.streamtvinsider.com/video/co-viewing-gaining-popularity-but-mostly-younger-viewers)) |

Leçons de HQ Trivia à respecter : renouveler les formats (saisons, catégories), un direct qui ne plante jamais (test de charge, reprise après panne), des récompenses qui ne se diluent pas.

### La révélation, version 2 (demandée par le fondateur)

Plus de décompte 3-2-1. Après les nominés et les notes du jury, les deux candidats passent dans l'ombre ; une lumière va de l'un à l'autre, s'emballe, ralentit, s'attarde sur le perdant, puis tombe sur le vainqueur ; une seconde de silence et de noir ; puis l'éclair, le nom, la photo (la réaction du gagnant en direct) et les confettis d'or. Le perdant sort sous les applaudissements, jamais humilié (D-013).
Pendant toute la séquence, le spectateur garde le doigt sur son favori ; le téléphone vibre à chaque passage de la lumière ; s'il a tenu jusqu'au bout pour le vainqueur, il gagne du flair.
Le serveur envoie l'heure de départ et le résultat ; chaque téléphone joue la même séquence au même instant, pour que tout le monde crie en même temps.

## Des défis partout (29 octobre 2026)

Le cœur reste le même : chaque défi finit en vote.

| Défi | Principe | Appui |
|---|---|---|
| Duel photo, défi photo à quatre | Les photos se votent comme les vidéos (couchers de soleil, plats, créations) ; on touche ou on glisse vers sa préférée | |
| Défi flash | Dix minutes pour répondre (« ta meilleure danse sur Gbê ») ; les trois meilleures réponses passent au vote du grand direct | Les défis de danse africains dépassent les millions de vidéos ([TechCabal](https://techcabal.com/zu/?p=86700)) |
| Quêtes du jour | Trois petites missions (voter, pronostiquer, partager) ; réussies, elles donnent du flair et un gel de série | La série de Duolingo : plus de 10 millions d'utilisateurs avec 365 jours d'affilée ([Pocket Gamer](https://www.pocketgamer.biz/more-than-10-million-duolingo-users-have-a-365-day-streak)) |
| Rendez-vous photo du dimanche | Tout le monde poste à la même heure sur le même thème | Rollcall de Locket : plus d'un quart des utilisateurs actifs postent chaque semaine ([TechCrunch](https://techcrunch.com/2025/11/03/lockets-social-app-is-picking-up-steam-with-gen-alpha)) |
| Choisis ton camp | Une rivalité de la semaine (Team Afrobeats contre Team Zinli) ; tes votes comptent pour ton camp. Jamais pays, ethnie ni religion (D-013) | Rivalité « Pick a team » Nigeria contre Afrique du Sud ([Legit](https://www.legit.ng/people/family-relationship/1536403-pick-a-team-reactions-nigeria-south-africa-battle-moves-video-trends/)) |

## Ce qu'aucun réseau social ne peut offrir (29 octobre 2026)

Sur les autres réseaux, un « j'aime » ne décide de rien. Chez nous, chaque voix pèse : ces idées en tirent des émotions que personne d'autre ne peut créer.

| Idée | Principe | Dans le prototype |
|---|---|---|
| **Le générique de fin de saison** | À la finale, un générique de cinéma défile dans l'arène : créateurs, jury, Jury du Peuple, records… puis les noms de tous ceux qui ont voté. Le tien passe en or. Partageable : « mon nom est dans le générique » | Oui |
| **La voix décisive** | Le serveur connaît l'écart exact. « Il a manqué 214 voix à Afi : la tienne fait partie de celles qui ont tenu. » Le profil compte les voix décisives | Oui |
| **Le Jury du Peuple** | Chaque samedi, 7 spectateurs tirés au sort parmi les meilleurs flairs montent sur scène, visage et avis affichés dans l'arène. Le règlement ne change pas : leur voix compte comme les autres, mais toute l'arène la voit | Oui |
| **Les tribunes des maquis** | Les maquis et bars s'inscrivent comme tribunes ; leurs clients tapent ensemble ; le maquis qui crie le plus fort gagne un prix du sponsor. Le vote quitte l'écran et descend dans la rue | Non |
| **Devine le pourcentage** | Avant le verdict, on devine le score du public (« Sèna à 57 % ») ; plus on est proche, plus on gagne de flair. Lire la foule devient un talent | Non |
| **Le créateur te voit** | Chaque spectateur a son siège dans la tribune virtuelle ; le créateur voit les sièges qui crient et peut remercier en direct « Afiavi, siège 4 812 » | Non |
