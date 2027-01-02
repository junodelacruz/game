# Combat mode

**Owner:** junodelacruz
**Code:** `src/server/CombatMode/`, `src/client/CombatMode/`
**Config:** `src/shared/Config/CombatMode.luau`
**Studio tags:** `CombatArea` on block Parts in `Workspace`

## Purpose
Each player is in noncombat or combat mode. The server decides which; the client only reads it, and switches
the camera and controls to match.

## How it works
- `CombatModeState`: the pure rules, with tests.
- `AreaMath`: the pure "is this point inside this box?", with tests.
- `CombatModeService`: checks every `checkInterval` whether each character's `HumanoidRootPart` is inside a
  tagged part, and sets the `InCombatMode` boolean attribute on the `Player`.

Presence is checked rather than using `Touched`, which reports contacts per limb, can end while the character is
still inside and can miss a spawn or teleport into the middle of a part.

### Rules
- Entering an area starts combat at the next check. There is no prompt.
- Combat ends `leaveDelay` seconds after leaving every area. Coming back cancels that.
- Overlapping or touching areas act as one.
- Death and respawn end combat and any pending leave. Respawning inside an area starts it again.
- The sword can be drawn and sheathed in both modes, and nothing draws or sheathes it on a mode change.

### For other systems
`CombatModeService.setSource(player, source, active)` is the one way to change the mode. A source is a reason to
be in combat, such as a quest. The player is in combat while any source is on, and the leave delay applies when
the last one goes off. `"area"` is used by the service itself. Death does not turn a source off.

## Reading the mode on the client
Require `CombatModeClient` and use `isInCombat()`, or `observe(callback)` to also hear about changes.
`getLeaveAt()` is when combat will end while the leave delay is running. It only reads attributes, so the client has no way to change the mode. Before the server's first value arrives the
player counts as not in combat.

The HUD (`hud.md`) shows `IN COMBAT`, then
`LEAVING COMBAT - 3` counting down, and nothing out of combat. Without a Studio element
tagged `HudCombat` it is red text on the left, in Studio only.

## Camera and controls
`PlayModeController` (`src/client/PlayMode/`) is the only code that switches them. `PlayModeLogic` holds the
rules and has the tests.

| | Noncombat | Combat (keyboard and mouse) |
| --- | --- | --- |
| Camera | Top-down | Third person, mouse locked (see cursor modes) |
| Movement | Right click | WASD, relative to the camera |
| NPCs | Right click or tap | E on the one you look at; entering combat closes an open one (see [npc-dialogue.md](npc-dialogue.md#talking-in-combat)) |

- The camera glides between the two. Combat starts on the side the top-down view was on, and leaving returns to
  the saved top-down view.
- The character faces the way it moves, except with the sword drawn (below).
- Touch and gamepad players keep the noncombat camera and controls.
- Settings are `combat` in `Config/Camera` and `combatKeys` in `Config/Movement`.
- A wall between the character and the camera moves the camera in front of it at once; it goes back out
  gradually. Invisible parts, parts you can walk through and characters do not count. Very close in, your own
  character is faded.

## Cursor modes
In combat, keyboard and mouse players are in one of three modes. `CursorModeLogic` (`src/client/Camera/`) holds the
rules and has the tests.

| Mode | Key | Cursor | Mouse | With the sword drawn | Attacks |
| --- | --- | --- | --- | --- | --- |
| Locked (default) | | Hidden, dot shown | Turns the camera | Faces the camera; slower sideways and backward | Yes |
| Unlocked | V | Hidden, no dot | Turns the camera | Faces the way it moves, full speed | Yes |
| UI | Left Alt | Shown | Middle drag turns the camera | Faces the way it moves, full speed | No |

- V switches between locked and unlocked. It does nothing in UI mode.
- Left Alt enters UI mode, and pressed again returns to the mode it came from.
- Both keys toggle. Entering or leaving combat resets to locked.
- The shoulder offset is the same in every mode.
- The view eases toward where the mouse points over `smoothTime` in `combat` in `Config/Camera`. Aiming and movement
  use the mouse's direction at once.
- The keys and the dot (`Crosshair`, built in code until the HUD, #77) are in `combat` in `Config/Camera`.

## Facing with the sword drawn
`CombatFacing` (client, `src/client/Movement/`) turns the character to the camera's direction, standing or moving,
while all of these hold: the camera is in locked mode, the sword is drawn, and the character is
alive and not sitting. `FacingLogic` holds the rules and has the tests. `AutoRotate` (same folder) is the only code
that turns the humanoid's `AutoRotate` off: the combat facing and a conversation each hold it by name, so neither can
leave it off after the other.

- It is the only code that rotates the character in combat; a swing does not.
- The body follows the camera on a critically damped spring (`combatTurn` in `Config/Movement`, rules in
  `FacingLogic.follow`): it starts slowly, about `smoothTime` behind a turning camera, and eases in. A standing body
  waits until the camera is `deadZone` degrees away, then turns all the way.
- While attacking, charging or guarding it turns at `actionRate` with no spring or dead zone, so the aim is where the
  camera is.
- Forward is full speed; sideways and backward are `combatSpeed` in `Config/Movement`, blended on the diagonals.
  `CombatMovement` shortens the move vector, so `WalkSpeed` is not changed.
- Starting and stopping have weight, by the rules in `MomentumLogic`. W alone uses the clicked run's start and stop,
  clips and speeds (`transition` in `Config/Movement`): 0.6 s to full speed, and about 6 studs to stop. With the sword
  sheathed every direction does, because the character turns to face it. The other directions have no clips and are
  short (`combatMomentum`).
- Attacking, guarding, a stagger or a roll ends either at once, and a key pressed while stopping takes over from it. A
  key held through one of them moves off at the short speeds, so a fight is not slowed by the long start each time.
- Sheathing, leaving locked mode (V or Left Alt) or leaving combat gives facing back to the Humanoid at full speed. There
  is no timed switch back.
- Speed is applied on the client, which owns its movement. It can only be slower than `WalkSpeed`.
- With the sword drawn, each direction has its own running animation: see "Movement directions" in `character.md`.

## Studio setup
To add an area, no code changes are needed:

1. Add a block Part in `Workspace`. Only its box is used, so balls and wedges do not keep their shape.
2. Set `Anchored` on, and `CanCollide`, `CanTouch` and `CanQuery` off, so it does not block movement, clicks or
   cameras.
3. Make it reach from the ground to at least 10 studs up, so it holds the character's root part.
4. Add the tag `CombatArea`.
5. Set `Transparency` to 1 when done testing.

## Remotes
None. The attributes (`InCombatMode`, `CombatLeaveAt`) replicate to clients, and they send nothing.

## Known limits
The client owns its character's physics, so an exploiter can fake being outside an area. Healing
depends on the mode (see `player-health.md`), so they could heal while standing in one.
