# Guide de la maquette Arène

La maquette montre **toute l'application**, cliquable, avant d'écrire le moindre code Flutter. Elle doit donner envie : le fondateur la juge sur son téléphone, à l'émotion. La référence d'ambiance est le prototype [docs/prototypes/arene-app.html](../prototypes/arene-app.html).

## Les fichiers

```
docs/maquette/
  index.html          la page d'accueil de la maquette : la liste de tous les écrans
  GUIDE.md            ce guide
  socle/              commun à tous les écrans, ne se modifie qu'avec Claude
    config.js         couleurs et polices pour Tailwind
    socle.css         cadre de téléphone, matières, scènes, animations
    socle.js          composants : <arene-nav>, <arene-emblem>, <arene-avatar>
  ecrans/
    _modele.html      le modèle à copier pour chaque écran
    <nom>.html        un écran par fichier
```

**Pour créer un écran**, copie `ecrans/_modele.html` sous le nom donné par ta fiche. Change ensuite le `<title>`, le titre `<h1>` et l'onglet actif de `<arene-nav>`. Garde l'en-tête tel quel. Pour ouvrir l'écran, ouvre le fichier dans un navigateur.

## Couleurs et polices

Les classes de couleur (`bg-nuit`, `bg-surface`, `text-ivoire`, `text-gris`, `border-ligne`, `text-camp-a`, `text-or`…) sont listées dans [AGENTS.md](../../AGENTS.md). N'écris jamais un code couleur en dur.

| Police | Classe | Usage |
|---|---|---|
| Barlow Condensed | `font-titre` | Titres, onglets, boutons, gros chiffres. Souvent en majuscules (`uppercase tracking-wide`). |
| Atkinson Hyperlegible | (par défaut) | Tout le texte courant. |
| IBM Plex Mono | `font-chiffre` | Compteurs, chronos, montants. |

## Les composants à réutiliser

| Élément | Comment l'écrire |
|---|---|
| Bouton principal | `neon-action rounded-full py-3 font-titre text-lg font-bold uppercase tracking-wide text-ivoire` (orange d'Arène, texte blanc en gras) |
| Bouton secondaire | `rounded-full border border-ligne py-3 font-titre uppercase tracking-wide text-ivoire` |
| Carte | `rounded-carte border border-ligne bg-surface p-4` |
| Puce à choisir | `rounded-full border border-ligne px-3 py-1 text-sm text-gris` ; choisie : `bg-action text-ivoire` |
| Créateur | `<arene-avatar nom="Sèna" camp="a">`, puis le nom, puis `<arene-emblem rang="createur">` |
| Pastille de camp | `<span class="inline-block h-2 w-2 rounded-full bg-camp-a"></span>`, toujours suivie du nom du créateur |
| Vidéo ou photo | un bloc `scene-a`, `scene-b`, `scene` ou `scene-or`, avec ses proportions (`aspect-[9/16]`, `aspect-square`). Aucune image externe. |
| Texte sur une vidéo | `verre` (verre fumé) ou un dégradé vers le noir |
| Gloire | `text-or`, `texte-or`, `lisere-or`, `shadow-or`, `vitrine` : seulement pour les coupes, les verdicts et les titres de champion |
| Icône | un SVG en ligne, 24 px, trait de 2, `stroke="currentColor"`, comme celles du prototype. Pas d'emoji comme icône. |
| Animation | `apparait` (entrée), `reflet` (lumière qui balaie), `respire` (en attente). 400 ms au plus pour l'interface ; les longues séquences sont réservées aux cérémonies. |

## La référence visuelle : les maquettes de `__Maquette__/`

Les trois images de `__Maquette__/`, choisies par le fondateur, montrent l'ambiance voulue :
- la nuit bleu marine et le néon orange et bleu ;
- des duels coupés en deux lumières, avec le « VS » au centre ;
- le logo couronné, des icônes en 3D, de vraies photos.

Inspire-toi de leur mise en page et de leur éclat. Les photos sont remplacées par les scènes (`scene-a`, `scene-b`…), car la maquette n'utilise aucune image externe.

**Corrige toujours ces points**, qui contredisent les règles d'Arène :

| Dans les maquettes | Dans Arène |
|---|---|
| Pourcentages visibles pendant un duel en cours, « résultat officiel en temps réel » | Le nombre de votants seulement. La tendance s'affiche après son propre vote (duels) ; dans un direct, rien avant le moment de vérité. |
| Bouton « Voter » orange, quel que soit le candidat | Un bouton neutre jusqu'au choix, puis la couleur du camp choisi, avec le nom du créateur |
| Coche bleue « vérifié » à côté des noms | L'emblème d'Arène (`<arene-emblem>`) |
| Cadeaux Rose, Lion, Galaxy | Des cadeaux originaux d'Arène (ces noms viennent d'une autre application) |
| Onglet « Cadeaux » dans la barre du bas | La barre d'Arène : Accueil, Duels, +, Défis, Profil (un onglet Cadeaux pousserait à acheter) |
| Publication « J'aime / Commenter / Partager » | Permise telle quelle (D-031) : une vidéo, une photo ou un texte pour parler à ses fans. Pour un créateur, on ajoute « Rejoindre sa tribu », et « Défier » en action facultative. |
| « Qui mérite la victoire ? » entre deux portraits | On vote pour une performance ou une création (la tenue, la danse, le plat), jamais pour le physique |
| « Mes revenus (créateurs) » | Pas avant l'avis du juriste (D-014) |

