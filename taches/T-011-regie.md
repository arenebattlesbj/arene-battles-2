# T-011 — Régie (sur ordinateur)

- **Statut :** À faire
- **Outil :** OpenCode
- **Fichier autorisé :** `docs/maquette/ecrans/regie.html`, à créer depuis `_modele.html`. C'est un écran d'**ordinateur** : n'utilise pas la classe `telephone` ni `<arene-nav>`. Mets la page en pleine largeur, en deux ou trois colonnes.
- **À lire :** AGENTS.md, docs/maquette/GUIDE.md, et les sections 2 et 3 de `docs/ce-qui-est-decide.md` (D-010, D-012, D-013, D-025).

## Objectif
L'équipe pilote un grand direct **sans jamais toucher au résultat** : le serveur compte les voix, la régie déclenche les étapes.

## Contenu attendu
- **La bataille :** Sèna (camp A, orange) contre Bio (camp B, bleu), la manche en cours et son étape (passage de A, passage de B, vote, moment de vérité).
- **Les commandes,** dans l'ordre et une seule à la fois, chacune avec une confirmation :
  - Lancer la manche, Passage de Sèna, Passage de Bio, Ouvrir le vote (60 s), Moment de vérité ;
  - en cas d'incident : Pause, Reprendre, Rejouer la manche, Couper le direct (en `text-erreur`, avec une confirmation).
- **L'état en direct :** le nombre de spectateurs, le nombre de votants (**jamais qui mène**, même pour la régie) et l'énergie des deux camps.
- **Le jury, seulement pour un événement spécial :**
  - une case « Événement spécial avec jury » ;
  - quand elle est cochée, la liste des jurés invités et leur état (invité, accepté, a noté) ;
  - jamais leurs notes avant la cérémonie.
- **La modération :** une file de signalements (motif, auteur, contenu), avec Masquer, Avertir et Bloquer.
- **Le journal :** chaque commande avec l'heure et la personne qui l'a passée.

## Vérification
La liste de contrôle du GUIDE, adaptée à un écran d'ordinateur (lisible dès 1280 px de large). Aucune donnée ne révèle le résultat avant le moment de vérité.

## Compte rendu
_(À remplir par l'outil.)_
