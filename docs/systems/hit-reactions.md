# Hit reactions

## Purpose
Shows that a blow landed (issue #115): a flinch away from it, a stagger for a heavy one, and the attacker's blade thrown
back when it is parried. A flinch is for the eye only (see [enemies](enemy.md#flinching) and [guard](guard.md)); a
stagger is a stun, below.

## How it works
The clips and limits are in `Config/Reactions`, the clips' keys in `assets/animation/reactions`; which one plays is in `ReactionRules` (shared, with tests).

| Who | When | Clip | Legs |
| --- | ---- | ---- | ---- |
| Player | A blow gets through under `heavyDamage` (30) | `front`, `left` or `right` | Left alone |
| Player | A heavy blow stuns them (25 or more) | `stagger`, stretched to the stun | Left alone |
| Enemy | It flinches from a hit under `heavyDamage` (35) | `front`, `left` or `right` | Keyed; it stands |
| Enemy | A heavy blow stuns it (35 or more) | `stagger`, stretched to the stun | Left alone |
| Enemy | Its blow is parried | `parried`, as long as `parryRecovery` | Keyed; it stands |
| Enemy | A full charge reaches it | `stagger`, sped up to `charge.recovery`; no stun | Left alone |
| Player | An enemy parries their blow | `parried`, sped up to `enemyParry.recovery` | Keyed until they move, roll or guard |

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
| Heavy hit | 2 s | 2 s | No |
| Full [stagger meter](guard.md#stagger-meter) | 2 s (`stagger.stunTime`) | 2 s (the type's `stagger.stunTime`) | No: it waits just short of full |
| Guard breaking attack, blocked | 2 s | not used | Yes |

- A **parry** and a **full charge** do not stun. The parried one, or the enemy a full charge reaches outside a swing,
  recovers instead: no attacking (an enemy: nor guarding) for `enemyParry.recovery`, `parryRecovery` or
  `charge.recovery`, and its stagger meter fills more (`parriedFill`, `chargedFill`). Only a full meter then stuns.
- Heavy hits that stun at once: the enemy's heavy thrust (30) on a player; the player's combo
  finisher (35) on an enemy.
- `Config/Stun` has the heavy hit's length and the immunity, 2 s after any stun ends. A heavy hit in that time only
  flinches. The rules are `server/Combat/StunRules`, with tests.
- An enemy is not stunned by a heavy hit during a swing that the hit did not stop. A full stagger meter does stun it,
  and the swing is gone.
- The server refuses a stunned player's attacks, rolls and guard. Movement is the client's, as everywhere: its own code
  holds the character still.
- A long low impact with a faint sparkle sounds for every stun (`Config/AttackSound` `stuns`), silent until it has an id.

### Star
A star circles the head of whoever is stunned, for exactly as long as the stun. The server writes the end of the stun
on the model (`StunnedUntil`), and every client draws it itself (`Vfx/StunStarsView`, `Config/StunVfx`).

| Layer | What it is |
| --- | --- |
| Core | A small white cross in the star |
| Form | One five-pointed gold star |
| Dark backdrop | A bigger, see-through black star, and a black copy of the line |
| Motion | It spins and circles the head, on a circle leaning 40 degrees towards the camera |
| Tail | A line follows it, thinning away. In the last 0.18 s the spikes tear off and all shrinks to nothing |
| Light | A short, weak gold light |

- There is no contact layer or debris: it touches nothing.
- It goes at once when the stunned one dies or leaves.

## Known limits
- A broken guard has its own clip (`Config/Guard`, `clips.broken`).
- The legless clips keep the hips' turn but not their drop, so the stagger sinks less than the full-body draft.
