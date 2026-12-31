# Hit reactions

## Purpose
Shows that a blow landed (issue #115): a flinch away from it, a stagger for a heavy one, and the attacker's blade thrown
back when it is parried. These are looks only. What a hit does is decided by [enemies](enemy.md#flinching) and
[guard](guard.md).

## How it works
The clips and limits are in `Config/Reactions`; which one plays is in `ReactionRules` (shared, with tests).

| Who | When | Clip | Legs |
| --- | ---- | ---- | ---- |
| Player | A blow gets through under `heavyDamage` (25) | `front`, `left` or `right` | Left alone |
| Player | A blow gets through of 25 or more | `stagger` (does not stop the player) | Left alone |
| Enemy | It flinches from a hit under `heavyDamage` (35) | `front`, `left` or `right` | Keyed; it stands |
| Enemy | A hit of 35 or more, outside a swing, flinch or not | `stagger` | Left alone |
| Enemy | Its blow is parried | `parried`, slowed to `parryStagger` | Keyed; it stands |
| Player | An enemy parries their blow | `parried`, slowed to `enemyParry.stagger` | Keyed; they stand |

- **Side:** where the attacker is from the one hit. Within `frontHalfAngle` of the facing is the front; anything else,
  also from behind, is the nearer side.
- **Player:** the server sets `HitReaction` and then `HitReactionAt` on the player, and `HitReaction` (client) plays the
  clip. There is no remote. It plays under the attacks and the roll, so a hit during one of those barely shows; over a
  raised guard; and not at all while staggered by a broken guard or a parried blow.
- **Enemy:** `EnemyBody` plays it on the server, so everyone sees it. A new swing or its guard going up stops it, so it
  never hides a wind-up or the guard. A blow its guard stops gets no reaction.

## Known limits
- A broken guard has its own clip (`Config/Guard`, `clips.broken`).
- The legless clips keep the hips' turn but not their drop, so the stagger sinks less than the full-body draft.
