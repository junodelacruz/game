# Decisions

- **2026-12-23:** Run StyLua, Selene and a Rojo build in GitHub Actions on every pull request and on pushes to `main`. Catches formatting, lint and project errors before review.
- **2026-12-23:** Store all text files with LF line endings (`.gitattributes`). Prevents Windows CRLF conversion from failing StyLua checks.
- **2026-12-23:** Commit shared VS Code settings and extension recommendations so both developers format on save the same way.
- **2026-12-24:** Automated tests are written alongside features, not at the end: new logic ships with tests, bug fixes add a test, and CI runs them. Lack of early tests caused problems on a past team project.
- **2026-12-24:** Use a custom top-down follow camera angled like RuneScape (`Scriptable`, client-only) with a fixed yaw for now (superseded 2026-12-25: players can rotate yaw). Yaw stays a parameter so rotation can be added without changing the math. Scroll changes distance, not FOV, so perspective stays the same at every zoom level.
- **2026-12-25:** Desktop moves by right click (`DevComputerMovementMode` is `Scriptable`, so default WASD, jump and gamepad controls are off); touch keeps the dynamic thumbstick. Both settings live in `default.project.json` so they are in git.
- **2026-12-25:** Players can rotate the camera's yaw: middle mouse drag or left/right arrows on desktop, a one-finger drag outside the thumbstick and UI on touch. Pitch stays fixed to keep the RuneScape-style view, right click stays movement only, and yaw is kept through respawns.
- **2026-12-25:** Click-to-move walks a clear straight line directly and uses `PathfindingService` otherwise. Direct walking feels more responsive and avoids waypoint zigzags in open ground. Jumps happen only where a path asks for one.
- **2026-12-25:** Everyone spawns as one `StarterCharacter` model instead of their Roblox avatar. The model stays in the place file (Studio owns it); a server startup check warns when it is missing something, because git cannot review it.
- **2026-12-25:** No jumping on any device, and click-to-move never drops off ledges (replaces "jumps happen only where a path asks for one"). Height changes go through ramps and steps, so level design controls where players can go.
- **2026-12-26:** The game has no walking, only running. The custom run fills both the `walk` and `run` slots of Roblox's `Animate` script.
- **2026-12-26:** The dialogue box is a temporary placeholder built in code, an approved exception to "Studio owns UI layout". It stays in one module (`DialogueView`) so a Studio-built UI can replace it.
- **2026-12-26:** One module, `CameraController`, moves the camera, and each view (top-down, dialogue, later combat) is a mode it switches between. Two systems writing the camera every frame would fight, and this gives every switch the same glide.
- **2026-12-27:** Ink outlines use Roblox `Highlight`, not an inverted hull. A tag is all an asset needs, it works on animated characters, and 200 at once had no measurable cost on desktop. The price is a fixed width of about 2 pixels and no lines inside an object, so those belong in the asset.
- **2026-12-27:** One client module, `Outlines`, owns every `Highlight`, and hover only changes the color. Roblox draws one per object and 255 in total, so separate systems would clash. The nearest objects in view come first.
- **2026-12-27:** The cel-shaded look comes from flat palettes and matte materials, since Roblox has no custom shaders. Lighting stays unchanged for now because the environment is still a foundation; proposed values are in `docs/art-style.md`.
- **2026-12-27:** Every feature and bug is tracked in GitHub Issues with type, priority and area labels, and pull requests close them with `Closes #<number>`. Both developers and Claude can see what is planned, taken and done.
- **2026-12-28:** Animations accept slight clipping, and the animation skill approves key poses first and compares variants, to cut the number of review rounds.
