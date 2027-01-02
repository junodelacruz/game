# Character

**Owner:** junodelacruz
**Code:** `src/server/Character/`, `src/client/Animation/`
**Config:** `src/shared/Config/Animation.luau`
**Studio tags:** none

## Purpose
Every player spawns as the same base character, the `StarterCharacter` model, instead of their Roblox avatar.

## How it works
Roblox does the spawning: a Model named exactly `StarterCharacter` directly under `StarterPlayer` is copied
for every player. No code spawns it.

The model is part of the place file, so git does not track it. When the server starts,
`StarterCharacterCheck` reads it and warns in Output about anything missing. It never changes the model.
`RigCheck` holds the rules and has the tests.

Camera and movement need no special setup. They use `Player.Character`, its `Humanoid` and its
`HumanoidRootPart`, which any character has.

## Animations
`CustomAnimations` puts the ids from `slots` in `Config/Animation.luau` into the matching folders of the character's
`Animate` script, and again if Roblox overwrites them. To change an animation, change the config; editing the
ids in Studio has no effect. Each animation must be published under the group that owns the game
(A6 Atelier), with Looping on.

| Folder | Plays |
| ------ | ----- |
| `idle` | The custom idle |
| `walk` | The custom run, because the game has no walking |
| `run` | The custom run |

Everything else (jump, fall, climb, emotes) keeps Roblox's animations.

### Run start and stop
A clicked run from standing, or W in combat, plays a start clip: it sinks, then takes
three steps, each longer than the last. Arriving plays a stop clip: two braking steps, then the front foot goes out and
skids, kicking up dust. The feet hold the ground only at the speeds in `transition` in `Config/Movement.luau`. `RunTransition` plays them over `Animate`'s tracks and
changes `WalkSpeed` (see [movement](movement.md)). The ids are `runTransition` in `Config/Animation.luau`. With the sword drawn, its own two clips (`startDrawn`, `stopDrawn`) play
at `Action` priority, over the sword idle and run. The stop ends on the right foot, as the sword idle stands. The dust is
`StopVfx`, from the stop clip's markers `SkidStart` and `SkidEnd`, so every player sees it.

Reference for their timing: the run starts and stops of Ghost of Tsushima. Nothing was copied.

### Sword idle and run
With the sword drawn (character attribute `SwordDrawn`), `SwordAnimation` plays one of two tracks of its own over
`Animate`'s: `swordIdle` while the character stands still, `swordMove` while it moves faster than
`swordMovingSpeed`. Both fade out on sheathing, jumping, falling, climbing, swimming, sitting and dying.
`SwordAnimationLogic` holds the rules and has the tests. Both tracks are loaded when the character enters the
world, because loading at the first draw made the pose late by about half a second. Each client plays them on
its own character and Roblox shows them to the others.

**Turn steps:** a standing character with the sword drawn that is turned steps round (`TurnSteps`, rules and tests in
`TurnStepLogic`, values in `swordTurn` in `Config/Animation.luau`). The left and right clips key only the hips and legs,
over the sword idle. They are made for `authoredRate` degrees a second, where a planted foot stays put, and play
faster or slower with the real turn. Nothing plays during an attack, guard, roll or stagger.

**Movement directions:** `swordMove` is an animation graph ("Sword movement") that blends four clips: forward, back,
left and right. A diagonal is an even mix of two. The side and back clips play only while the character faces the
camera (`CombatFacing.isFacing()`); otherwise it faces the way it moves and runs forward. The script sends the graph
three parameters: `MoveX`, `MoveY` and `Speed`.

- `assets/animation/SwordMovementGraph.luau` builds the graph. To change it, edit that file, run it in Studio's Command
  Bar and publish the result as a new asset (the file says how), then set `swordMove.id`.
- `AdjustSpeed` and setting `TimePosition` do not move a graph along in the game, and stopping it does not reset it.
  So `SwordAnimation` works out where it is in its stride, and catches up with `Animate`'s run by speeding it up for a
  frame while it is still faded out.
- If a clip's length changes, update `swordMove.lengths` in `Config/Animation.luau`.

**Draw and sheathe:** when `SwordDrawn` changes, `SwordAnimation` also plays the carry style's clip (ids and times
in `Config/Sword.luau`). The clips move only the right arm, at Action priority, so the legs keep running. Meanwhile
the idle or run crossfades to or from the sword's over `bodyFadeTime`, and the incoming run takes over at the same
point of its stride as the outgoing one (the two clips differ in length, so they drift apart while running). No clip
plays on spawn or death, and changing back before the sword has moved just stops the clip. Fade times are in `swordSwap` in `Config/Animation.luau`.

They are separate tracks because swapping the ids in `Animate` means restarting it, which stops every track and
makes the character pop.

**Run speed:** `Animate` speeds the run up with the character, so the feet match the ground at any `WalkSpeed`
of 12.8 or more. Below that they slide. Changing `HipHeight` without resizing the legs also makes them slide.
`SwordAnimation` sets the sword run's speed the same way: `speed / 16 * 1.25 / (HipHeight / 2)`.

To make or change an animation, use the `animation` skill in `.claude/skills/`. It works live in an open Blender.

## Studio setup
Each place needs its own copy of the model: Dev, and both Test places.

1. Get a rig: Avatar tab > **Rig Builder** > R15 block rig, or use a custom model that meets the list below.
2. Name it exactly `StarterCharacter` and drag it into `StarterPlayer`.
3. Check every item:

| Needs | Detail |
| ----- | ------ |
| `HumanoidRootPart` | A part with this name, set as the model's `PrimaryPart` |
| `Head` and `Neck` | A `Head` part joined by a joint named `Neck`, or the character dies on spawn |
| `Humanoid` | `WalkSpeed` above 0, `HipHeight` above 0 (R15) |
| `Animator` | Inside the `Humanoid` |
| `Animate` | A LocalScript with this name, in the model or in `StarterCharacterScripts` |
| Unanchored | No part anchored. Rig Builder may anchor `HumanoidRootPart`, so check it |
| `Archivable` | On (the default) |

**Getting the `Animate` script:** press Play, find your character in Workspace, copy its `Animate` script,
press Stop, then paste it into `StarterCharacter`. The script must match the rig type (R6 or R15).

**Copying to another place:** right-click the model > **Save to File**, then in the other place right-click
`StarterPlayer` > **Insert from File**. Change the model in Dev first, then copy it to the Test places.

4. Press Play. Output should show no `StarterCharacter:` warnings.
5. Add the model to `docs/assets.md` with its source.

## Size limits
Pathfinding assumes a character about 5 studs tall and 4 wide (`agentHeight` and `agentRadius` in
`src/shared/Config/Movement.luau`). A much bigger or smaller model needs those values changed, along with
`directWidth` and `maxStep`. The startup check does not test size.

## Remotes
None.

## Open questions
- What should the final base character look like? See `docs/art-style.md`.
- Will players be able to change their look later (classes, armor)?
