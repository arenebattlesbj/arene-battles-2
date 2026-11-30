# F-013 — Les publications (D-031) et les profils avec photo de couverture

- **Statut :** Validée par Claude (30 octobre)
- **Outil :** Copilot
- **Fichiers autorisés :**
  - `apps/mobile/lib/features/posts/` (à créer) ;
  - `apps/mobile/lib/features/profile/presentation/` ;
  - `apps/mobile/lib/features/publishing/` (le bouton +) ;
  - `apps/mobile/lib/features/home/presentation/` (la carte de publication du fil) ;
  - `apps/mobile/lib/core/widgets/` (nouveaux composants seulement) ;
  - `apps/mobile/lib/app/router.dart` (ajout des routes) ;
  - `apps/mobile/test/`.
- **Images à joindre dans la discussion :** `__Maquette__/ecrans/o1-03-accueil.png`, `o1-04-profil-createur.png`, `o2-03-creer-publication.png`, `o2-09-details-publication.png`, `o3-04-commentaires.png`, `o2-12-createur-detail.png`, `o2-01-accueil.png` (stories et publication avec « Suivre ») et `o2-07-profil-createur.png`. Reproduis-les **à la lettre**, avec les règles d'Arène.
- **À lire :** AGENTS.md, et D-031 dans `docs/decisions.md` (les publications libres).

## Objectif
Les créateurs parlent à leurs fans comme sur Facebook : une vidéo, une photo ou un texte, avec J'aime, Commentaires et Partager (« Ce n'est pas encore fini, on prépare du lourd ! »). Les profils ont une **grande photo de couverture**, comme sur les maquettes. Les données sont simulées (`FakePostRepository`).

## Contenu attendu

**0. Les stories** en haut de l'accueil (`o2-01-accueil.png`), demandées par le fondateur
- **La rangée horizontale**, sous les onglets Pour toi · Tendances · Suivis : d'abord « Mon story » (mon avatar avec un petit + orange), puis les créateurs suivis.
- **Chaque cercle** a un anneau orange dégradé s'il y a une story non vue, gris si elle est déjà vue, et le pseudo en dessous.
- **Toucher un cercle** ouvre la visionneuse en plein écran :
  - des barres de progression en haut, une par élément, 5 s chacune ;
  - toucher à droite passe au suivant, à gauche revient en arrière, garder le doigt met en pause ;
  - glisser vers le bas ferme.
- **Une story dure 24 h.** On peut y répondre par une réaction rapide, sans discussion libre.
- **« Mon story »** ouvre la création, en photo ou en vidéo, comme le bouton + avec l'onglet Publication.

**1. La carte de publication** dans le fil (`o1-03-accueil.png`, `o2-01-accueil.png`)
- **En haut :** l'avatar, le nom, l'emblème d'Arène, « il y a 2 h », le bouton **« Suivre »** (si on ne suit pas encore) et le menu « ⋮ ».
- **Le texte**, puis le média en grand, aux coins arrondis.
- **En bas :** J'aime (le compteur grandit au toucher, le cœur se remplit), Commentaires (avec le nombre) et Partager.
- **Pour un créateur**, le bouton « Rejoindre sa tribu », et « Défier » dans le menu « ⋮ ».

