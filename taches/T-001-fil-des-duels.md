# T-001 — Fil des duels (accueil)

- **Statut :** Validée par Claude (29 octobre) ; à voir par le fondateur
- **Outil :** Copilot
- **Fichier autorisé :** `docs/maquette/ecrans/fil-des-duels.html`, à créer depuis `_modele.html`. Onglet actif : `accueil`.
- **À lire :** AGENTS.md, docs/maquette/GUIDE.md, et dans le prototype `docs/prototypes/arene-app.html` la section `s-feed` (vers la ligne 421) et les cartes `data-card` (lignes 927 à 1010).

## Objectif
L'écran qu'on voit en ouvrant Arène : un fil vertical en plein écran où chaque carte finit en vote. On doit sentir tout de suite que **sa voix compte**.

## Contenu attendu
- **En-tête :** « ARÈNE » en `font-titre`, des onglets Suivis / Pour toi / Cotonou, et une cloche qui mène à `notifications.html`.
- **Le fil :** défilement vertical carte par carte (`snap-y`), une carte par hauteur d'écran, avec au moins ces six cartes :
  1. **Duel vidéo :**
     - deux moitiés, `scene-a` à gauche et `scene-b` à droite, chacune avec l'avatar, le nom et l'emblème de son créateur, et la question au-dessus (« Qui fait le meilleur remix de Gbê ? ») ;
     - en bas, le nombre de votants et la consigne « Touche ou glisse vers ton préféré » ;
     - quand on touche une moitié, elle s'illumine. On voit d'abord « Envoi… », puis « Voix enregistrée » avec une icône (`text-succes`), puis la tendance en pour cent et « verdict à 21 h ».
  2. **Duel photo**, sur le même principe (par exemple « Le plus beau coucher de soleil : le lac Nokoué ou Fidjrossè ? »).
  3. **Défi photo à quatre**, en grille de 2 × 2, où l'on choisit sa préférée.
  4. **Grand direct en cours** : pastille « En direct », nombre de spectateurs, les deux créateurs, et un bouton « Entrer » vers `grand-direct.html`.
  5. **Défi flash** avec son vrai délai (« encore 7 min ») et un bouton « Relever le défi » vers `publier.html`.
  6. **Heure du Verdict**, la seule carte en or, qui mène à `ceremonie.html`.
- **Avant son vote, aucun pourcentage.** Les couleurs des camps ne servent qu'aux moitiés des créateurs.

## Vérification
La liste de contrôle du GUIDE, et :
- on peut voter sur chaque duel ;
- la tendance n'apparaît qu'après le vote ;
- les liens mènent aux bons fichiers.

## Compte rendu
Glissement corrigé : vers la droite vote pour le côté droit (B). Les cartes utilisent la hauteur du fil, et la pastille « En direct » reprend le rouge et le point clignotant du prototype.

Vérifications : `python3 docs/maquette/verifier.py docs/maquette/ecrans/fil-des-duels.html` affiche « OK ». Dans le navigateur, le glissement à droite sélectionne B ; à 360 px et dans le cadre téléphone de 390 × 844, chaque carte a la hauteur du fil et aucun débordement horizontal n’apparaît. La console ne signale que l’avertissement attendu du CDN Tailwind. Rien ne manque.

## Relecture de Claude (29 octobre)
Très bon travail : les six cartes, aucune couleur en dur, tendance cachée avant le vote, la seule carte en or est l'Heure du Verdict. Trois corrections :
1. **Le glissement est inversé.** Glisser vers la droite vote aujourd'hui pour Sèna, qui est à gauche. « Glisser vers son préféré » veut dire aller vers son côté : glisser à droite vote pour le côté droit (B), comme dans le prototype. Pour une application de vote, c'est le défaut le plus grave.
2. **La hauteur des cartes** est `100dvh`, c'est-à-dire la hauteur de la fenêtre et non celle du téléphone : sur ordinateur, les cartes dépassent le cadre de 844 px. Utilise la hauteur du fil (`100%`).
3. **« En direct » avec un point vert :** le vert est réservé aux confirmations. Reprends la pastille « En direct » du prototype (`.live-pill`, vers la ligne 76).

Ensuite : lance `python3 docs/maquette/verifier.py docs/maquette/ecrans/fil-des-duels.html`, remplis le compte rendu ci-dessus, puis passe le statut à « À relire ».
