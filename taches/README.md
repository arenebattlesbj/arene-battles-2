# Les fiches de tâches

Chaque tâche confiée à un assistant de code (GitHub Copilot) est une fiche de ce dossier. [INDEX.md](INDEX.md) dit qui a quelle fiche, et dans quel ordre.

## Confier une fiche

Dans l'outil, ouvert sur le dossier `/home/carrache/arene`, colle :

> Lis AGENTS.md, puis fais la tâche taches/T-001-fil-des-duels.md. Ne modifie que les fichiers listés dans la fiche. Aucune commande Git. Remplis le compte rendu à la fin de la fiche.

## Les règles

- Une fiche n'est confiée qu'à **un seul outil à la fois**. Deux outils ne touchent jamais le même fichier.
- Deux outils peuvent travailler en même temps, chacun sur sa propre fiche. Pas plus de deux éditeurs ouverts à la fois : le PC a 14 Go de mémoire.
- **Les statuts**, en tête de fiche : `À faire` → `En cours (outil)` → `À relire` → `Validée` (ou `À reprendre`, avec la raison).
- L'assistant passe la fiche à « À relire ». Claude relit et la passe à « Validée » ou « À reprendre ». Le fondateur décide en dernier.
- La fiche T-000 est le socle commun, déjà posé par Claude. Personne d'autre ne le modifie.

## Le modèle d'une fiche

```
# T-0XX — Nom

- **Statut :** À faire
- **Outil :** …
- **Fichier autorisé :** …
- **À lire :** AGENTS.md, docs/maquette/GUIDE.md, et la partie du prototype indiquée

## Objectif
## Contenu attendu
## Vérification
## Compte rendu
```
