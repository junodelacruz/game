# Combat mode

**Owner:** junodelacruz
**Code:** `src/server/CombatMode/`, `src/client/CombatMode/`
**Config:** `src/shared/Config/CombatMode.luau`
**Studio tags:** `CombatArea` on block Parts in `Workspace`

## Purpose
Each player is in noncombat or combat mode. The server decides which; the client only reads it. Changing the
camera and controls is a later feature (issue #48).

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
