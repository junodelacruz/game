# Attack

**Owner:** junodelacruz
**Code:** `src/server/Attack/`, `src/client/Attack/`, `src/shared/Attack/`
**Config:** `src/shared/Config/Attack.luau`, `src/shared/Config/TrainingDummy.luau`
**Studio tags:** `TrainingDummy` on a Model in `Workspace`

## Purpose
Left click swings the sword in combat mode, and training dummies show the damage they take. The client plays one attack so far; the server already
checks the four-hit combo of issue #50. Visual effects are #84.

## How it works
- `AttackState`: the pure rules of one player's attacks, with tests.
- `HitShape`: the pure "is the target inside the arc?", with tests.
- `AimMath`: the yaw and flat direction of a facing, used by both sides.
- `ComboRules` (shared, with tests): which attack of the combo may start, and when.
- `AttackService`: checks each request and, the step's `hitTime` later, damages what is inside the arc.
- `DummyState` (pure, with tests) and `DummyService`: dummy health and refilling.
- `AttackLogic` (client): the pure rules of when a click attacks, which clip plays and how far the step has gone,
  with tests.
- `AttackInput` (client): left click, stepping, and telling the server.
- `AttackAnimation` (client): loads and plays the clips.
- `DummyHealthView` (client): the health bar and damage numbers, built in code.

### Rules
- Attacking needs combat mode, a living character and the sword in the hand. A click with it sheathed does
  nothing, and neither does one in UI mode (Left Alt). Locked and unlocked modes both attack (see
  [combat-mode.md](combat-mode.md#cursor-modes)).
- The attack goes the way the character faces. In locked mode that follows the camera, and unlocked the movement
  keys, also during the swing (see [combat-mode.md](combat-mode.md#facing-with-the-sword-drawn)). A swing does not turn or slow the
  character.
- One swing takes `duration`; clicks during it are ignored, not saved up.
- The server takes the combo's steps in order, timed by `combo` in the config. Damage and hit time are per step.
- The hit is decided `hitTime` after the click, from where the attacker is and faces then. Sheathing or dying before that
  cancels it. Leaving combat does not.
- The arc is flat: `range` studs and `halfAngle` degrees each side of the facing, up to `maxHeight` studs up or down,
  measured between root parts. It hits every dummy inside.
- A dummy's health is full again `refillDelay` after the last hit, or `emptyRefillDelay` after reaching 0. An empty
  dummy takes nothing more.

### Animation
The slash has two clips with the same timing, both at `clipPriority`:

| Clip | Moves | Plays when |
| ---- | ----- | ---------- |
| `stand` | The whole body, with a lunge | The character stands still |
| `run` | Chest, head and arms, over the running legs | It moves, or is in the air |

- Moving off during a standing swing fades to the running clip at the same moment of the slash.
- An animation cannot move the character, so `AttackInput` moves it forward along `step`, 1.24 studs in total. The
  values match the feet in the clip, so the planted foot stays still. The step stops at walls and dummies.
- `duration` and `hitTime` match the clips (the blade crosses the target at 0.3 s). Changing them means a new clip.
- For effects, both clips have the markers `SlashStart` and `SlashEnd`, and `stand` also has `FootDown`.
- The running clip is a normal attack. The dash swing (#52) will be a separate ability with its own clip.

## Studio setup
To add a dummy, no code changes are needed:

1. Add a character model (for example from Rig Builder) with a `HumanoidRootPart` set as its `PrimaryPart`.
2. Anchor the `HumanoidRootPart`, so players cannot push it.
3. On its `Humanoid`, set `DisplayDistanceType` to None and `HealthDisplayType` to AlwaysOff.
4. Add the tag `TrainingDummy` to the model (and `Outlined` for the outline).
5. Put it inside a `CombatArea`, or it cannot be attacked from close by.

The Humanoid's own health is not used; the server keeps the dummy's in the attributes `DummyHealth` and
`DummyMaxHealth`.

## Remotes
In `ReplicatedStorage.AttackRemotes`, created by the server.

| Remote | Direction | Payload | Server checks |
| ------ | --------- | ------- | ------------- |
| `Attack` | client to server | combo step, 1 to 4; none means 1 | combat mode, alive, sword in hand; step order and timing (`ComboRules`), up to `cooldownSlack` early or `lateSlack` late |

The server reads the position and facing of the character itself. Both are replicated from the client, which owns its
character's physics.

## Known limits
- Walls do not block a hit.
- The client owns its character's physics, so an exploiter can move to a target or fake being in a combat area.
  This needs checks before attacks can hurt players or give rewards.
