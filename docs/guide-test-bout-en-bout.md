# Guide pas à pas — Tester Arène de bout en bout avec un vrai tournoi

Ce guide te montre **exactement dans quel ordre** créer un tournoi réel, inscrire 8 candidats, tester Mobile Money, voter depuis l’application Flutter, arbitrer la finale dans la Régie Web et vérifier chaque franc FCFA.

---

## Avant de commencer : démarrer la base, l’API, la Régie et Flutter

### 1. Préparer `.env` (une seule fois)
Copie `.env.example` vers `.env` à la racine et mets ces valeurs locales de test :

```env
NODE_ENV=development
API_PORT=3001
DATABASE_URL=postgres://arene:arene@localhost:5435/arene
REGIE_TOKEN=mon-token-regie-local-123
JWT_SECRET=secret-de-test-local-au-moins-32-caracteres-long
PAYMENT_MODE=sandbox
```

*(Note : on met `API_PORT=3001` pour que l’API ne gêne pas la Régie Web qui tourne sur le port `3000`.)*

### 2. Lancer les 3 services (3 terminaux)

- **Terminal 1 — Base PostgreSQL + Migrations + Serveur API :**
```bash
docker compose up -d db
npm run build --workspace=apps/api
npm run migrate --workspace=apps/api
npm run start --workspace=apps/api
```
*(L’API répond sur `http://localhost:3001`.)*

- **Terminal 2 — Régie Web :**
```bash
npm run dev
```
*(Ouvre `http://localhost:3000` dans ton navigateur.)*

- **Terminal 3 — Application mobile Flutter :**
```bash
cd apps/mobile
flutter run --dart-define=ARENE_API_URL=http://10.0.2.2:3001
```
*(Sur un téléphone Android réel branché en USB sur le même Wi-Fi, remplace `10.0.2.2` par l’IP locale de ton PC, par exemple `http://192.168.1.25:3001`.)*

---

## Étape 1 — Connecter la Régie Web et créer un vrai tournoi

1. Ouvre **http://localhost:3000** (la Régie Web).
2. En haut à droite, clique sur le bouton de connexion API (**Mode Démo** → **Connecter l’API**) :
   - **URL API** : `http://localhost:3001`
   - **Jeton Régie** : `mon-token-regie-local-123` (celui de ton `.env`)
   - Clique sur **Connecter** → le badge passe en **API connectée**.
3. Dans l’onglet **Tournois & Tableau**, clique sur **+ Nouveau tournoi** et remplis :
   - **Titre** : `Cotonou Street Cup — Test 1`
   - **Catégorie** : `Danse`
   - **Organisateur** : `Partenaire B2B` · Nom : `Cotonou Live`
   - **Places** : `8`
   - **Frais d’inscription** : `5000` (FCFA)
   - **Dotation garantie** : `100000` (FCFA)
   - **Forfait B2B** : `200000` (FCFA)
4. Valide. Copie l’identifiant du tournoi affiché (notons-le `<TOURNOI_ID>`).

---

## Étape 2 — Créer les comptes et inscrire 8 candidats réels

Pour un vrai test, on inscrit **8 candidats** (`Zenith`, `Nova`, `Afi`, `Kenza`, `DakoStyle`, `Lina`, `Sena`, `Koffi`) + **2 spectateurs/votants** (`Votant1`, `Votant2`).

### Option rapide (via un script ou terminal) pour inscrire 1 candidat à la fois
1. **Inscrire un compte utilisateur** sur le serveur :
```bash
curl -X POST http://localhost:3001/auth/inscription \
  -H "Content-Type: application/json" \
  -d '{
    "email": "zenith@arene.bj",
    "password": "Password123!",
    "pseudo": "Zenith",
    "phone": "+2290197000001",
    "deviceKey": "device-zenith-001"
  }'
```
*(En mode développement local, regarde la console du Terminal 1 pour lire le code à 6 chiffres envoyé par le mailer local.)*