## Mettre le vote en avant

Sur chaque écran concerné :
- **Le vote au cœur du fil** : duels, défis et pronostics dominent le mélange. Les publications libres (D-031) y ont leur place, entourées de votes.
- **Toujours visibles :** le nombre de votants, et le vrai temps restant avant le verdict (« verdict à 21 h », « encore 7 min »).
- **Le duel :** le « VS » au centre et les deux candidats de même taille. La règle est rappelée en une ligne : « Gratuit · une voix par personne · le résultat ne s'achète pas ».
- **Après son vote :**
  - « Voix enregistrée », avec l'heure et un reçu ;
  - la carte marquée « Tu as voté » ;
  - la tendance (duels seulement).
- **Avant le verdict :** le pronostic (« Qui va gagner ? »), qui rapporte du flair, jamais d'argent.
- **Après le verdict :** la voix décisive (« Il a manqué 214 voix à Afi : la tienne a tenu »).
- **Dans le profil :** « Mes votes », les voix décisives et la série de jours.

## Les règles de l'écran

- **Mise en page :** une marge de 16 px sur les côtés (`px-4`), lisible dès 360 px de large, sans défilement horizontal. Des cibles tactiles de 44 px au moins et un texte de 13 px au moins.
- **Le néon, avec retenue :** la nuit bleu marine, le blanc, l'orange d'Arène pour les actions, de l'espace et des lignes fines. L'or rare. Pas d'effets partout.
- **Les camps :** camp A en orange, camp B en bleu, toujours avec le nom et la photo du créateur. Les boutons d'action sont orange (la couleur d'Arène).
- **Équité au moment du vote :** sur un écran de vote, les deux candidats ont le même poids visuel ; le bouton reste neutre (« Choisis ton favori ») tant qu'on n'a pas choisi, puis prend la couleur du camp choisi et nomme le créateur (« Voter pour Nova », en bleu).
- **Le vote :**
  - Dans un grand direct, on montre le nombre de votants, jamais qui mène.
  - Dans un duel, la tendance n'apparaît qu'après son propre vote, avec « verdict à 21 h ».
  - Une confirmation (« Voix enregistrée ») a toujours une icône et un texte, en `text-succes`.
- **Les textes :** en français, on tutoie, les phrases sont courtes. Les nombres s'écrivent « 12 418 » et les prix « 1 500 FCFA ».
- **Les données fictives** doivent être plausibles au Bénin :
  - prénoms : Sèna, Bio, Afi, Koffi, Kémi, Nadia, Yao, Afiavi, Fifamè, Rachida ;
  - lieux : Cotonou, Porto-Novo, Abomey-Calavi, le lac Nokoué, Fidjrossè ;
  - thèmes : danse, chant, humour, cuisine, mode, photo.
  - Jamais de politique, de religion, d'ethnie ni de jugement sur le physique.
- **Les liens :** les écrans se relient par leur nom de fichier (`grand-direct.html`). Pour un écran pas encore fait, mets le lien quand même.
- **Les scripts :** du JavaScript simple, en bas de page, seulement pour les interactions (voter, ouvrir une fenêtre, changer d'onglet). Aucune bibliothèque externe.
- **Interdit :** copier l'interface d'une autre application ; créer une fausse urgence ; pousser à acheter ; mentionner une recharge en dehors de l'application (D-009).

## Avant de passer ta fiche à « À relire »

- [ ] `python3 docs/maquette/verifier.py docs/maquette/ecrans/<nom>.html` affiche « OK ». Il repère ce que le navigateur cache : page en double, texte de l'assistant oublié dans le fichier, caractères chinois, couleurs en dur.
- [ ] L'écran s'ouvre sans erreur dans le navigateur (console vide).
- [ ] À 360 px de large, il n'y a aucun défilement horizontal et rien n'est coupé.
- [ ] Les couleurs viennent des classes du thème, pas de codes en dur.
- [ ] Chaque couleur de camp est accompagnée du nom du créateur ; l'or est réservé à la gloire.
- [ ] Les textes sont en français, sans faute, au tutoiement.
- [ ] Le compte rendu de la fiche est rempli.
