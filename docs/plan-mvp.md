# Plan du MVP — Arène, Saison 1

> Version 1 du 29 octobre 2026, proposée par Claude, à valider par le fondateur (D-021).
> Les tâches détaillées, à cocher, sont dans [roadmap.md](roadmap.md). Ce plan dit **quoi**, **quand** et **pourquoi**.

## 1. Le but

Lancer la **Saison 1** au Bénin, sur Android : 8 créateurs, une bataille en direct chaque samedi soir, financée par un sponsor. On veut prouver trois choses avant d'aller plus loin :

1. **On aime regarder** : le public reste jusqu'au moment de vérité.
2. **On participe sans payer** : vote gratuit, tambour, cadeaux gratuits.
3. **On revient** la semaine suivante, et une petite part du public paie pour soutenir son équipe.

## 2. Le MVP est terminé quand…

- [ ] Une bataille complète se joue en direct : deux créateurs sur leurs téléphones, trois jurés, la régie, des centaines de spectateurs, sans désynchronisation.
- [ ] L'arène tient 30 images/s sur un téléphone de 3 Go de RAM en mode Accessible et s'ouvre en moins de 4 secondes.
- [ ] Le vote gratuit, le jury, le moment de vérité et le résultat officiel fonctionnent selon le règlement v0.2.
- [ ] Énergie, tambour, Coupe des supporters, 3 cadeaux de base et le Lion royal font vivre l'arène, sans jamais toucher au score.
- [ ] On peut acheter des crédits par Google Play et par recharge Mobile Money, vérifiés par le serveur, inscrits au journal comptable.
- [ ] La régie peut signaler, bloquer, couper un direct ; tout est tracé.
- [ ] Conditions d'utilisation et politique de confidentialité validées par un juriste.
- [ ] L'application est publiée sur le Play Store.

## 3. Ce qui est dans le MVP, et ce qui attend

| Dans le MVP | Pourquoi |
|---|---|
| Connexion par code SMS, profils, rôles (spectateur, créateur, juré, régie) | Un vote par personne vérifiée (D-011, D-016) |
| Batailles programmées par l'équipe, créateurs et jurés invités | Format émission (D-006) |
| Mode créateur dans l'application : caméra, passage en direct au signal de la régie | Les créateurs jouent depuis leur téléphone |
| Vue juré (page web) : noter A et B sur 10 | Jury indépendant (D-011) |
| Vidéo en direct des deux créateurs dans l'arène 3D | Le cœur du spectacle |
| Une arène, 3 niveaux graphiques | Téléphones modestes compris |
| Score, chrono, vote caché, jury, moment de vérité, résultat | Règlement v0.2, D-010 |
| Équipes de supporters, tambour, énergie, paliers, Coupe des supporters | D-012 |
| 1 cadeau gratuit (sponsor), 3 cadeaux de base, 1 légendaire (Lion royal) | Vision, D-015 |
| Gage du perdant, choisi par le public dans une liste validée | Règlement, D-013 |
| Carte de légende et partage WhatsApp | Faire venir de nouveaux spectateurs |
| Crédits : Google Play et recharge Mobile Money web | D-009 |
| Régie : pilotage, invitations, modération, journal d'audit | Le serveur décide, l'équipe pilote |
| Rappel avant chaque bataille (notification) | Faire revenir le public |
| Mesures : temps de visionnage, votes, retours, plantages, coût vidéo | Prouver le but (section 1) |

| Pas dans le MVP | Quand |
|---|---|
| Chat libre (le public a des réactions prédéfinies) | Après le pilote, avec une vraie modération |
| Promoteurs externes qui organisent leurs batailles | Saison 2 au plus tôt (D-006) |
| Part des cadeaux versée aux créateurs | Après l'avis du juriste (D-014) |
| Plusieurs arènes, éléments décoratifs, abonnement supporter | Après le pilote (D-015) |
| Rediffusions vidéo des batailles | Après le pilote (coût de stockage) |
| iPhone | Après le pilote |

## 4. Où on en est (29 octobre)

| Brique | Fait | Reste |
|---|---|---|
| Serveur `apps/api` | Moteur de bataille, temps réel Socket.IO, PostgreSQL, votes uniques en base, 29 tests | Comptes SMS, rôles, reprise après redémarrage, jetons vidéo, cadeaux, paiements, modération, notifications, mesures |
| Contrats `packages/contracts` | 20 événements, générés en TypeScript, Dart et C# | Événements des cadeaux gratuits et des réactions |
| Régie `apps/regie` | Maquette interactive validée, squelette Next.js 16 | Tout l'écran réel |
| Application `apps/mobile` | Squelette Flutter, dépendances installées | Tout |
| Arène `apps/arena` | Arène générée par script, 3 niveaux, Lion royal provisoire, 30 i/s mesurés | Vidéos, branchement aux événements, foule vivante, moments, intégration dans Flutter |
| Arène Blender `art/blender` | Arène v0 générée par script | Arène v1 |

