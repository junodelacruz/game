# Knockback

## Purpose
Blows push (issue #196): the one hit, the one hitting and the one staggered move apart, so that a hit has weight.

## How it works
Distances are in `Config/Knockback`, the rules in `shared/Combat/Knockback` (with tests). A push goes flat, straight away
from the other fighter, fast at first and slowing over `duration`.

| What happened | Player | Enemy |
| --- | --- | --- |
| A blow gets through | `hit` 1.5 | `hit` 1.2 |
| It stuns (heavy hit, full meter, broken guard) | `stagger` 4 | `stagger` 4 |
| A full charge leaves it recovering | not used | `stagger` 4 |
| The guard stops it | `block` 1; a parry: none | `block` 0.8; a parry: none |
| Their own blow reaches an enemy or its guard | `recoil` 0.4 | none |
| Their own blow is parried | `parried` 2 | `parried` 2 |

- The server decides every push. It moves enemies itself (`EnemyService`), and walls and ledges stop them, as they do a
  lunge.
- A character's movement is its client's, as everywhere, so the server writes `Knockback` and then `KnockbackAt` on the
  player and `KnockbackView` moves the character, up to a wall. There is no remote.
- A new push replaces the one under way, unless that one has farther to go.
- An enemy mid-swing is not pushed by a blow that did not stop it.
- No push in a finisher, or on the dead.

## Known limits
- Training dummies do not move and give no recoil.
- A player can be pushed off a ledge; an enemy cannot.
