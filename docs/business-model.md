# Arène — Stratégie & Modèle Économique (Business Model)

> Document stratégique aligné sur le périmètre MVP et les décisions produit ([README.md](../README.md), [docs/ce-qui-est-decide.md](ce-qui-est-decide.md)).  
> Devise de référence : **FCFA** (`1 crédit = 1 FCFA`, entiers uniquement).

---

## 1. Positionnement et proposition de valeur

**Arène** est la plateforme de tournois et de duels par vote à élimination où **chaque voix du public décide réellement** du vainqueur, avec un verdict synchronisé vécu ensemble à la même seconde.

### Pourquoi les utilisateurs et les marques choisissent Arène
- **Contrairement aux réseaux classiques** (TikTok, Instagram, Facebook), un « j'aime » ne sert pas à flatter un algorithme : **1 personne vérifiée = 1 voix** jusqu'en finale.
- **Contrairement aux concours par SMS ou aux plateformes purement payantes**, le vote officiel reste **100 % gratuit (`D-007`)** et les cadeaux/soutiens ne peuvent **jamais** acheter le résultat (`D-012`). Cela crée une confiance forte du public et une vraie fierté pour les créateurs.
- **Conçu pour le marché béninois et africain francophone** : application légère (< 40 Mo, fluide sur Android 3 Go), partage instantané sur WhatsApp/TikTok et encaissement natif par **Mobile Money (MTN MoMo, Moov Money, Celtiis via FedaPay / KkiaPay)** au lieu d'exiger une carte bancaire.

---

## 2. Principes éthiques et économiques non négociables