2. **Vérifier l’e-mail et récupérer son jeton (`TOKEN_ZENITH`)** :
```bash
curl -X POST http://localhost:3001/auth/verification \
  -H "Content-Type: application/json" \
  -d '{"email": "zenith@arene.bj", "code": "CODE_6_CHIFFRES"}'
```
*(Copie le champ `"accessToken"` retourné.)*

3. **Inscrire Zenith au tournoi** :
```bash
curl -X POST http://localhost:3001/tournaments/<TOURNOI_ID>/entries \
  -H "Authorization: Bearer <TOKEN_ZENITH>" \
  -H "Content-Type: application/json" \
  -d '{
    "displayName": "Zenith",
    "videoUrl": "https://media.arene.bj/zenith.mp4"
  }'
```
→ Résultat attendu : `"entryStatus": "PENDING"` (en attente du paiement de `5 000 FCFA`).

---

## Étape 3 — Payer l’inscription par Mobile Money (Sandbox)

1. Le candidat lance son paiement Mobile Money (`01 97 ...`) :
```bash
curl -X POST http://localhost:3001/payments/checkout \
  -H "Authorization: Bearer <TOKEN_ZENITH>" \
  -H "Content-Type: application/json" \
  -d '{
    "idempotencyKey": "inscription-zenith-01",
    "provider": "FEDAPAY",
    "purpose": "TOURNAMENT_ENTRY",
    "phoneNumber": "01 97 00 00 01",
    "tournamentId": "<TOURNOI_ID>"
  }'
```
→ Copie l’`"id"` du paiement (`<PAYMENT_ID>`).

2. **Confirmer le paiement depuis la Régie Web** :
   - Va dans l’onglet **Mobile Money & Revenus** de `http://localhost:3000`.
   - Tu vois le paiement de `5 000 FCFA` en statut `PENDING`.
   - Clique sur **Confirmer (Sandbox)** *(ou appelle `POST /payments/sandbox/<PAYMENT_ID>/confirm` avec ton jeton régie)*.
   - Résultat : le paiement passe à **SUCCEEDED**, la commission Arène (`1 250 FCFA`) et la part cagnotte (`3 750 FCFA`) s’additionnent automatiquement, et la candidature de Zenith passe à **`PAID`**.

*(Répète les étapes 2 et 3 pour les 7 autres candidats, ou crée un tournoi gratuit `entryFeeFcfa: 0` pour aller encore plus vite.)*

---

## Étape 4 — Valider les 8 candidats et lancer le tableau

1. Dans la Régie Web (`http://localhost:3000`), onglet **Tournois & Tableau**, sélectionne `Cotonou Street Cup — Test 1`.
2. Clique sur **Valider** sur chacun des 8 candidats (`PAID` → `VALIDATED`).
3. Vérifie le récapitulatif financier affiché :
   - `8` inscrits × `5 000 FCFA` = `40 000 FCFA`
   - Commission Arène (25 %) = `10 000 FCFA` (+ Forfait B2B `200 000 FCFA` = **`210 000 FCFA`**)
   - Cagnotte totale en jeu = **`130 000 FCFA`** (`100 000` garantis + `30 000` des inscriptions)
4. Clique sur **Lancer le tableau (8 candidats)** :
   - **4 Quarts de finale** passent immédiatement en **`OPEN`** (mode vidéo enregistrée).
   - **2 Demi-finales** et **1 Finale (LIVE)** sont créées en attente (`PENDING`).

---

## Étape 5 — Tester sur l’application Flutter (Connexion + Tournoi + Vote gratuit)

1. Ouvre l’application Flutter lancée sur ton émulateur ou téléphone.
2. Sur l’écran **Se connecter**, connecte-toi avec un compte spectateur créé (`votant1@arene.bj` + son mot de passe).
3. Ouvre l’onglet **Tournois** :
   - Tu vois le titre **`Cotonou Street Cup — Test 1`** et la cagnotte **`130 000 FCFA · Vote gratuit`**.
