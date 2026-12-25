# Movement

**Owner:** junodelacruz
**Code:** `src/client/Movement/`
**Config:** `src/shared/Config/Movement.luau`
**Studio tags:** none

## Purpose
Desktop players right-click the ground to walk there. Touch players use the default dynamic thumbstick.

## How it works
Client only. `ClickToMove` handles input, raycasting, `Humanoid:MoveTo` and the marker; `MoveLogic` makes the
decisions and has the tests.

- Characters (players and NPCs), non-collidable parts and invisible layout frames do not block a click.
- Holding right click keeps updating the destination.
- `MoveTo` is sent again before its 8-second timeout.
- A walk that stops getting closer (walking into a wall) is cancelled.

## Remotes
None. The character's physics is owned by its client, so the server does not take part.

## Open questions
- Default `Scriptable` mode also turns off keyboard jump and gamepad movement. Do we need either?
- `MoveTo` walks in a straight line. Do levels need pathfinding (`PathfindingService`)?
