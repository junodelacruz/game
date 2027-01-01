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
- `FinisherView` (client): effects and sound for everybody; position, clip, camera and impact frames for the attacker.
- `FinisherCamera` with `FinisherShot` (with tests), `ImpactFrames` with `ImpactShape` (with tests).

## Rules
- **Trigger** (`trigger` in the config, still to be decided by the designer):
  - `"stagger"` (default): while a full stagger meter or a broken guard holds the enemy helpless (2 s for the
    swordsman, its `stagger.stunTime`). A stun from one heavy hit does not count.
  - `"lowHealth"`: while its health is at most `lowHealthShare` of its maximum.
- A cue `G FINISH` shows over the nearest open enemy within `range`, in combat with the sword in the hand. `G` asks.
- The attacker is moved to `distance` in front of the enemy and locked for `duration`. Enemy hits that land meanwhile
  do nothing, and the server refuses attacks, rolls and guards.
- The enemy is held: nothing else hurts it. At `defeatTime` it is defeated and falls apart. If the attacker leaves or
  dies first, it recovers.

## Timeline (seconds from the start)
| Time | What |
| --- | --- |
| 0 | The camera glides to the shot; the clips start |
| `hitTime` 0.53 | Impact frames, freeze, shake, hit flash and sound |
| `pullTime` 1.0 | The blade comes out: second flash and sound |
| `defeatTime` 1.37 | The enemy falls apart |
| `duration` 1.5 | Control and camera return |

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
- Animations: `assets/animation/drafts/make_finisher_v1.py`, previews with `render_finisher.py` and `sheets.py`. After
  approval, publish and set `clips.player` and `clips.enemy`. The enemy's has no sword in the preview.
- Sounds: `assets/sounds/finisher/build_finisher_sounds.py`. After approval, upload and set `sounds.hit` and `sounds.pull`.

## Known limits
- Touch and gamepad players cannot start one.
- The style check fails the drafts on head nod and bob (a death), and on the left hand passing through the torso and
  right arm as it reaches for the handle; the enemy's sword dips into the floor as it falls apart.
- Another player sees no impact frames or camera, by design.