4. Ouvre l’onglet **Duels** :
   - Choisis le premier quart de finale (`Zenith` contre `Koffi`).
   - Vérifie qu’**aucun pourcentage n’est affiché** avant de voter.
   - Touche **`Zenith`**, puis clique sur **`Voter pour Zenith`**.
   - Résultat attendu : la preuve **Voix enregistrée** s’affiche avec les pourcentages déverrouillés.
5. **Vérifier l’anti-triche** :
   - Essaie de revoter une 2e fois sur le même duel → refusé (`Tu as déjà voté pour ce duel`).
   - Connecte un 2e compte depuis **le même téléphone** → refusé (`Un vote a déjà été enregistré depuis ce téléphone`).
   - Connecte-toi avec le compte de `Zenith` et essaie de voter dans son propre match → refusé (`Les candidats ne peuvent pas voter pour leur duel`).

---

## Étape 6 — Révéler les Quarts et les Demi-finales dans la Régie

1. Retourne dans la Régie Web (**Tournois & Tableau**).
2. Sur chacun des **4 Quarts de finale**, clique sur **Révéler le verdict**.
3. Dès que deux quarts voisins sont révélés, **la Demi-finale correspondante passe automatiquement à `OPEN`** avec les deux vainqueurs !
4. Vote sur les 2 Demi-finales depuis l’app Flutter (ou en `curl`), puis révèle les 2 Demi-finales dans la Régie → **la Grande Finale passe automatiquement à `OPEN`** avec les deux finalistes.

---

## Étape 7 — Tester la Grande Finale en direct + Cadeau Mobile Money

1. Dans l’onglet **Direct & Arbitrage** de la Régie Web :
   - Crée/démarre le direct entre les deux finalistes (`Préparation` → `Démarrer le direct` → `Manche 1`).
2. Sur l’application Flutter :
   - Ouvre **Portefeuille** (`/portefeuille` depuis le Profil) → clique sur **Recharger** (`1 000 crédits · 1 000 FCFA` via Mobile Money FedaPay / KkiaPay).
   - Confirme la recharge en Sandbox dans l’onglet **Mobile Money & Revenus** de la Régie Web.
   - Reviens dans le Portefeuille : ton solde affiche **`1 000 crédits`**.
3. Ouvre le **Direct** de la finale sur Flutter :
   - Envoie un cadeau (ex. **`Tambour`**) vers le camp A → l’animation 3D et le nom s’affichent en temps réel, la barre d’énergie monte, **sans changer les votes du duel**.
   - Vérifie que ton Portefeuille affiche le débit exact et le reçu horodaté.
4. Dans la Régie Web, clique sur **Ouvrir le vote (60 s)** → vote depuis Flutter → clique sur **Révéler la manche / la Finale**.

---

## Étape 8 — Verdict final, Champion et vérification comptable

1. Dans la Régie Web (**Tournois & Tableau**), révèle la Finale pour clôturer le tournoi :
   - Le statut du tournoi passe à **`ENDED`**.
   - Le gagnant reçoit le statut **`CHAMPION`**.
2. Sur Flutter, ouvre l’écran **Cérémonie du Verdict** pour voir l’animation finale (confettis, trophée 3D, bouton **Partager le verdict**).
3. Dans la Régie Web (**Mobile Money & Revenus**), vérifie que le total confirmé et la part Arène correspondent au franc FCFA près (aucun nombre décimal).

---

## Bonus — Lancer le scénario complet en 1 commande automatique

Si tu veux tout vérifier automatiquement sans cliquer partout à la main :

```bash
# Test serveur complet (8 candidats + 16 candidats + Mobile Money HMAC + Socket.IO + PostgreSQL)
DATABASE_URL_TEST=postgres://arene:arene@localhost:5435/arene npm run test --workspace=apps/api

# Test parcours complet sur l'application Flutter
cd apps/mobile && flutter test --concurrency=1 test/tournaments_e2e_flow_test.dart
```
