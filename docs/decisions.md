# Decisions

- **2026-12-23:** Run StyLua, Selene and a Rojo build in GitHub Actions on every pull request and on pushes to `main`. Catches formatting, lint and project errors before review.
- **2026-12-23:** Store all text files with LF line endings (`.gitattributes`). Prevents Windows CRLF conversion from failing StyLua checks.
- **2026-12-23:** Commit shared VS Code settings and extension recommendations so both developers format on save the same way.
- **2026-12-24:** Automated tests are written alongside features, not at the end: new logic ships with tests, bug fixes add a test, and CI runs them. Lack of early tests caused problems on a past team project.
- **2026-12-24:** Use a custom top-down follow camera angled like RuneScape (`Scriptable`, client-only) with a fixed yaw for now. Yaw stays a parameter so rotation can be added without changing the math. Scroll changes distance, not FOV, so perspective stays the same at every zoom level.
- **2026-12-25:** Desktop moves by right click (`DevComputerMovementMode` is `Scriptable`, so default WASD, jump and gamepad controls are off); touch keeps the dynamic thumbstick. Both settings live in `default.project.json` so they are in git.
