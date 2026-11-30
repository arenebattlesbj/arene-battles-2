# Mesures du sprint 1 — arène Unity sur téléphone

Objectif (CLAUDE.md) : 30 images/s stables dans l'arène, ouverture en moins de 4 s, sur un Android d'entrée de gamme.

## Téléphone de test

TECNO KI7 · Android 13 (API 33) · MediaTek Helio G88 (mt6768, GPU Mali-G52) · 8 Go de RAM.
Processeur graphique d'entrée de gamme, très répandu au Bénin ; mais plus de mémoire que le téléphone de référence (3 Go).

## Application de test

`apps/arena/Builds/arena-test.apk` (31 Mo), construite par `ArenaBuild.SceneAndAndroid` : arène seule, Lion royal rejoué toutes les 15 s, encadré de mesures à l'écran (toucher pour changer de niveau), journal `ARENE_PERF` toutes les 5 s (`adb logcat -s Unity | grep ARENE_PERF`).

## Résultats du 28 octobre 2026 (niveau Immersif)

| Période | Images/s | Pire image | Remarque |
|---|---|---|---|
| 0–5 s | 7,8 à 10,6 | 2,2 s | Chargement : à-coup au démarrage (compilation des shaders probable) |
| 5–10 s | 27,8 à 28,1 | 50–67 ms | Arène + début du Lion royal |
| 10–15 s | 25,7 à 25,8 | 84–89 ms | Pic du Lion royal |
| 15–20 s | 23,4 | 799 ms | Un à-coup isolé |

Ouverture de l'écran Android : 0,8 s (le temps jusqu'à l'arène affichée reste à mesurer précisément).

Niveaux Avancé et Accessible : non mesurés, le câble USB a décroché (erreurs USB « -71 » côté PC : câble ou port en cause).

## Résultats après optimisation (28 octobre 2026, 21 h 15, niveau Immersif)

Optimisations : résolution de calcul adaptative (60 / 75 / 90 % selon le niveau, ajustée en direct), halo au quart de la résolution, surfaces en Simple Lit, lumières secondaires allégées, faisceaux masqués en Accessible, Lion royal préchauffé au démarrage.

| Période | Images/s | Pire image | Résolution de calcul |
|---|---|---|---|
| 0–5 s | 7,8 | 2,2 s | 65 % (chargement de la scène) |
| 5–10 s | 29,9 | 34 ms | 65 % |
| 10–15 s | 30,0 | 34 ms | 70 % |
| 15–20 s | 30,0 | 34 ms | 75 % |
| 20–25 s | 29,9 | 34 ms | 80 % |

Le Lion royal passe à 6 s et à 21 s : aucune baisse. La résolution remonte seule quand le téléphone est à l'aise.
Mémoire de l'application : 323 Mo (PSS), 440 Mo (RSS). Batterie : 36,2 °C. Ouverture de l'écran Android : 1,0 s.

**Objectif « 30 images/s stables » atteint en Immersif sur Helio G88.** Restent à mesurer : Accessible et Avancé, 30 minutes de chauffe, le temps jusqu'à l'arène affichée (l'à-coup de 2 s au chargement sera caché par l'écran d'entrée), et un vrai téléphone de 3 Go.

## Lecture

- Première mesure : proche de l'objectif, pas encore « 30 stables » ; corrigé par l'optimisation ci-dessus.
- Pistes d'optimisation : halo (bloom) en demi-résolution, faisceaux transparents plus légers, préchauffage des shaders au chargement, encadré de mesures (OnGUI) retiré hors test.
- À faire : mesurer les trois niveaux, 30 minutes de chauffe, temps jusqu'à l'arène affichée.