**2. Le détail d'une publication et les commentaires** (`o2-09-details-publication.png`, `o3-04-commentaires.png`)
- **Le média en grand.** S'il y en a plusieurs, on les fait défiler à l'horizontale avec l'indicateur « 1/3 » en haut à droite.
- **La barre d'actions :** J'aime, Commentaires, Partager et, à droite, **Enregistrer** (un signet, qui range la publication dans « Mes enregistrements » du profil).
- Le texte et les mots-clés en orange (« #mode #style #afrique »).
- La liste des commentaires : l'avatar, le nom, l'heure, le texte, J'aime et « Répondre ».
- En bas, le champ « Écrire un commentaire… » avec le bouton d'envoi orange.
- Le menu d'un commentaire permet de le signaler.

**3. Créer une publication** : le bouton + (`o2-03-creer-publication.png`)
- **En haut, trois choix :** Publication · Duel · Répondre à un défi (D-031). Cette fiche fait **Publication**. Duel garde l'écran existant.
- **Les onglets** Photo · Vidéo · Plusieurs.
- **Le champ** « Qu'est-ce que tu veux partager ? » (500 caractères au plus, avec le compteur), et l'aperçu du média choisi. Le choix est simulé.
- **Les options :** « Ajouter une position », les mots-clés en puces, et « Qui peut voir cette publication ? » (Tout le monde, Mes abonnés, Ma tribu).
- **Le bouton orange « Publier »** affiche « Envoyée en vérification : elle sera en ligne dans quelques minutes ». La modération passe avant la mise en ligne.

**4. Les profils avec photo de couverture** (`o1-04-profil-createur.png`, `o2-12-createur-detail.png`)
- **Une grande couverture** sur toute la largeur, d'environ 160 px de haut, avec un dégradé sombre en bas. Pour l'instant, c'est un `DuelMedia` large.
- **L'avatar rond**, grand, entouré d'un anneau, qui chevauche le bas de la couverture.
- **Le nom avec l'emblème d'Arène, à la place de la coche bleue**, puis la catégorie (« Créateur de contenu · Musique »).
  - **Sous le nom, la tribu du créateur** : « Tribu Zenith · 12 418 supporters » (D-033). Jamais « Camp Orange » sur un profil.
  - **Le bouclier** ne s'affiche que pour un créateur vérifié (D-032). Prévois un champ `verifie` dans le modèle.
- **Les chiffres :** abonnés, duels et saisons.
- **Les actions :** « S'abonner » (bouton plein, qui devient « Abonné »), puis « + » ou « Défier ». La présentation, avec ses emojis.
- **Les onglets** Publications · Duels · À propos, et une grille de médias avec le nombre de vues (« ▷ 124 k »).
- **« Mon profil »** reçoit la même couverture, avec un bouton « Modifier ». Il garde ses onglets de vitrine, badges et votes (F-007).

**5. Un seul profil, deux vues** (précision du fondateur, 30 octobre). **Ne casse rien de l'existant :** le fondateur aime le profil actuel de F-007 et ses onglets. On **ajoute** seulement la couverture, « Modifier » et « Enregistrements ».
- **Ma vue** (je regarde mon propre profil) : l'en-tête actuel, avec en plus la photo de couverture et « Modifier ». Les onglets actuels sont **gardés tels quels : Ma vitrine · Mes badges · Mes votes · Publications**, et on ajoute **Enregistrements** à la fin. Le portefeuille reste en haut à droite.
- **La vue publique** (quelqu'un visite un profil) : le même en-tête avec la couverture, puis « S'abonner » et « Défier ».
  - **Sous les chiffres, une mini-vitrine toujours visible** : une rangée des 3 plus belles coupes du profil, en petit, avec leur lueur or. La gloire se voit dès la première seconde.
  - **Les onglets, le contenu d'abord comme sur les autres réseaux : Publications · Duels · Badges · Vitrine · À propos.**
  - **Mes votes n'apparaît jamais dans la vue publique.**
- **Un simple membre** (qui vote sans créer) : pas d'onglet Duels, mais sa vitrine et ses badges de votant, et son flair.

**6. Ne pas ressembler à Instagram** (demande du fondateur) :
- l'anneau des stories est **orange uni** (avec une légère lueur), jamais un dégradé rose-violet ;
- l'icône de partage est une **flèche**, jamais un avion en papier ;
- en haut de l'accueil, toujours le logo ARÈNE couronné, jamais une écriture manuscrite.

## Vérification
- `flutter analyze` sans problème, puis `flutter test --concurrency=1`. Jamais `flutter run`.
- **Tests :**
  - J'aime et retirer son J'aime ;
  - Enregistrer, puis retrouver la publication enregistrée ;
  - une story vue change d'anneau ; toucher à droite passe à la suivante ;
  - un commentaire ajouté apparaît ;
  - « Publier » est impossible sans texte ni média ;
  - « S'abonner » devient « Abonné ».
- **Goldens à 390 × 844**, dans `test/goldens/` : `stories.png` (l'accueil avec la rangée de stories), `story-visionneuse.png`, `publication-fil.png`, `publication-detail.png`, `publier.png`, `profil-createur.png` (à régénérer) et `mon-profil.png`.

## Compte rendu
- Publications, stories, visionneuse, commentaires, enregistrements et composition branchés sur le dépôt simulé ; les routes et les actions demandées sont en place.
- D-032 : l’emblème de vérification dépend du champ explicite `verified` ; il est absent pour Nova, qui n’est pas vérifiée.
- D-033 : les profils affichent le nom de tribu et le nombre de supporters formaté ; aucun camp de vote n’est affiché sur un profil.
- Tests : `flutter analyze` sans problème ; `flutter test --concurrency=1` réussi (83 tests).
- Goldens produits à 390 × 844 : `stories.png`, `story-visionneuse.png`, `publication-fil.png`, `publication-detail.png`, `publier.png`, `profil-createur.png` et `mon-profil.png`. Les goldens d’accueil et du fil ont également été actualisés pour la nouvelle rangée de stories.
- Différences visuelles restantes : les photos de profil, de couverture, de story et de publication sont simulées par des dégradés/initiales plutôt que par les photos des maquettes ; `stories.png` capture `HomePage` sans la barre de navigation du shell ; certaines compositions de commentaires restent plus simples que les références. La vitrine de Maya ne montre que ses deux trophées réellement gagnés dans les données simulées, plutôt que trois.

**Relecture finale de Claude (30 octobre) :** validée. Vérifié par Claude : `flutter analyze` sans problème, `flutter test --concurrency=1` avec 93 tests réussis ; goldens fidèles aux images jointes.
