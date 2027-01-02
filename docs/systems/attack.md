# Attack

**Owner:** junodelacruz
**Code:** `src/server/Attack/`, `src/server/Combat/`, `src/client/Attack/`, `src/shared/Attack/`
**Config:** `src/shared/Config/Attack.luau`, `src/shared/Config/TrainingDummy.luau`,
`src/shared/Config/Damageable.luau`, `src/shared/Config/LineOfSight.luau`
**Studio tags:** `TrainingDummy` on a Model in `Workspace`

## Purpose
Left click swings the sword in combat mode, and training dummies show the damage they take. Clicking again in time
chains a combo of four attacks ending in a finisher (issue #50). Holding the button charges a heavier slash (issue
#122), and a click after running is a dash swing that hits all around (issue #52). Visual effects are in
[attack-vfx.md](attack-vfx.md).

## How it works
- `AttackState`: the pure rules of one player's attacks, with tests.
- `HitShape`: the pure "is the target inside the arc?", with tests.
- `AimMath`: the yaw and flat direction of a facing, used by both sides.
- `ComboRules` (shared, with tests): which attack of the combo may start, and when.
- `AttackService`: checks each request and, the step's `hitTime` later, damages what is inside the arc.
- `ChargeRules` (shared, with tests): when a held swing becomes a charge and how much damage it does.
- `DashRules` (shared, with tests): when a run is long enough for the dash swing, and its cooldown.
- `RunWatch` (server): measures each player's run for the server.
- `Hud` (client): shows the dash swing's cooldown; see `hud.md`.
- `DamageTargets`: everything attacks can damage (see [Damage targets](#damage-targets)). Its bookkeeping is in
  `TargetRegistry`, pure and with tests.
- `LineOfSight`: `isClear(from, to)`, the check for walls between two positions. It does not know who attacks, so any
  attack can use it. Its rules are in `LineRules`, pure and with tests.
- `DummyState` (pure, with tests) and `DummyService`: dummy health and refilling. Each dummy is a damage target.
- `AttackLogic` (client): the pure rules of when a click attacks, which step it is and how far the step forward has
  gone, with tests. What may interrupt a swing is in [combat-actions.md](combat-actions.md).
- `AttackInput` (client): left click, stepping forward, and telling the server.
- `AttackAnimation` (client): loads the clips and plays the step's.
- `TargetWatch` (client): follows the damage targets as they appear, are removed, and stream in and out.
- `TargetHealthView` (client): the health bar and damage numbers of every target, built in code. Their settings are
  `display` in `Damageable.luau`. `TargetHealthLogic` (pure, with tests) reads the health attributes.

### Rules
- Attacking needs combat mode, a living character on the ground and the sword in the hand. A click with it sheathed
  does nothing, and neither does one in UI mode (Left Alt). Locked and unlocked modes both attack (see
  [combat-mode.md](combat-mode.md#cursor-modes)).
- The attack goes the way the character faces. In locked mode that follows the camera, also during the swing (see
  [combat-mode.md](combat-mode.md#facing-with-the-sword-drawn)). WASD is ignored during a swing,
  but moving cuts short the return to the idle: from `chainAt`, or the finisher's `recoverAt`. The combo goes on as
  before.
- A [dodge roll](dodge.md) cuts off an attack at any point. The combo is kept: a roll started while it can still be
  continued leaves the next attack open as the roll ends, for as long as the window normally lasts. A swing rolled out
  of counts, also before its hit. After the finisher it starts again.
- The combo's timing, damage and steps forward are in `combo` in the config. The next attack can start at `chainAt`.
  A click before that is [remembered](combat-actions.md#early-presses). The chain restarts `resetDelay` after a swing
  ends. The finisher cannot be cut short by another attack, and clicks during it are ignored.
- The client picks the step with `ComboRules` and sends it; the server checks its order and timing.
- The hit is decided `hitTime` after the request, from where the attacker is and faces then. Sheathing or dying before
  that cancels it. Leaving combat does not.
- The arc is flat: `range` studs and `halfAngle` degrees each side of the facing, up to `maxHeight` studs up or down,
  measured between root parts. It hits every damage target inside that is not behind a wall.
- A wall blocks a hit when it is on the straight line between the two root parts. Walls are terrain and parts with
  `CanCollide` on that are not fully invisible. Water, player characters, damage targets and models tagged `Enemy`
  never block.
- A dummy's health is full again `refillDelay` after the last hit, or `emptyRefillDelay` after reaching 0. An empty
  dummy takes nothing more.

### Charged slash
The settings are `charge` in the config.

1. The press starts the normal attack at once, so a tap is exactly as quick as before.
2. If the button is still down `holdTime` (0.17 s) later from the same press, that swing becomes a charge: it will not
   hit, and the character stands still with the sword held back. It follows the camera's facing. A later click never
   charges an earlier swing, so clicking fast always gives the normal combo.
3. Letting go swings twice (issue #122): a cut from the top right to the bottom left (4 frames in), then a lunging
   thrust (14 frames in). Damage is all or nothing. Held `fullTime` from the press, when a glint shows on the sword
   (only to yourself), the two do `charge.damage` (20 and 30); let go sooner they do a normal attack's damage between
   them (8 and 12). There is no limit on how long it can be held.
   The attack lunges 11 studs and each hit reaches `range` 12 in front (`release.hits` and `release.step`).
4. Nothing chains from it. The next attack starts a new combo once it is over.

A full charge does not stun. Each of its hits leaves an enemy that is not mid-swing unable to attack or guard for
`charge.recovery`, and together they fill its stagger meter by `chargedFill`, split by their damage, as one hit did
before.

A [dodge roll](dodge.md) or a new press of the [guard](guard.md) key gives the charge up, and so does sheathing, Left
Alt, typing or leaving the ground. A charge also ends the combo it came from, given up or not. Any combo step can be
charged.

The server measures the hold time itself, between the attack request and the release, and picks the damage. It takes a
charge only while that swing has not landed.

### Dash swing
The settings are `dash` in the config.

- A click after running forwards for `runTime` (1 s) swings twice (issue #169): a two-handed rising cut on an 8 stud
  lunge (hit at 7 frames, 15 damage, in front), then a full turn into a spin slash on 4 more studs (hit at 18 frames,
  20 damage, all around). Both reach `range` 11. It goes the way the character faces.
- Neither hit stuns by itself; both fill the enemy's stagger meter.
- Running forwards means holding W, alone or with A or D, and moving at `minSpeed` or faster within
  `forwardHalfAngle` (55 degrees) of the facing, which takes in the 45 degree diagonals. Pure sideways and backwards
  running do not count, and end the run after `offGrace`. A stop shorter than `stopGrace` does not end it, and it
  must cover `minDistance`. Any attack, charge or dash starts the count again.
- The client also needs W down at the click. The server sees no keys: it checks the movement against the facing, with
  `angleSlack` to spare.
- The next one can start `cooldown` (6 s) after the last one did. Until then a click is the normal attack. Dying and
  rolling do not reset it.
- Nothing chains from it and holding the button does not charge it. A [dodge roll](dodge.md) cuts it off like any
  attack, and the cooldown still counts.
- The bottom of the screen says "Dash swing ready" when a click would dash, and counts the cooldown down.

The server measures the run itself from the positions it sees, asking for `runSlack` and `distanceSlack` less than the
client, and keeps its own cooldown. The client only says that it clicked.

### Damage targets
`AttackService` does not know what it hits. Any server system can make a model a target:

1. Set the attributes `TargetHealth` and `TargetMaxHealth` on it, and keep them up to date.
2. Call `DamageTargets.register(model, damage)`. A hit calls `damage(amount, attacker)`, where `attacker` is the
   Player. The system keeps the health and decides what the hit does.
3. Call `DamageTargets.unregister(model)` when it can no longer be damaged or is removed.

Registering adds the tag `Damageable` and unregistering removes it, so never add it in Studio. The attributes come
first because clients react to the tag. A target can be hit while it is in `Workspace` and has a `PrimaryPart`.

Clients show the health bar, damage numbers and hit effects of anything with the tag and a `HumanoidRootPart`, so a
new kind of target needs no client code. The bar goes away with the tag. The number and effects of the last hit play
on, but they follow the `HumanoidRootPart`, so keep a defeated model for about a second before destroying it.

### Animation
Each attack's `clip` is in `combo` in the config:

1. A diagonal slash from the upper right to the lower left. The right foot steps.
2. A level slash from left to right, with hardly any step.
3. A rising slash from the lower right to the upper left, with both hands on the sword. The left foot steps.
4. The last and heaviest: an overhead cut straight down with both hands, into a deep crouch. The right foot steps.

- Each clip starts in the pose where the one before it is at `chainAt`, so chained attacks join up.
  After a late click the character is already back in the idle, so the clip fades in slower, up to `lateFadeInTime`.
- An animation cannot move the character, so `AttackInput` moves it forward along the attack's `step`, which the
  clip's feet follow. It stops at walls and dummies.
- All seven clips of the player's attacks are made by `assets/animation/combo` from videos of the attacks acted out
  (issue #216).
- A new clip must match its attack's `hitTime`, `chainAt` and `step`.
- The hand never rotates, so the clips turn the sword in the fist: they have a pose named `StarterSword`, which moves
  the `SwordJoint` that `SwordBuilder` makes. A sword with another part name would not turn.
- The clips have the markers `SlashStart`, `SlashEnd` and `FootDown`, for effects
  (see [attack-vfx.md](attack-vfx.md)).
- The charge clip (`charge.pose`) is the first attack's wind-up: it plays once and `AttackAnimation` stops it at
  `holdTime`, so that it holds that pose until let go.
- The charged slash and the dash swing each have a clip with two hits. `hits` in the config gives each hit its time,
  damage, shape, marker (`SlashStart`, `SlashStart2`) and effects. `AttackService` lands each on its own, so a roll, a
  stun or a parry between them drops the second. A new clip must match its `hits`, `duration`, `recoverAt` and `step`.
- `HitPlan` (shared, with tests): splitting the damage between hits, and whether a hit stuns.

## Studio setup
To add a dummy, no code changes are needed:

1. Add a character model (for example from Rig Builder) with a `HumanoidRootPart` set as its `PrimaryPart`.
2. Anchor the `HumanoidRootPart`, so players cannot push it.
3. On its `Humanoid`, set `DisplayDistanceType` to None and `HealthDisplayType` to AlwaysOff.
4. Add the tag `TrainingDummy` to the model (and `Outlined` for the outline).
5. Put it inside a `CombatArea`, or it cannot be attacked from close by.

The Humanoid's own health is not used; the server keeps the dummy's in the attributes `TargetHealth` and
`TargetMaxHealth`.

## Remotes
In `ReplicatedStorage.AttackRemotes`, created by the server.

| Remote | Direction | Payload | Server checks |
| ------ | --------- | ------- | ------------- |
| `Attack` | client to server | combo step, 1 to 4; none means 1 | combat mode, alive, sword in hand; step order and timing (`ComboRules`), up to `cooldownSlack` early or `lateSlack` late |

| `Charge` | client to server | true: the button is kept down; false: it was let go | a boolean; combat mode, alive, sword in hand, not rolling; true: the swing has not landed and is at least `holdTime` old, less `cooldownSlack`; false: it is charging |
| `Dash` | client to server | nothing | combat mode, alive, sword in hand, not rolling or swinging; run time and distance (`RunWatch`); cooldown, up to `cooldownSlack` early |

The server reads the position and facing of the character itself. Both are replicated from the client, which owns its
character's physics.

## Known limits
- On a slow or uneven connection the charge request can arrive after the swing has landed. The server then ignores it
  and the release: the client shows a slash that does nothing.
- Other players may see the charge pose and the slash from the clip's first frame, as with the
  [guard pose](guard.md#known-limits).
- Touch and gamepad players cannot attack or charge yet.
- If the server measured a shorter run than the client, the client shows a dash swing and its cooldown, and nothing is
  hit.
- The feet slide through both lunges, and the body hides the blade at the spin and the thrust, so their slashes carry
  them.
- Only the line between the root parts counts: a low wall that does not reach it does not block, and a thin pillar on
  it does.
- A wall built as an invisible solid part with a visible part that is not solid does not block. Neither does a part
  parented under an invisible solid part that the line crosses. Make the visible part solid instead.
- The client owns its character's physics, so an exploiter can move to a target or fake being in a combat area.
  This needs checks before attacks can hurt players or give rewards.
