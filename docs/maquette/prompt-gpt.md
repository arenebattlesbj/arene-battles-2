# Prompts pour corriger les maquettes avec GPT

Trois planches, à générer **une à la fois** : colle d'abord le bloc « Style commun », puis le bloc de la planche. Joins à GPT les trois images de `__Maquette__/` pour qu'il garde le style.

---

## Style commun (à coller avant chaque planche)

> **Génère une seule IMAGE**, au format paysage 1536 × 1024. Pas de code, pas de HTML, pas de prototype interactif, pas de texte d'explication : uniquement l'image.
>
> **L'image est une planche de présentation, exactement comme les images jointes :** des écrans de téléphone Android posés côte à côte, en 2 rangées, chacun avec un titre court en dessous, sur un fond bleu nuit. Chaque écran est une maquette d'interface complète et réaliste (barre d'état, contenu, barre du bas).
>
> C'est l'application mobile ARÈNE, « le réseau social où le public décide ». Refais-la à partir des images jointes, en **gardant exactement le même style** :
> - le fond nuit bleu marine et le néon orange et bleu ;
> - le logo ARÈNE couronné ;
> - les duels coupés en deux lumières, avec le « VS » au centre ;
> - les icônes en 3D et les photos réalistes de jeunes créateurs béninois ;
> - la typographie et la mise en page des images jointes.
>
> **Couleurs exactes :**
> - fond `#020C18`, cartes `#071A2C`, relief `#0D2540`, contours `#173352` ;
> - texte `#F5F7FA`, texte secondaire `#93A4B8` ;
> - orange d'Arène `#F25F14` (boutons d'action, onglet actif, bouton +, camp Orange) ;
> - bleu `#2489E8` (camp Bleu) ;
> - or `#FFC23D`, seulement pour les trophées, les couronnes de champion et le verdict ;
> - vert `#3FBF8F` pour les confirmations.
>
> **Règles à respecter sur tous les écrans :**
> 1. **La barre du bas** a 5 onglets : Accueil · Duels · + (orange) · Défis · Profil. Pas d'onglet Cadeaux.
> 2. **Pas de coche bleue « vérifié ».** À côté du nom d'un créateur, mets l'emblème d'Arène : un petit bouclier orange. La petite couronne dorée est réservée aux champions de saison.
> 3. **Pendant un duel, ne montre jamais de pourcentage** avant que la personne ait voté. Montre le nombre de votants et le temps restant (« 12 418 votants · verdict à 21 h »).
> 4. **Équité :** les deux candidats ont la même taille. Avant le choix, le bouton de vote est neutre (contour blanc, « Choisis ton favori ») ; une fois un candidat touché, il prend la couleur de son camp et le nomme (« Voter pour Nova », en bleu).
> 5. **On ne vote jamais pour le physique d'une personne.** Les photos des duels montrent des créateurs **en action** : au micro, en train de danser, en cuisine, sur scène. Mélange hommes et femmes. Jamais deux portraits de visage côte à côte. Un duel de mode montre la tenue en pied (« Quelle tenue gagne ? »).
> 6. **Chaque publication finit en vote** : un duel, un défi ou un pronostic. Une simple publication garde J'aime et Commentaires, mais son bouton principal est « Défier ».
> 7. **Les prix sont en FCFA.** Aucun texte qui pousse à acheter.
> 8. **Les textes** sont en français, courts et sans faute d'orthographe.

---

## Planche 1 — Les écrans existants, corrigés