## 5. Calendrier

Sprints de 2 semaines, chacun termine par une démo sur un vrai téléphone. Les dates supposent un rythme régulier ; la pause des fêtes sert aussi de réserve.

```
Oct     Nov            Déc              Jan              Fév              Mars       Avr
 |S1 fin|  S2  |  S3  |  S4  |  pause |  S5  |  S6  |  S7  | répétition |  SAISON 1  |
 29 oct    12 nov 26 nov 10 déc 24 déc   4 jan 18 jan 1 fév  15 fév       6 mars → 17 avril
                              ▲ Saison 0 (hors application)
```

| Étape | Dates | Objectif | Démo de fin |
|---|---|---|---|
| **Sprint 1 (fin) — Test décisif** | 29 oct → 11 nov | Unity dans Flutter, 2 vidéos dans l'arène, mesures sur 3 Go | L'application s'ouvre, entre dans l'arène, deux vidéos jouent sur les écrans géants |
| **Sprint 2 — Fondations serveur** | 12 → 25 nov | Comptes SMS, rôles, profils, reprise, jetons vidéo, régie v0 | La vraie régie pilote une bataille ; des comptes vérifiés votent |
| **Sprint 3 — Bataille de bout en bout** | 26 nov → 9 déc | Application (accueil, liste, profil), mode créateur, vue juré, arène branchée aux événements | Vraie bataille : 2 créateurs sur leurs téléphones, 3 jurés, 10 spectateurs |
| **Sprint 4 — L'arène vivante** | 10 → 23 déc | Arène v1, tribunes vivantes, tambour, énergie, Coupe, son de stade | 50 spectateurs (réels et simulés) font vivre l'arène |
| Pause des fêtes, réserve | 24 déc → 3 jan | Rattraper un retard éventuel | |
| **Sprint 5 — Les moments** | 4 → 17 jan | Cadeaux gratuits, Lion royal avec modèle 3D, entrée des créateurs, moment de vérité, gage, carte de légende | Bataille complète avec tous les moments |
| **Sprint 6 — L'argent** | 18 → 31 jan | Catalogue en FCFA, portefeuille, journal comptable, Google Play, recharge Mobile Money, plafond de dépense | Achat réel d'un petit montant par les deux chemins, puis cadeau envoyé |
| **Sprint 7 — Prêt pour le public** | 1 → 14 fév | Modération, notifications, mesures, test de charge 1 000 connexions, mode Accessible, production, textes légaux | Répétition générale sur le serveur de production |
| **Répétition et test fermé** | 15 fév → 5 mars | Test fermé Google Play, 2 batailles de répétition, corrections, publication | Application publique sur le Play Store |
| **Saison 1** | 6 mars → 17 avril 2027 | 7 batailles : quarts (4 samedis), demi-finales (2), finale (1) | Bilan chaque semaine |
| **Bilan** | Fin avril 2027 | Décider la suite à partir des mesures | Saison 2, iPhone, promoteurs ? |

## 6. Ce que seul le fondateur peut faire

Ces actions conditionnent le calendrier : un retard ici décale le lancement.

