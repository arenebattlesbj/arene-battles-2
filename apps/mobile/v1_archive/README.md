# Archive V1 — Modules Flutter désactivés pour le MVP

Ce dossier contient les modules et tests **volontairement mis hors compilation (`lib/`) pour le lancement MVP**, afin que les assistants et développeurs puissent les retrouver intacts lors du passage en **V1** (sans polluer `lib/` avec du code commenté).

## Contenu archivé

- `features/posts/` : publications, stories, enregistrements et détails de post.
- `features/publishing/` : écran de création de publication (`+ Publier`).
- `features/communities/` : communautés et camps hebdomadaires.
- `features/search/` : recherche globale.
- `features/challenges/` : quêtes du jour et défis quotidiens.
- `features/studio/` : segmentation caméra et décor virtuel.
- `features/help/` : centre d'aide.
- `features/duels/pronostic_card.dart` : cartes de pronostic (Flair).
- `test/` : tests associés (`challenges_test.dart`, `challenges_golden_test.dart`, `posts_test.dart`, `community_settings_test.dart`).

## Règles pour les assistants IA

1. **Ne pas supprimer** ce dossier sans demande explicite du fondateur.
2. **Ne pas réactiver** ces modules dans `lib/` tant que le MVP est en cours (voir `README.md` et `lib/core/config/arene_features.dart`).
3. Pour réactiver une fonctionnalité en V1 : déplacer le dossier depuis `v1_archive/features/` vers `lib/features/`, passer le drapeau correspondant dans `AreneFeatures` à `true`, puis rebrancher la route dans `lib/app/router.dart`.
