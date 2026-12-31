# game
Roblox game, two developers. Code synced with Rojo (one-way, files → Studio).
Studio owns the world: models, terrain, lighting, UI layout.

## Layout
- src/server → ServerScriptService.Server
- src/client → StarterPlayer.StarterPlayerScripts.Client
- src/shared → ReplicatedStorage.Shared
- docs/README.md indexes all documentation; read only the files a task needs

## Rules
- Server is authoritative; validate every RemoteEvent input on the server
- Systems are ModuleScripts; scripts only start modules
- Studio objects get behavior via CollectionService tags, not names or paths
- Config values live in src/shared/Config, not inside logic
- --!strict where practical; no while-true game loops
- Never edit Studio-built content unless asked
- New logic ships with automated tests in the same change; keep logic in pure, testable modules (docs/WORKFLOW.md section 10)
- Run stylua and selene on changed files before finishing

## Issues
- Every feature or bug has a GitHub issue: check for it before starting; if missing, create one with a description and type, priority and area labels (docs/WORKFLOW.md section 13)
- The PR description has "Closes #<number>" for each issue it completes; never close by hand an issue whose work has not merged
- Merge only after a Studio playtest on the branch and only if it completes the issue; sub sessions never merge (docs/WORKFLOW.md section 7)

## Working style
- Developers are learning: explain why, keep changes small and scoped
- Plan before editing; one feature per session

## Sessions
- Starting work: check `gh issue list` and the files docs/README.md points to; don't rely on earlier chats
- Save tokens: read only what the task needs, keep replies short
- Orchestrating or using sub sessions: follow docs/WORKFLOW.md section 8
