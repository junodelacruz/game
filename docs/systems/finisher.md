# Finisher

**Owner:** junodelacruz
**Code:** `src/server/Finisher/`, `src/client/Finisher/`, `src/shared/Finisher/`
**Config:** `src/shared/Config/Finisher.luau`
**Studio tags:** `Enemy` (see [enemy.md](enemy.md))

## Purpose
A special move that ends a fight (issue #167). It is separate from the fourth hit of the combo, which is also called a
finisher.

**Status:** clips and sounds are approved and published.

## How it works
- `FinisherRules` (shared, with tests): when an enemy may be finished, and from how far.
- `FinisherService` (server): takes the request and checks it. `Finishing` (with tests) says who is in one.
- `EnemyService`, `EnemyState`: show the opening, hold the enemy, and defeat it.
- `FinisherInput` (client): the cue over the enemy and the key.
- `FinisherView` (client): effects and sound for everybody; position, clip and impact frames for the attacker.
- `ImpactFrames` with `ImpactShape` (with tests).

## Rules
- **Trigger:** the enemy's health is at most `lowHealthShare` (a quarter) of its maximum, whatever it is doing. A full
  stagger meter or a broken guard does not open it (issue #209).
- A cue `G FINISH` shows over the nearest open enemy within `range`, in combat with the sword in the hand. `G` asks.
- The attacker walks up: they glide, eased at both ends, to `distance` from the enemy (and `aside` to their left, so
  the blade in the right hand meets the middle of the chest) over `walk.time`, turning to it over `walk.settle`, and are
  locked for `duration`. With a wall in the way they stay put. The enemy turns to them; it does not snap. Enemy hits that
  land meanwhile do nothing, and the server refuses attacks, rolls and guards.
- The clips blend in over `clips.fadeInTime` and out over `clips.fadeOutTime`. After the impact freeze they play a
  little fast for `catchUp` seconds, so that they are back on the server's times without a jump.
- The enemy is held: nothing else hurts it. At `defeatTime` it is defeated; its body stays lying (`EnemyBody.lieDead`) until the
  respawn. With the placeholder clip it falls apart instead. If the attacker leaves or
  dies first, it recovers.

## Timeline (seconds from the start)
| Time | What |
| --- | --- |
| 0 | The attacker starts gliding in |
| `walk.time` 0.93 | They arrive and wind up |
| `hitTime` 1.53 | Stab to the chest: impact frames, freeze, heavy shake and screen warp, hit flash and sound |
| to `pullTime` | The blade is held in |
| `pullTime` 2.97 | It is pulled straight out along its own line: second flash and sound, with a smaller shake and warp |
| after | The attacker slowly wipes the blade over the left forearm, facing on; from behind, their body hides it |
| `defeatTime` 3.87 | The enemy is defeated; still on its feet, it staggers about |
| `duration` 5.67 | Control returns |
| about 5.8 | The enemy drops to its knees and falls; it lies there until it respawns |

The camera is not changed: the normal combat camera stays as the player has it. `CombatFacing` is suspended, so that
aiming it does not turn the attacker away from the enemy.

## Impact frames
Only on the attacker's screen. Two held tones, black figures on paper (0.12 s) and white figures on ink (0.16 s), then a
0.25 s fade. One change of tone, so it does not flash. With reduced motion on the device there is no change of
brightness or silhouettes, and no shake or warp: only drained color.

The shake and warp at `hitTime` (`finisher`) and `pullTime` (`finisherPull`) are the same system as the guard's; see
[guard.md](guard.md#shake-and-screen-warp).

## Remotes
In `ReplicatedStorage.FinisherRemotes`, created by the server.

| Remote | Direction | Payload | Server checks |
| ------ | --------- | ------- | ------------- |
| `Finisher` | client to server | the enemy's model | it is an enemy that is open; combat mode, alive, sword in hand, not rolling, stunned, recovering or finishing; reach (with `rangeSlack`) and line of sight |

Clients learn of it from the model's attributes: `EnemyFinisherUntil` (open until), `EnemyFinisherStartedAt` and
`EnemyFinisherBy`.

## Assets
- Animations: `assets/animation/finisher`, made live in Blender with the `animation` skill. IDs in `clips`.
- Sounds: `assets/sounds/finisher/build_finisher_sounds.py`. IDs in `sounds`.

## Known limits
- In the clip the sword hand brushes the torso as the blade comes up for the wipe, and the blade touches the left arm
  slightly during it (accepted).
- The defeated enemy is not stopped by walls while it staggers and falls.
- Touch and gamepad players cannot start one.
- Another player sees no impact frames, by design.