| Action | Avant le | Pourquoi c'est urgent |
|---|---|---|
| Acheter un téléphone Android de 3 Go de RAM | 5 nov | Mesures du sprint 1 (le tien a l'écran cassé) |
| Créer la société, demander le numéro D-U-N-S | Démarrer maintenant | Le D-U-N-S peut prendre plusieurs semaines ; il faut un compte Google Play « organisation » |
| Faire un achat test Google Play avec la MoMo Card (\*880#) | 25 nov | Confirme le chemin de paiement n° 1 (D-009) |
| Choisir le fournisseur de SMS (prix par SMS vers MTN et Moov) | 18 nov | La connexion par SMS est au sprint 2 |
| Saison 0 : une bataille en direct sur TikTok ou Facebook, vote par WhatsApp | 12 ou 19 déc | Mesurer l'intérêt, trouver les premiers fans, convaincre un sponsor |
| Acheter le modèle 3D du lion (licence commerciale) et une banque de sons | 10 déc | Sprints 4 et 5 (D-002) |
| Obtenir les grilles FedaPay et KkiaPay, ouvrir le compte marchand | 4 jan | Sprint 6 (les clés de test sont nécessaires dès le 18 janvier) |
| Choisir le nom définitif | 15 jan | Fiche Play Store, logo, textes légaux |
| Trouver le sponsor principal | 31 jan | Il paie les cachets et le prix de la saison (D-014) |
| Recruter les 8 créateurs et 3 jurés, signer les contrats | 15 fév | Saison 1 ; contrats validés par le juriste |
| Consultation juridique : conditions d'utilisation, confidentialité (APDP), recharge hors application, contrats | 15 fév | Obligatoire avant le public (D-009, D-014) |

## 7. La Saison 1, et comment on la juge

**Format :** 8 créateurs de notoriété comparable, tableau à élimination directe, une bataille chaque samedi soir. L'équipe organise tout (D-006). Rappel envoyé avant chaque bataille.

**Cibles de départ** (à confirmer après la Saison 0) :

| Indicateur | Cible |
|---|---|
| Spectateurs connectés pendant une bataille | 300 au début, 1 000 en finale |
| Spectateurs qui restent jusqu'au résultat | 50 % ou plus |
| Spectateurs qui participent gratuitement (vote ou tambour) | 60 % ou plus |
| Spectateurs qui reviennent la semaine suivante | 30 % ou plus |
| Spectateurs qui paient au moins une fois dans la saison | 3 % ou plus |
| Batailles interrompues par une panne du serveur | 0 |
| Plantages de l'application | Moins de 1 % des sessions |
| Coût de la vidéo par spectateur et par bataille | Mesuré dès le sprint 1, suivi chaque semaine |

## 8. Ce qu'il faut payer

| Poste | Quand | Montant |
|---|---|---|
| Compte développeur Google Play | Dès que la société existe | 25 $, une seule fois |
| Téléphone de référence 3 Go | Novembre | Un modèle d'entrée de gamme |
| Vidéo en direct (Agora ou LiveKit) | Test au sprint 1, puis chaque bataille | Mesuré au sprint 1 (coût par minute et par spectateur) |
| SMS de connexion | À partir du sprint 2 | Prix par SMS à obtenir |
| Serveur et base de production, sauvegardes | À partir de février | Petit serveur virtuel, à chiffrer au sprint 7 |
| Commissions de paiement | Sprint 6 | Google Play : 15 % (palier des petits développeurs, à demander) ; FedaPay ou KkiaPay : selon leurs grilles |
| Modèle 3D du lion, banque de sons | Décembre | Achats ponctuels (D-002) |
| Juriste | Janvier | Une consultation |
| Cachets des créateurs, prix de la saison | Saison 1 | Payés grâce au sponsor (D-014) |

## 9. Risques et plans B

| Risque | On le sait | Plan B |
|---|---|---|
| L'arène Unity intégrée à Flutter ne tient pas sur 3 Go | 11 nov | Unity en écran séparé lancé par l'application ; arène allégée pour les petits téléphones (D-003) |
| `flutter_embed_unity` refuse Unity 6.6 | 11 nov | Passer l'arène en Unity 6.3 LTS, déjà installée (D-018) |
| Vidéo trop chère ou trop lente au Bénin | 11 nov | 360p adaptative, l'autre fournisseur, plafond de spectateurs vidéo par bataille |
| Google Play refuse la MoMo Card | 25 nov | Lancer avec les cadeaux gratuits et la recharge Mobile Money seulement |
| Compte Google Play « organisation » en retard | Janvier | Compte personnel, avec le test fermé de 14 jours déjà prévu |
| Panne du serveur pendant un direct | Sprints 2 et 7 | Reprise à partir du journal en base, pause de la régie, test de charge |
| Pas de sponsor | 31 jan | Saison 1 réduite à 4 créateurs, cachets plus bas |
| Le public ne revient pas | Saison 0, puis chaque semaine | Changer le format (horaire, durée, créateurs) avant d'investir dans le décor |

## 10. Décisions à prendre

| Décision | Quand |
|---|---|
| D-020 (serveur temps réel) et D-021 (ce plan) | Maintenant |
| D-003 Unity dans Flutter, D-004 Agora ou LiveKit, D-018 Unity 6.6 ou 6.3 LTS | 11 nov, après les mesures |
| Fournisseur de SMS | 18 nov |
| Défis choisis par le public : dans le MVP ou plus tard ; nombre d'options | Début du sprint 3 |
| Valeurs de l'énergie (chaque cadeau, seuil du palier 100 %) | Début du sprint 5 |
| Prix des cadeaux en FCFA, plafond de dépense par jour | Début du sprint 6 |
| FedaPay ou KkiaPay | Début du sprint 6 |
| Nom définitif | 15 jan |
