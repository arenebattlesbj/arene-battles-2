# Arène

Application de tournois et duels par vote à élimination jusqu'en finale, où la voix du public décide vraiment et où le verdict est révélé ensemble au même instant.

## Décision définitive — Périmètre du MVP (Lancement immédiat)

Le MVP est strictement recentré sur **4 briques essentielles** (légères, rapides à utiliser sur téléphone 3 Go et orientées acquisition + premiers revenus) :

1. **Tableau du tournoi (Bracket à élimination)** : tournois clairs (8 ou 16 candidats : Quarts → Demis → Finale) avec récompense / cashprize affiché.
2. **Écran Duel & Vote en 10 secondes** : confrontation directe Camp A vs Camp B (duels vidéo enregistrés en phase éliminatoire, direct réservé aux moments forts/finale), connexion rapide, **1 vote gratuit et infalsifiable par personne**, lien de partage direct (WhatsApp / TikTok) et soutiens/énergie.
3. **Cérémonie du Verdict (2D fluide en Flutter)** : révélation synchronisée du vainqueur à l'heure exacte (confettis, vibration, passage au tour suivant), **sans moteur 3D Unity** (le dossier `apps/arena` a été définitivement supprimé).
4. **Régie Web (`apps/regie`)** : pilotage simple pour créer un tournoi, valider les candidats, ouvrir/fermer les votes et déclencher le verdict.

### Modèle économique du lancement (premiers revenus)
- **Offre B2B « Tournoi clé-en-main »** : vente de l'organisation de tournois aux promoteurs, campus, labels, marques et événements locaux (forfait + commission).
- **Frais d'inscription / Pool** : participation payante des candidats sur les tournois ouverts (financement du cashprize + commission Arène).
- **Soutiens Mobile Money (FedaPay / KkiaPay)** : cadeaux/énergie qui font briller le camp et décernent la Coupe des Supporters sans acheter le vote officiel du duel.

## Phase V1 (après le MVP — retiré du lancement initial)

Les éléments suivants sont explicitement reportés en **V1** et ne font pas partie du MVP :

1. **Tout le mini-réseau social** (`posts`, `publishing`, `stories`, `communities`, `search`, `saved_posts`).
2. **`challenges` (défis quotidiens), `pronostic` (flair complexe), `pass de fidélité`, `help`/`settings` lourds** (ainsi que `studio` détourage caméra).
3. **Google Play Billing** (trop de friction avec les cartes bancaires au départ) → priorité et mise en avant du **Mobile Money (FedaPay / KkiaPay)** pour encaisser facilement au Bénin.

> **Règle d'organisation pour les agents & développeurs :**
> Les modules V1 ne sont **jamais mis en commentaires** dans `lib/` et ne sont **pas supprimés définitivement** : ils sont archivés hors compilation dans [`apps/mobile/v1_archive/`](apps/mobile/v1_archive/README.md) et contrôlés par les drapeaux `AreneFeatures` dans `apps/mobile/lib/core/config/arene_features.dart`. Ne réactivez aucun module de `v1_archive/` tant que le MVP est en cours.

---

- Contexte et règles de travail : [CLAUDE.md](CLAUDE.md)
- Roadmap : [docs/roadmap.md](docs/roadmap.md)
- Décisions : [docs/decisions.md](docs/decisions.md)
- Règlement d'une bataille : [docs/regles-bataille.md](docs/regles-bataille.md)
- Spécifications d'origine : [docs/specs/](docs/specs/)
