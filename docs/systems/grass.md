# Swaying grass

**Owner:** junodelacruz
**Code:** `src/client/World/`, `src/shared/World/`
**Config:** `src/shared/Config/Grass.luau`
**Studio tags:** `SwayGrass` on grass clump Parts

## Purpose
Mesh grass that sways in the wind and bends away from the player. A look test (#233): it is compared with Roblox's
terrain grass, and one of them may be dropped.

## How it works
- `GrassSway`: the pure lean for a position and time, with tests.
- `GrassController`: each frame leans the tagged clumps within `radius` of the camera's focus around their bottom.
  It runs on the client only, so nothing is replicated. It stops when the player has Reduce Motion on.

## Adding grass
Tag an anchored Part or MeshPart `SwayGrass`, with `CanCollide`, `CanTouch`, `CanQuery` and `CastShadow` off. The
mesh is `assets/world/grass_clump.glb`, made by `assets/world/build_grass.py`.