1. **Séparation stricte entre Argent et Victoire (`D-007`, `D-012`)** :
   - L'argent finance l'ambiance (énergie de l'arène, cadeaux spectaculaires, Coupe des Supporters) et les cagnottes, **jamais** les points du duel officiel.
2. **Transparence totale en FCFA (`D-013`, `D-030`)** :
   - `1 crédit = 1 FCFA`, prix tout compris, zéro fausse urgence, zéro pop-up agressif.
   - Plafond journalier de protection contre les dépenses impulsives (`50 000 FCFA / jour` côté cadeaux serveur, `5 000 FCFA / jour` configurable sur les recharges).
3. **La gloire ne s'achète pas (`D-026`)** :
   - Les coupes, emblèmes, badges et titres se gagnent dans l'arène. La boutique vend uniquement du soutien et du style.

---

## 3. Les 3 moteurs de revenus du MVP (Lancement immédiat)

Dès la phase MVP, le chiffre d'affaires repose sur **trois sources complémentaires déjà implémentées** dans `apps/api` et `apps/regie` :

### Moteur A — Offre B2B « Tournoi clé-en-main » & Sponsoring (`D-015`)
**Cible :** marques grand public (télécoms, boissons, mode, fintech), campus universitaires, labels musicaux, promoteurs culturels, bars/événements locaux à Cotonou et dans la sous-région.

**Ce que le client B2B achète :**
- Un **tournoi complet (8 ou 16 candidats)** hébergé, arbitré et diffusé avec sa marque mise en avant :
  - **Présentation de la Saison et de la Cérémonie du Verdict** (« Présenté par VOTRE MARQUE »).
  - **Cadeau sponsorisé gratuit** pour les spectateurs (ex. *Applaudissements*, 0 FCFA), qui associe positivement la marque à chaque montée d'énergie sans frustrer les utilisateurs sans solde.
  - **Pilotage clé-en-main** via la Régie Web (`apps/regie`) et garantie anti-triche (1 vote par compte et par appareil).
- **Facturation :** forfait fixe B2B (`b2bPackageFcfa`, ex. **150 000 à 1 000 000 FCFA** selon l'envergure et le cashprize) + option de commission sur inscriptions/soutiens.

### Moteur B — Tournois ouverts à frais d'inscription & Pool (Commission + Cashprize)
**Cible :** tournois communautaires (danse, freestyle, chant, humour, mode, cuisine) où les créateurs paient un ticket d'entrée pour tenter de remporter la cagnotte et la visibilité.

**Mécanique financière codée dans le serveur (`tournament.ts`) :**
- Chaque candidat validé règle ses frais d'inscription en FCFA via Mobile Money (`entryFeeFcfa`).
- Répartition automatique et transparente :
  - **Commission Arène (`areneCommissionBps`)** : par défaut **25 %** (`2 500 bps`, plafonnée à 50 % maximum dans le code).
  - **Contribution à la cagnotte (`cashprize`)** : **75 %** des inscriptions s'ajoutent à l'éventuelle dotation garantie (`guaranteedPrizeFcfa`).

**Exemple concret — Tournoi ouvert à 16 candidats (inscription à 5 000 FCFA) :**
- Total collecté : `16 × 5 000` = **80 000 FCFA**
- Revenu brut Arène (25 %) : **20 000 FCFA**
- Part versée au cashprize (75 %) : **60 000 FCFA** (+ dotation garantie éventuelle)

**Exemple concret — Tournoi B2B 16 candidats (forfait 250 000 FCFA + inscription 10 000 FCFA) :**
- Forfait B2B Arène : **250 000 FCFA**
- Inscriptions (`16 × 10 000 = 160 000 FCFA`) → **40 000 FCFA** commission Arène + **120 000 FCFA** cagnotte
- **Revenu total Arène (hors cadeaux live) : 290 000 FCFA** pour une cagnotte attractive affichée à **120 000 FCFA+**

### Moteur C — Soutiens & Cadeaux Mobile Money (FedaPay / KkiaPay)
**Cible :** supporters des créateurs pendant les duels et surtout lors des **demi-finales / finales en direct** et de la course à la **Coupe des Supporters**.

**Catalogue de lancement (`payments.ts`, `1 crédit = 1 FCFA`) :**

| Cadeau | Prix (FCFA) | Niveau | Énergie | Part créateur (70 %) | Part Arène (30 %) |
|---|---:|---|---:|---:|---:|
| Applaudissements (Sponsor) | 0 | Gratuit | +5 % | — | Financé par le sponsor |
| Étincelle | 100 | Standard | +100 | 70 FCFA | 30 FCFA |
| Tambour de Nuit | 500 | Rare | +600 | 350 FCFA | 150 FCFA |
| Couronne de Flamme | 1 500 | Rare | +1 800 | 1 050 FCFA | 450 FCFA |
| Lion Royal | 3 000 | Légendaire | +4 000 | 2 100 FCFA | 900 FCFA |

*(Note juridique `D-014` : au tout début du lancement, la rémunération des créateurs repose sur un cachet ou un cashprize financé par les sponsors/inscriptions ; le reversement public d'une quote-part des cadeaux à 70 % est activé après validation juridique locale et des conditions d'utilisation.)*

**Packs de recharge Mobile Money (`+229` MTN / Moov / Celtiis) :**
- `500 FCFA` (Soutien Express) · `1 000 FCFA` (Élan Arène) · `2 500 FCFA` (Flamme de Cotonou) · `5 000 FCFA` (Tambour d'Or).
- Paiement web/mobile unifié dans un journal comptable en ajout seul (`wallet_ledger`), avec clé d'idempotence et vérification cryptographique HMAC-SHA256 des webhooks.

---

## 4. Moteur d'acquisition virale à coût zéro (Coût d'acquisition < 100 FCFA)

La rentabilité d'Arène repose sur le fait que **les créateurs amènent eux-mêmes le trafic** sans budget publicitaire massif :

1. **Phase éliminatoire asynchrone (Quarts & Duels vidéo)** :
   - Chaque candidat partage son lien de duel directement sur **WhatsApp (statuts et groupes)** et **TikTok** (« Viens voter pour moi dans Arène, c'est gratuit et ça prend 10 secondes »).
   - Le spectateur clique, regarde les deux passages et vote gratuitement → **acquisition organique ciblée** de sa communauté.
2. **Rendez-vous collectif du Verdict (21 h) & Directs** :
   - Tout le monde se reconnecte à la même heure pour vivre la **Cérémonie du Verdict** (lumière oscillante, vibration, confettis, résultat chiffré déverrouillé à la même seconde).
3. **Preuve sociale & Partage post-verdict** :
   - Bouton **« Partager le verdict »** et **Générique de fin de saison** où le nom de chaque votant apparaît (avec le sien mis en or) pour nourrir la vague suivante.

---

## 5. Structure de coûts maîtrisée dès le MVP

L'abandon du moteur 3D Unity (`apps/arena`) au profit d'animations 2D natives en Flutter réduit drastiquement les coûts et élargit le marché adressable :
- **Zéro coût de licence 3D / équipe graphique lourde** : trophées pré-rendus et animations fluides à 60 i/s dans Flutter.
- **Infrastructure serveur légère et modulaire** : NestJS + PostgreSQL + Socket.IO, avec duels pré-enregistrés en phase éliminatoire (bande passante vidéo faible) et **streaming live réservé aux finales / grands événements**.
- **Frais de passerelle Mobile Money** : frais FedaPay / KkiaPay (généralement ~1,8 % à 3 % selon l'opérateur) intégrés dans la marge Arène sans surprendre l'utilisateur sur les packs affichés.

---

## 6. Feuille de route financière : du MVP à la V1

| Phase | Objectif prioritaire | Sources de revenus activées | Produit associé |
|---|---|---|---|
| **MVP — Lancement (Mois 1 à 3)** | Valider la rétention sur 2 à 4 tournois pilotes à Cotonou | **1.** Forfaits B2B / Sponsors locaux<br>**2.** Frais d'inscription (commission 25 %)<br>**3.** Recharges & cadeaux Mobile Money | Tournois 8/16, Duels & Vote gratuit, Verdict 21 h, Régie Web, FedaPay/KkiaPay |
| **Croissance — V1 (Mois 4 à 9)** | Augmenter la fréquence d'ouverture quotidienne et le panier moyen | **4.** Concours multi-jours (écoles, Miss, maquis) en marque blanche<br>**5.** Boutique cosmétique (cadres de profil, effets d'entrée)<br>**6.** Abonnement Supporter mensuel | Réactivation progressive de `v1_archive/` (`posts`, `communities`, `challenges`, `pronostic`/flair, `studio`), Google Play Billing en complément |
| **Expansion (Mois 10+)** | Dupliquer le modèle dans la sous-région (UEMOA) | Licences B2B régionales (Côte d'Ivoire, Togo, Sénégal) & grands sponsors nationaux | Tournois inter-villes / inter-pays (catégories artistiques, jamais identitaires `D-013`) |

---

## 7. Indicateurs clés à suivre (KPIs dès le premier tournoi)

- **Acquisition & Viralité** : nombre de nouveaux comptes vérifiés amenés par candidat inscrit (objectif MVP : **≥ 30 votants uniques par candidat**).
- **Équité & Engagement** : taux de votants revenant pour la Cérémonie du Verdict à 21 h et temps moyen avant le premier vote (**objectif : < 15 secondes**).
- **Monétisation** :
  - Revenu B2B signé par mois (objectif lancement : **2 à 4 tournois sponsorisés / mois**).
  - Taux de conversion spectateur → acheteur Mobile Money pendant une finale en direct (**objectif : 2 % à 5 %**).
  - Panier moyen par utilisateur payant (ARPPU visé au démarrage : **1 000 à 2 500 FCFA / mois**).
- **Confiance** : **0 litige de paiement non idempotent** et **100 % des votes anormaux filtrés** avant publication du bilan de bataille.
