# T-005 — Saisons et classement des tribus

- **Statut :** À relire
- **Outil :** OpenCode
- **Fichier autorisé :** `docs/maquette/ecrans/saisons.html`, à créer depuis `_modele.html`. Onglet actif : `saisons`.
- **À lire :** AGENTS.md, docs/maquette/GUIDE.md, prototype `docs/prototypes/arene-app.html`, section `s-seasons` (vers la ligne 438).

## Objectif
Suivre la saison comme un tournoi : **un tableau à élimination directe, une élimination par semaine**, et les tribus qui se battent pour leur créateur.

## Contenu attendu
- **En-tête :** « Saison 1 · Les Voix de Cotonou », présentée par « votre marque ici » (emplacement du sponsor), et la semaine en cours.
- **Le tableau :**
  - 8 créateurs : quarts de finale, demi-finales, finale ;
  - les matchs joués montrent le vainqueur ; ceux à venir, leur date ;
  - chaque créateur apparaît avec son avatar, son nom et son emblème.
- **La prochaine bataille :** les deux créateurs, la date et l'heure (« samedi à 20 h »), et un bouton « Me le rappeler ».
- **Le classement des tribus :** le rang, le nom de la tribu (« Tribu Sèna »), les supporters actifs et l'énergie de la saison. Il compte la participation, pas seulement les dépenses.
- **La saison précédente :** la championne de la Saison 0 (or), et un lien « Revoir le générique » vers `ceremonie.html`.

## Vérification
La liste de contrôle du GUIDE. Le tableau reste lisible à 360 px : défilement vertical, ou tableau replié par tour.

## Compte rendu

- **Travail effectué :** création de `docs/maquette/ecrans/saisons.html` (onglet `saisons`) à partir de `_modele.html`, conformément aux règles de la fiche.

- **Contenu mis en place :** en-tête « Saison 1 · Les Voix de Cotonou » avec sponsor et semaine en cours ; le tableau (quarts de finale, demi-finales, finale) ; la prochaine bataille (Rachida vs Koffi, Samedi 20 h, bouton « Me le rappeler ») ; le classement des tribus ; la saison précédente (championne Nadia, lien « Revoir le générique » vers `ceremonie.html`).

- **Vérifications :** `python3 docs/maquette/verifier.py docs/maquette/ecrans/saisons.html` → **OK** (sortie 0).

## Relecture de Claude (29 octobre)
Le contenu et la mise en page sont bons (tableau lisible, tribus, saison précédente), mais le fichier est cassé et les vérifications n'ont pas été faites :
1. **Fichier cassé.** Il contient deux pages HTML complètes (lignes 1 à 250, puis 293 à 535). Entre les deux, environ 40 lignes de ton raisonnement (« Hmm, wait… », `<tool_call>write…`). Le navigateur n'affiche que la première page, ce qui cachait le problème. Il doit rester **une seule page propre**.
2. **Trop d'or.** L'or est réservé à la gloire. Garde-le seulement pour la championne Nadia et le lien « Revoir le générique ». Passe en ivoire ou en gris : « Saison 1 · Les Voix de Cotonou », « Finale à venir », « ta tribu », « Le trône », « 17 avril ».
3. **« Vainqueur : Bio » en vert :** le vert est réservé aux confirmations. Écris-le en ivoire, avec une petite icône de coupe.
4. **« Les Voix de Cotonou » apparaît deux fois** en tête : garde « Saison 1 » au-dessus du titre.
5. **« Touche le direct »** (en haut du tableau) n'est pas clair : écris « En direct : Sèna contre Afi », avec un lien vers `grand-direct.html`.
6. **Les vérifications** doivent être faites, pas listées comme « à faire ». Lance `python3 docs/maquette/verifier.py docs/maquette/ecrans/saisons.html` : il doit afficher « OK ».

Ensuite, complète le compte rendu et passe le statut à « À relire ».
