# Finisher

**Owner:** junodelacruz
**Code:** `src/server/Finisher/`, `src/client/Finisher/`, `src/shared/Finisher/`
**Config:** `src/shared/Config/Finisher.luau`
**Studio tags:** `Enemy` (see [enemy.md](enemy.md))

## Purpose
A special move that ends a fight (issue #167). It is separate from the fourth hit of the combo, which is also called a
finisher.

**Status:** not playtested. The animations and sounds are drafts that await approval; placeholders play instead.

## How it works
- `FinisherRules` (shared, with tests): when an enemy may be finished, and from how far.
- `FinisherService` (server): takes the request and checks it. `Finishing` (with tests) says who is in one.
- `EnemyService`, `EnemyState`: show the opening, hold the enemy, and defeat it.
- `FinisherInput` (client): the cue over the enemy and the key.
- `FinisherView` (client): effects and sound for everybody; position, clip and impact frames for the attacker.
- `ImpactFrames` with `ImpactShape` (with tests).

## Rules
- **Trigger**, either of:
  - a full stagger meter or a broken guard holds the enemy helpless (the swordsman's `stagger.stunTime`, 2 s). A stun
    from one heavy hit does not count;
  - its health is at most `lowHealthShare` (a quarter) of its maximum, whatever it is doing.
- A cue `G FINISH` shows over the nearest open enemy within `range`, in combat with the sword in the hand. `G` asks.
- The attacker walks up: they are eased onto a line `walk.distance` farther back than `distance` from the enemy (and `aside` to their left, so the
  blade in the right hand meets the middle of the chest), walk
  in over `walk.time`, and are locked for `duration`. With a wall in the way they skip the walk. Enemy hits that land meanwhile
  do nothing, and the server refuses attacks, rolls and guards.
- The enemy is held: nothing else hurts it. At `defeatTime` it is defeated; its body stays lying (`EnemyBody.lieDead`) until the
  respawn. With the placeholder clip it falls apart instead. If the attacker leaves or
  dies first, it recovers.

## Timeline (seconds from the start)
| Time | What |
| --- | --- |
| 0 | The attacker starts walking up |
| `walk.time` 0.93 | They arrive and wind up |
| `hitTime` 1.63 | Stab to the chest: impact frames, freeze, shake, hit flash and sound |
| to `pullTime` | The blade is held in |
| `pullTime` 2.93 | It is pulled straight out along its own line: second flash and sound |
| after | The attacker turns side-on, so the camera behind sees it, and slowly wipes the blade over the left forearm |
| `defeatTime` 3.87 | The enemy is defeated, on the ground where the pull left it, and stays until it respawns |
| `duration` 5.27 | Control returns |

The camera is not changed: the normal combat camera stays as the player has it. `CombatFacing` is suspended, so that
aiming it does not turn the attacker away from the enemy.

## Impact frames
Only on the attacker's screen. Two held tones, black figures on paper (0.12 s) and white figures on ink (0.16 s), with a
red cut across, then a 0.25 s fade. One change of tone, so it does not flash. With reduced motion on the device there
is no change of brightness or silhouettes, and no camera shake: only drained color and the red cut.

## Remotes
In `ReplicatedStorage.FinisherRemotes`, created by the server.

| Remote | Direction | Payload | Server checks |
| ------ | --------- | ------- | ------------- |
| `Finisher` | client to server | the enemy's model | it is an enemy that is open; combat mode, alive, sword in hand, not rolling, stunned, recovering or finishing; reach (with `rangeSlack`) and line of sight |

Clients learn of it from the model's attributes: `EnemyFinisherUntil` (open until), `EnemyFinisherStartedAt` and
`EnemyFinisherBy`.

## Drafts awaiting approval
- Animations: `assets/animation/drafts/make_finisher_v3.py`, previews with `render_finisher_v3.py`. After
  approval, publish and set `clips.player` and `clips.enemy`. The enemy's has no sword in the preview.
- Sounds: `assets/sounds/finisher/build_finisher_sounds.py`. After approval, upload and set `sounds.hit` and `sounds.pull`.

## Known limits
- In the draft clip the sword handle grazes the right upper arm on the way in and out (the style check's only failure;
  accepted as slight clipping).
- The placeholder clip has no walking legs: the character glides in until the real clip is published.
- Touch and gamepad players cannot start one.
- Another player sees no impact frames, by design.
