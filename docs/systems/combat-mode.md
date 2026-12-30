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

In Studio only, `CombatModeLabel` shows red text on the left of the screen: `IN COMBAT`, then
`LEAVING COMBAT - 3` counting down, and nothing out of combat. Clicks pass through it.

## Camera and controls
`PlayModeController` (`src/client/PlayMode/`) is the only code that switches them. `PlayModeLogic` holds the
rules and has the tests.

| | Noncombat | Combat (keyboard and mouse) |
| --- | --- | --- |
| Camera | Top-down | Third person, mouse locked |
| Movement | Right click | WASD, relative to the camera |
| NPCs | Can be talked to | Ignored; an open question or conversation closes |

- Left Alt frees the cursor and stops the camera turning. While free, a middle mouse drag turns it.
- The camera glides between the two. Combat starts on the side the top-down view was on, and leaving returns to
  the saved top-down view.
- The character faces the way it moves, except with the sword drawn (below).
- Touch and gamepad players keep the noncombat camera and controls.
- Settings are `combat` in `Config/Camera` and `combatKeys` in `Config/Movement`.
- A wall between the character and the camera moves the camera in front of it at once; it goes back out
  gradually. Invisible parts, parts you can walk through and characters do not count. Very close in, your own
  character is faded.

## Facing with the sword drawn
`CombatFacing` (client, `src/client/Movement/`) turns the character to the camera's direction, standing or moving,
while all of these hold: the combat camera is on with the mouse locked, the sword is drawn, and the character is
alive and not sitting. `FacingLogic` holds the rules and has the tests.

- It turns at `combatTurnRate`. It is the only code that rotates the character in combat; a swing does not.
- Forward is full speed; sideways and backward are `combatSpeed` in `Config/Movement`, blended on the diagonals.
  `CombatMovement` shortens the move vector, so `WalkSpeed` is not changed.
- Sheathing, freeing the cursor (Left Alt) or leaving combat gives facing back to the Humanoid at full speed. There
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
The client owns its character's physics, so an exploiter can fake being outside an area. This only matters once
something depends on the mode for fairness, such as enemies or damage.
