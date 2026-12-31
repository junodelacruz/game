# Hit reactions

## Purpose
Shows that a blow landed (issue #115): a flinch away from it, a stagger for a heavy one, and the attacker's blade thrown
back when it is parried. A flinch is for the eye only (see [enemies](enemy.md#flinching) and [guard](guard.md)); a
stagger is a stun, below.

## How it works
The clips and limits are in `Config/Reactions`; which one plays is in `ReactionRules` (shared, with tests).

| Who | When | Clip | Legs |
| --- | ---- | ---- | ---- |
| Player | A blow gets through under `heavyDamage` (25) | `front`, `left` or `right` | Left alone |
| Player | A heavy blow stuns them (25 or more) | `stagger`, slowed to the stun | Left alone |
| Enemy | It flinches from a hit under `heavyDamage` (35) | `front`, `left` or `right` | Keyed; it stands |
| Enemy | A heavy blow stuns it (35 or more) | `stagger`, slowed to the stun | Left alone |
| Enemy | Its blow is parried | `parried`, slowed to `parryStagger` | Keyed; it stands |
| Player | An enemy parries their blow | `parried`, slowed to `enemyParry.stagger` | Keyed; they stand |

- **Side:** where the attacker is from the one hit. Within `frontHalfAngle` of the facing is the front; anything else,
  also from behind, is the nearer side.
- **Player:** the server sets `HitReaction` and then `HitReactionAt` on the player, and `HitReaction` (client) plays the
  clip. There is no remote. It plays under the attacks and the roll, so a hit during one of those barely shows; over a
  raised guard; and not at all while stunned.
- **Enemy:** `EnemyBody` plays it on the server, so everyone sees it. A new swing or its guard going up stops it, so it
  never hides a wind-up or the guard. A blow its guard stops gets no reaction.

## Stun
Every stagger is a stun (issue #173): the stunned one cannot roll, attack, guard or move until it ends.

| Cause | Player | Enemy (Swordsman) | Stuns again within the immunity |
| --- | --- | --- | --- |
| Heavy hit | 0.8 s | 0.8 s | No |
| Parried | 0.8 s (`Config/Guard` `enemyParry.stagger`) | 1.2 s (`parryStagger`) | Yes |
| Guard break | 0.8 s (`meter.breakStagger`) | 1.5 s (the type's `breakStagger`) | Yes |

- `Config/Stun` has the heavy hit's length and the immunity, 2 s after any stun ends. A heavy hit in that time only
  flinches. The rules are `server/Combat/StunRules`, with tests.
- An enemy is not stunned by a heavy hit during a swing that the hit did not stop.
- The server refuses a stunned player's attacks, rolls and guard. Movement is the client's, as everywhere: its own code
  holds the character still.
- A sparkle sounds for every stun (`Config/AttackSound` `stuns`), silent until it has an id.

### Stars
Stars circle the head of whoever is stunned, for exactly as long as the stun. The server writes the end of the stun on
the model (`StunnedUntil`), and every client draws them itself (`Vfx/StunStarsView`, `Config/StunVfx`).

| Layer | What it is |
| --- | --- |
| Core | A small white cross in each star |
| Form | Four five-pointed gold stars |
| Dark backdrop | A bigger, see-through black star behind each |
| Motion | They circle the head, spin and bob |
| Debris | Small glints between them that twinkle |
| Tail | In the last 0.18 s the spikes tear off, the streaks wear away and all shrink to nothing |
| Light | A short, weak gold light |

- A streak follows each star along the circle. There is no contact layer: they touch nothing.
- They go at once when the stunned one dies or leaves.

## Known limits
- A broken guard has its own clip (`Config/Guard`, `clips.broken`).
- The legless clips keep the hips' turn but not their drop, so the stagger sinks less than the full-body draft.
