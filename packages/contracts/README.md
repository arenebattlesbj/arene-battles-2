# @arene/contracts

Le schéma unique des événements que le serveur envoie au téléphone (Flutter), à l'arène (Unity) et à la régie (Next.js). Une seule source, [src/schema.ts](src/schema.ts) ; trois traductions générées, toujours identiques.

| Fichier généré | Pour |
|---|---|
| [src/events.generated.ts](src/events.generated.ts) | Serveur NestJS et régie (types TypeScript) |
| [apps/mobile/lib/contracts/events.g.dart](../../apps/mobile/lib/contracts/events.g.dart) | Application Flutter (`ArenaEvent.fromJson`) |
| [apps/arena/Assets/Arena/Scripts/Contracts/ArenaEvents.g.cs](../../apps/arena/Assets/Arena/Scripts/Contracts/ArenaEvents.g.cs) | Arène Unity (`ArenaEvents.Parse`) |

Ne jamais modifier un fichier généré à la main : un test échoue s'il diffère du schéma.

## Règles inscrites dans le schéma

- **Officiel ou éphémère.** Un événement officiel porte `battleId`, `seq` (unique et croissant par bataille, à partir de 1) et `at` (heure du serveur, ISO 8601). Il est enregistré en base ; un client qui voit un trou dans les `seq` se resynchronise. Seuls `ENERGY_TICK` et `AUDIENCE_COUNT` sont éphémères : sans `seq`, jamais enregistrés.
- **Vote caché (D-010).** Aucun événement ne diffuse le décompte des votes ; le résultat n'apparaît qu'au moment de vérité (`ROUND_REVEALED`). Un test le vérifie.
- **Entiers sur 10 000 (D-016).** Parts du public et du jury, scores de manche, énergie.
- **Séparation score / énergie / cadeaux.** `GIFT_CONFIRMED` et `ARENA_TIER_REACHED` ne portent aucun champ de score.

## Format JSON

Un événement est un objet **plat** : l'en-tête et les champs propres au même niveau. Ce format passe tel quel dans `JsonUtility` de Unity, qui ne sait pas lire d'objets imbriqués polymorphes.

```json
{ "type": "ROUND_REVEALED", "battleId": "b-42", "seq": 31, "at": "2026-11-06T20:24:10Z",
  "round": 2, "winner": "A", "publicShareA": 5700, "juryShareA": 5417,
  "scoreA": 5559, "scoreB": 4441, "pointsA": 1, "pointsB": 1 }
```

Les énumérations circulent en chaînes (`"A"`, `"LEGENDARY"`) : enum Dart avec `parse`, constantes `string` en C#.

## Côté serveur

`parseEvent(json)` vérifie un événement avant de l'émettre ou de l'enregistrer : type connu, aucun champ manquant ou en trop, entiers, énumérations, dates avec fuseau, `seq` ≥ 1 pour un officiel, pas de `seq` pour un éphémère. En cas d'écart, il lève une `ContractError` au message en français.

## Ajouter ou modifier un événement

1. Modifier [src/schema.ts](src/schema.ts) (description en français, champs typés).
2. `pnpm --filter @arene/contracts generate` : réécrit les trois fichiers.
3. `pnpm --filter @arene/contracts test` et `pnpm --filter @arene/contracts check`.
4. Mettre à jour les écrans qui consomment l'événement (Flutter, Unity, régie).
