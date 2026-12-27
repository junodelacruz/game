# Outlines

**Owner:** junodelacruz
**Code:** `src/client/Outline/`, `src/client/Interaction/HoverHighlight.luau`
**Config:** `src/shared/Config/Outline.luau`
**Studio tags:** `Outlined` on a Model or part

## Purpose
Draws the ink outline around items, interactables, NPCs, enemies and players. The look and the reasons for it are in
`docs/art-style.md`.

## How it works
Client only: no remotes or server code. Each player's own device decides what to outline, based on its own camera.

- `Outlines`: the only code that makes `Highlight`s. Roblox draws one per object, so a second system with its own
  would clash. Anything that wants another color goes through this module, as hover does with `setHovered`.
- `OutlineSelection`: the pure decisions, with tests.

### What gets an outline
Roblox draws at most 255 `Highlight`s and silently ignores the rest. Disabled ones count too. The config's `budget` is
200, given out four times a second:

1. the hovered object, tagged or not
2. then the objects in the camera's view, nearest to the player's character first

Objects without an outline are otherwise unaffected. `viewMargin` includes objects just off screen, so the outline is
there before they are. Any camera mode works, because the view is read from the current camera.

Tags and characters are looked up again each time instead of tracked through events, so respawning and streaming need
no code of their own.

### Good to know
- **Highlights are reused, never destroyed.** Roblox warns that adding or removing one can cause a lag spike, while
  changing one is cheap.
- **Faded objects lose their outline** while `LocalVisibility` hides them or any part of them, for example when they
  block a dialogue shot.
- **Do not tag something inside an outlined object.** The outer outline already covers it, and Roblox draws nested ones
  badly. The code skips the inner one, so an item inside a character is part of the character's outline.
- Characters packed so tightly that their bodies intersect can lose part of their outline. This is Roblox's drawing;
  it did not happen with ordinary overlaps.

### Performance
Measured in Studio on a desktop on 2026-12-27, with 600 character models on screen: about 10 ms per frame both with no
outlines on them and with all 200 in use. Finding the bounds of all 600 took 0.5 ms, four times a second. Not measured
on mobile, where Roblox says the first outline costs up to 1 ms of GPU time.

## Adding an outline
Tag the Model (not the parts inside it) `Outlined` in Studio. Player characters need no tag. NPCs do: without it they
are outlined only on hover.

## Remotes
None.

## Open questions
- In combat, should enemies be outlined before nearer items? That would be a priority in `OutlineSelection.select`.
