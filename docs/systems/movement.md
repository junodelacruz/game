# Movement

**Owner:** junodelacruz
**Code:** `src/client/Movement/`
**Config:** `src/shared/Config/Movement.luau`, `src/shared/Config/ClickMarker.luau`
**Studio tags:** none

## Purpose
Desktop players right-click the ground to walk there. Touch players use the default dynamic thumbstick.

## How it works
Client only. `ClickToMove` handles input and walks the route; `WorldQuery` does the raycasts and calls
`PathfindingService`; `Marker` draws the click marker. `MoveLogic`, `PathLogic` and `MarkerMath` hold the decisions
and math, and have the tests.

- Characters (players and NPCs), non-collidable parts and invisible layout frames do not block a click.
- A clear, walkable straight line is walked directly. Otherwise a path is computed.
- Nobody can jump, on any device (`NoJump`). Higher ground is reached by ramps and steps of at most `maxStep`.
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

## Remotes
None. The character's physics is owned by its client, so the server does not take part.

## Open questions
- Default `Scriptable` mode also turns off gamepad movement. Do we need it?