> **Planche 1 : une image avec 12 écrans côte à côte (2 rangées de 6). Refais ces écrans des images jointes en appliquant les règles.**
> 1. **Écran de lancement** : logo ARÈNE couronné, « Commencer », « Se connecter ».
> 2. **Connexion** :
>    - champ e-mail et champ mot de passe, puis « Se connecter » ;
>    - « Continuer avec Facebook » et « Continuer avec Google » ;
>    - à l'inscription, un champ « Téléphone (facultatif) ».
> 3. **Accueil** :
>    - en haut, la carte « L'Heure du Verdict · résultats à 21 h » (trophée doré) ;
>    - puis un duel (deux vidéos, VS, « 8 204 votants · verdict à 21 h », bouton neutre « Choisis ton favori ») ;
>    - puis une publication avec le bouton « Défier ».
> 4. **Duel en cours** :
>    - Zenith (Orange) contre Nova (Bleu), « 12 418 votants », temps restant 02:34:17, aucun pourcentage ;
>    - bouton neutre « Choisis ton favori », bouton « Envoyer un cadeau » ;
>    - en petit : « Les cadeaux soutiennent, ils ne changent jamais le résultat ».
> 5. **Écran de vote (mobile léger)** : deux tuiles de même taille, VS, bouton neutre, « 1 vote gratuit par personne ».
> 6. **Détail du duel** : les règles du duel en 3 lignes, puis « Résultat officiel à 21 h » à la place du « résultat en temps réel ».
> 7. **Duel mode** : deux tenues en pied, « Quelle tenue gagne ? », aucun pourcentage.
> 8. **Profil créateur** : l'emblème d'Arène à la place de la coche, le bouton « S'abonner » et un bouton « Défier ».
> 9. **Classement et saisons** : des filtres par talent (Danse · Musique · Humour · Mode · Cuisine) à la place de « Femmes / Hommes ».
> 10. **Portefeuille** :
>     - le solde en crédits et son équivalent en FCFA, puis « Recharger » (Google Play) ;
>     - « Historique et reçus », « Mes cadeaux », « Plafond du jour : 500 / 5 000 FCFA » ;
>     - pas de « Mes revenus ».
> 11. **Notifications** :
>     - « C'est l'Heure du Verdict : tes 3 duels sont révélés » ;
>     - « Ta voix a été décisive » ;
>     - « Nouveau badge : Série de 12 jours » ;
>     - « Kenza t'a défié » ;
>     - « Ton duel est en ligne ».
> 12. **Recherche** : les résultats avec l'emblème d'Arène, et un bouton « Suivre » orange.

---

## Planche 2 — Le vote, étape par étape

> **Planche 2 : une image avec 10 écrans côte à côte (2 rangées de 5), le parcours du vote.** Le vote est le cœur d'Arène : il doit être spectaculaire et donner de la fierté.
> 1. **Avant le vote** :
>    - Zenith (Orange) contre Nova (Bleu), même taille, gros VS lumineux ;
>    - « 12 418 votants · verdict à 21 h » ;
>    - sous le duel, la ligne « Gratuit · 1 voix par personne · le résultat ne s'achète pas » ;
>    - bouton neutre « Choisis ton favori ».
> 2. **Le candidat choisi** : la moitié de Nova s'illumine en bleu, celle de Zenith s'assombrit, et le bouton devient bleu : « Voter pour Nova ».
> 3. **Voix enregistrée** :
>    - une coche verte, « Voix enregistrée · 20 h 41 · reçu n° 48 213 » ;
>    - un badge « Tu as voté » sur la carte ;
>    - la tendance, maintenant visible : « Nova 52 % · Zenith 48 % · résultat officiel à 21 h ».
> 4. **Pronostic** : « Qui va gagner ? » Zenith ou Nova, « +20 flair si tu as raison », « Jamais d'argent en jeu ».
> 5. **Grand direct** :
>    - le créateur filmé en plein écran, l'arène lumineuse autour ;
>    - les jauges d'énergie « Camp Zenith » et « Camp Nova » ;
>    - un bouton tambour, des réactions rapides, « 3 214 votants » ;
>    - aucun pourcentage de vote.
> 6. **Vote pendant le direct** :
>    - « Vote ouvert · 60 s », deux grands boutons de même taille, « Voter pour Zenith » et « Voter pour Nova », avec le liseré de leur camp ;
>    - « Le résultat reste secret jusqu'au moment de vérité ».
> 7. **L'Heure du Verdict, 21 h** :
>    - un trophée doré, « Tous les duels du jour révélés » ;
>    - la liste de tes duels avec le gagnant de chacun ;
>    - « Tu avais vu juste 2 fois sur 3 · +40 flair ».
> 8. **La voix décisive** :
>    - « Nova gagne avec 214 voix d'avance. Ta voix a tenu. » ;
>    - un badge « Voix décisive », un bouton « Partager sur WhatsApp ».
> 9. **Mes votes** (dans le profil) :
>    - l'historique de mes votes avec le résultat (gagné, perdu, en attente) ;
>    - « 4 voix décisives » et « Série de 12 jours ».
> 10. **Vote par candidats (concours)** : « Candidate 2 sur 8 », flèches, bouton neutre « Choisis ta favorite », « 1 vote gratuit par jour ».

