# Movement

**Owner:** junodelacruz
**Code:** `src/client/Movement/`
**Config:** `src/shared/Config/Movement.luau`, `src/shared/Config/ClickMarker.luau`
**Studio tags:** none

## Purpose
Desktop players right-click the ground to walk there, and use WASD in [combat mode](combat-mode.md). Touch players use the default dynamic thumbstick.

## How it works
Client only. `ClickToMove` handles input and walks the route; `WorldQuery` does the raycasts and calls
`PathfindingService`; `Marker` draws the click marker. `MoveLogic`, `PathLogic` and `MarkerMath` hold the decisions
and math, and have the tests.

- Characters (players and NPCs), non-collidable parts and invisible layout frames do not block a click.
- A clear, walkable straight line is walked directly. Otherwise a path is computed.
- Nobody can jump or climb, on any device (`NoJump`). Higher ground is reached by ramps and steps of at most
  `maxStep`; ladders do not work. Climbing is off because walking into a rig made the character climb it and get
  stuck.
- Click-to-move never leads off a ledge: a path is rejected if the ground under it rises or drops more than
  `maxStep`. The touch thumbstick can still walk off an edge.
- Ramps should be at least 4 studs wide (twice `agentRadius`) and no steeper than 45 degrees.
- Holding right click keeps updating the destination; path computations are rate limited.
- A new click cancels the current path, and results from older requests are ignored.
- A blocked or stuck route is planned again, up to `maxRetries` times.
- With no path, the character stops and the marker plays again in red.
- The click marker is a short wind spiral on the clicked surface. It plays once and is not tied to arrival.
  While right click is held, the running spiral follows the destination.
- `MoveTo` is sent again before its 8-second timeout.

### Starting and stopping
A clicked run outside combat speeds up over `startTime` and brakes over the last
`stopDistance` studs, never going past the destination (`transition` in `Config/Movement.luau`). `TransitionLogic`
(with tests) decides.
- The character moves on the click. A walk from standing shorter than `minDistance` has no transitions.
- A walk too short to reach full speed brakes from the speed it reached, and plays only the matching end of the stop clip.
- A new destination while running does not replay the start, and a farther one cancels a stop.
- Combat (which has [its own](combat-mode.md)), or drawing or sheathing the sword, ends a transition at once.
- Nothing brakes while right click is held, or on a walk another system asked for.
- Combat movement and the thumbstick are unchanged.

### For other systems
`ClickToMove` knows nothing about who uses these:

| Function or event | Use |
| ----------------- | --- |
| `moveTo(point, hasArrived, onDone)` | Walk without a marker. `hasArrived` is checked every frame and ends the walk early. `onDone` gets `arrived`, `failed` or `cancelled`, once |
| `cancel()` | Stop the current walk |
| `getWalk()` | Studs left to walk, and whether there is nothing to brake for |
| `setClickEnabled(enabled)` | Turn right-click movement on or off |
| `setClickClaim(claim)` | `claim(ray)` sees every right click on the world first. Returning true keeps that click, and holding it, from moving the character |
| `groundMoveStarted` | Fires when a click starts a walk to the ground |

A ground click cancels a `moveTo`. The thumbstick does not, so the caller must watch for it and call `cancel`.

## Remotes
None. The character's physics is owned by its client, so the server does not take part.

## Open questions
- Default `Scriptable` mode also turns off gamepad movement. Do we need it?
