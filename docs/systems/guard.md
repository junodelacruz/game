# Guard and parry

**Owner:** junodelacruz
**Code:** `src/client/Guard/`, `src/server/Guard/`, `src/shared/Guard/`, `src/client/Vfx/GuardVfx.luau`
**Config:** `src/shared/Config/Guard.luau`
**Studio tags:** none

## Purpose
Holding F raises the sword into a guard that blocks enemy swings. Pressing it just before the blade arrives parries
the swing and leaves the enemy open (issue #86).

## How it works
- `GuardRules` (shared, with tests): when the guard was up, and whether a hit is parried, blocked or goes through.
- `GuardService` (server): takes requests, checks them and judges hits.
- `GuardInput` (client): the key and telling the server. `GuardLogic` (with tests) says when the guard may be up.
- `GuardAnimation` (client): the pose. `GuardVfx` (client): the flash, sound and shake of a blocked or parried hit.

### Rules
- It needs combat mode, the sword in the hand, a living character on the ground and not typing.
- The guard covers `halfAngle` each side of the way the character faces, which follows the camera.
- A guarding character stands still. It can attack or dodge at once; a key still held raises the guard again after.
- A new press gives up a [charge](attack.md#charged-slash); a key held from before does not.
- It can cut a swing's recovery short, not its wind-up or strike. See the [cancel table](combat-actions.md).
- A blocked hit does no damage, also from the heavy thrust.
- A hit within `parryWindow` of the press is parried: no damage, and the enemy loses its swing and stands helpless for
  `parryStagger`, also out of a heavy attack. Player hits during that do not shorten it.
- A press sooner than `rearmTime` after the last one cannot parry, so mashing does not work. Nor can a guard that a
  held key raised again by itself.
- A tap keeps the guard up for `minHold`.

### Late presses
Guard presses use the same wait as [dodges](dodge.md#late-presses): the client sends the time of the press, the server
counts it from then, never more than `lateWait` before it arrived, and judges each hit `lateWait` after it lands. A
press made after the blade does not count.

### The pose
A draft until the clips of issue #115 are published: the third attack's clip, stopped just after its hit (`pose` in
the config). To use a guard clip, set `pose.clip` to its id and `pose.time` to the frame to hold. `AttackVfx` ignores
tracks played at speed 0, so the pose draws no slash.

## Remotes
In `ReplicatedStorage.GuardRemotes`, created by the server.

| Remote | Direction | Payload | Server checks |
| ------ | --------- | ------- | ------------- |
| `Guard` | client to server | raised (boolean), time of the press or release, whether it is a new press | finite time, clamped to the last `lateWait`; to raise: combat mode, alive, sword in hand, not rolling or mid-swing |
| `GuardResult` | server to all | defender, attacker's root part, `"block"` or `"parry"` | none |

## Known limits
- The server takes the client's word that a press is new. An exploiter could time presses with a script, but cannot
  parry more often than `rearmTime` allows.
- Other players may see the clip's first frame instead of the held pose. Check this before player fights.
- Touch and gamepad players cannot guard yet.