---

## Planche 3 — Les moments et la gloire

> **Planche 3 : une image avec 10 écrans côte à côte (2 rangées de 5) : les défis, la cérémonie, le profil et la boutique.**
> 1. **Onglet Défis** :
>    - « Défi flash · encore 7 min : ta meilleure danse sur Gbê », bouton « Relever le défi » ;
>    - « Quêtes du jour » : 3 missions avec leur progression (voter, pronostiquer, partager) ;
>    - « Série : 12 jours », avec 2 gels de série.
> 2. **Défis (suite)** :
>    - « Rendez-vous photo du dimanche, 18 h », avec le thème de la semaine ;
>    - « Choisis ton camp » : Team Afrobeats (orange) contre Team Zinli (bleu).
> 3. **Cérémonie du verdict 1, les nominés** : « Le verdict, présenté par » et un emplacement pour le sponsor ; les deux finalistes en photo ; « Le Jury du Peuple a choisi » avec 7 petits avatars.
> 4. **Cérémonie du verdict 2, dans l'ombre** : les deux candidats dans le noir, un faisceau de lumière dorée entre les deux, et la consigne « Garde le doigt sur ton favori ».
> 5. **Cérémonie du verdict 3, le boum** :
>    - un éclair, le nom du gagnant en grand et en or, sa photo et « Réaction en direct » ;
>    - des confettis dorés ;
>    - « Il a manqué 214 voix à Zenith ».
> 6. **Profil, ma vitrine** :
>    - l'emblème d'Arène et le titre « Oracle des batailles » ;
>    - une vitrine éclairée comme chez un joaillier, avec 3 coupes dorées : Vainqueur de bataille, Coupe des supporters, Champion de saison.
> 7. **Profil, mes badges** :
>    - des badges en 3 familles (créateurs, votants, tribus), chacune avec sa forme ;
>    - sous chaque badge, sa rareté (« 1,2 % des votants ») ;
>    - quelques badges verrouillés, grisés.
> 8. **Badge gagné** : le badge sort de l'ombre, balayé par une lumière, « +1 badge : Voix décisive ».
> 9. **Saisons** : « Saison 1 · Les Voix de Cotonou », un tableau à élimination (quarts, demi-finales, finale) et le classement des tribus.
> 10. **Boutique de cadeaux** :
>     - des cadeaux originaux sur le thème du stade, avec leur prix en FCFA :
>       - Applaudissements, gratuit (offert par le sponsor) ;
>       - Tambour 50 ; Flamme du camp 100 ; Projecteur 200 ; Ola 500 ;
>       - Écharpe du supporter 1 000 ; Couronne d'Arène 2 000 ; Trophée d'or 5 000 ;
>       - La Grande Arène 10 000 (légendaire : tout le stade s'illumine) ;
>     - « Les cadeaux font vibrer l'arène, jamais gagner » ;
>     - « Plafond du jour : 500 / 5 000 FCFA ».

---

## Planche 3 — version autonome, pour une IA qui ne connaît pas le projet

À utiliser quand GPT n'est plus disponible. Le prompt contient tout le contexte. Si l'outil accepte des images, joins `planche-1-ecrans-corriges.png` et `planche-2-parcours-du-vote.png` comme modèles de style. Si le résultat est trop chargé, demande deux images de 5 écrans (1 à 5, puis 6 à 10).

Le prompt, prêt à copier : [prompt-planche-3-autonome.txt](prompt-planche-3-autonome.txt).
