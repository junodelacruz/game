# Development Workflow

How we build this game together. Both developers follow this document. Update it when a practice changes, in the same pull request as the change.

---

## 1. Principles

1. **Git owns code. Roblox owns the world.** Scripts live in this repo and reach Studio through Rojo. Models, terrain, lighting and UI layout live in the place file and are edited in Studio.
2. **Small, reviewed changes.** One feature per branch, one branch per pull request, reviewed by the other developer before merging.
3. **Server is authoritative.** The client asks; the server decides. Never trust the client for currency, damage, rewards or inventory.
4. **Ship small, then iterate.** A finished small game beats an unfinished large one. Decisions are driven by playtests and analytics.
5. **Claude is a collaborator, not an autopilot.** We plan with it, review its output, and understand every change we merge.

---

## 2. Tools and when to use them

| Situation                                          | Tool                                                                       |
| -------------------------------------------------- | -------------------------------------------------------------------------- |
| Writing and editing code                           | VS Code + Rojo                                                             |
| AI coding, refactoring, debugging, code review     | Claude Code (VS Code extension)                                            |
| Claude needs to see or change the open game        | Roblox Studio MCP (connected to Claude Code)                               |
| Building levels, placing models, terrain, lighting | Roblox Studio (shared Dev place, Team Create)                              |
| UI layout                                          | Roblox Studio (logic in code)                                              |
| Particles and visual effects                       | Studio emitters; Creator Store packs; Claude for triggers and tuning       |
| Simple props and blockouts                         | Build in Studio with parts                                                 |
| Custom 3D models (free)                            | Roblox's built-in mesh generator in Studio                                 |
| Cleaning up or optimizing a mesh                   | Blender (Blender MCP optional, for Claude-driven cleanup and batch export) |
| Character animation                                | Blender, live through the Blender MCP: the `animation` skill               |
| Design notes, references, decisions                | Markdown files in `docs/`                                                  |
| Task tracking                                      | GitHub Issues                                                              |
| Formatting and linting                             | StyLua and Selene (installed through Rokit)                                |
| Headless unit tests                                | Lune (installed through Rokit)                                             |

Do not add a new tool until a real need appears. Record any new tool in this table.

---

## 3. One-time setup (each developer)

### Accounts and access
- [ ] Roblox account added to the game's group with edit permission
- [ ] GitHub account added as a collaborator on this repo
- [ ] Claude Pro (or higher) for Claude Code

### Software
- [ ] Roblox Studio
- [ ] VS Code
- [ ] Git
- [ ] Rokit (installs the project's pinned tools)
- [ ] Blender (only when working on custom models)

### VS Code extensions
- [ ] Claude Code (`anthropic.claude-code`)
- [ ] Luau Language Server (`JohnnyMorganz.luau-lsp`)
- [ ] Rojo (`evaera.vscode-rojo`)
- [ ] StyLua (`JohnnyMorganz.stylua`)
- [ ] Selene (`Kampfkarren.selene-vscode`)

VS Code offers all of these when you open the repo, from `.vscode/extensions.json`.

### Project
- [ ] Clone the repo
- [ ] Run `rokit install` in the repo root (installs Rojo, StyLua, Selene, Lune at pinned versions)
- [ ] Run `rojo plugin install`
- [ ] In Studio: Assistant settings > MCP Servers > enable "Studio as MCP server" > Quick connect > Claude Code CLI
- [ ] Verify with `claude mcp list` (Roblox Studio should appear)
- [ ] Create a personal test place under the group: `<Game> - Test (<name>)`

---

## 4. Places

| Place                    | Purpose                                           | Who edits                       | Code arrives through               |
| ------------------------ | ------------------------------------------------- | ------------------------------- | ---------------------------------- |
| **Dev**                  | Shared world: levels, models, UI layout, lighting | Both, via Team Create           | Rojo, from `main` only             |
| **Test (per developer)** | Writing and testing code on a branch              | One developer each              | Rojo, from that developer's branch |
| **Live**                 | The published game players see                    | Published from Dev after review | Not edited directly                |

**Rule:** never have both developers syncing code into the same place at the same time. Each person syncs their branch into their own Test place. Code reaches Dev only after merging to `main`.

---

## 5. Repository layout

```
/
├── CLAUDE.md                  Short rules Claude reads every session
├── default.project.json       Rojo: maps src/ folders into Studio (code only)
├── rokit.toml                 Pinned tool versions
├── stylua.toml / selene.toml  Formatting and lint rules
├── .gitattributes             Forces LF line endings for all text files
├── .github/
│   ├── workflows/ci.yml       CI: StyLua check, Selene, unit tests, Rojo build
│   ├── pull_request_template.md
│   └── ISSUE_TEMPLATE/        Feature and bug forms
├── .vscode/                   Shared settings (format on save) and recommended extensions
├── src/
│   ├── server/                ServerScriptService: game logic, data, validation
│   ├── client/                StarterPlayerScripts: input, UI logic, effects
│   └── shared/                ReplicatedStorage.Shared: modules both sides use
│       └── Config/            Tuning values: prices, stats, item definitions
└── docs/
    ├── WORKFLOW.md            This file
    ├── design.md              Core loop, progression, monetization, scope
    ├── art-style.md           Visual rules, palette, reference images
    ├── assets.md              Source and license of every asset
    ├── systems/               One file per major system (data, shop, combat...)
    └── decisions.md           Dated log of important decisions and why
```

`default.project.json` maps **code folders only**. It must not include Workspace, Lighting or other world services, or Rojo will overwrite Studio work.

---

## 6. Daily loop

1. `git checkout main && git pull`
2. Find the GitHub issue for what you are about to do. If there is none, create it with labels (section 13). Assign it to yourself.
3. `git checkout -b feature/<short-name>` (or continue your branch)
4. Open your **Test** place in Studio
5. `rojo serve` in VS Code, then Rojo plugin > Connect
6. Work in small steps; playtest often
7. Run StyLua, Selene and the tests (`lune run tests/run`) before committing
8. Commit with a clear message; push the branch
9. Open a pull request with `Closes #<number>` in the description; wait for CI to pass, then the other developer reviews. Merging closes the issue. **Merge only when it does** (see section 7, Merging).
10. After merging: open **Dev**, `git checkout main && git pull`, `rojo serve`, connect, verify, save
11. Save or publish any Studio work before closing

---

## 7. Git conventions

- **Branches:** `feature/<name>`, `fix/<name>`, `docs/<name>`
- **Commits:** imperative, specific. `Add coin pickup with server validation`, not `stuff` or `fixes`.
- **Pull requests:** describe what changed, why, and how it was tested. Write `Closes #<number>` for each issue the pull request completes, repeating the keyword (`Closes #1, closes #2`), so GitHub closes them on merge. For an issue it only partly does, write `Part of #<number>`.
- **Issues:** never close an issue by hand for work that has not merged. Closing by hand is for duplicates and dropped ideas: say why in a comment and close it as "not planned".
- **Review checklist:** server validates client input; new logic has tests; no leftover debug prints; no `while true` game loops; names are clear; docs updated if behavior changed.
- Never commit secrets (API keys, webhook URLs). Use Roblox secrets or keep them out of the repo.
- Never force-push to `main`.
- `main` is protected: changes arrive only through pull requests, and the CI `check` job must pass before merging.

### Merging
`main` is always a working copy of the game.

- Work on a feature branch in its own worktree, never on `main`.
- A change to the game is merged only after it has been **tested in Studio** on its branch: a playtest that drives the
  feature with input (by hand or input automation), with no new errors. Passing unit tests and CI is not enough.
- A pull request is merged only if merging **completes its issue**. Partial work (placeholder animations, a part that
  still needs approval or testing) stays an open pull request, or becomes a smaller issue of its own that this one
  completes.
- Sub sessions and subagents never merge. They open the pull request and report how to test it; whoever tested it in
  Studio merges.
- Docs-only and tooling changes need CI and review, not a playtest.

**Testing a branch before it is merged.** Rojo serves the main folder, so put the branch's files there for the test,
with the main folder clean and nobody else playtesting:

```sh
git fetch
git restore --source=origin/<branch> --staged --worktree -- src assets   # Studio now runs the branch
# playtest
git restore --source=HEAD --staged --worktree -- src assets              # back to main
```

The branch must be up to date with `main` first, or the test also undoes newer work.

---

## 8. Working with Claude

### Session structure
1. **One feature per session.** Start fresh with `/clear` between features.
2. **Plan first.** Press `Shift+Tab` for plan mode. Read the plan, correct it, then let Claude implement.
3. **Point, don't dump.** Reference specific files: "read `docs/systems/shop.md` and `src/server/Shop.luau`". Never "read the whole repo".
4. **Playtest through the MCP.** Let Claude run the game and read errors itself instead of copying output by hand.
5. **Review before committing.** Read every diff. Ask Claude to explain anything unclear. Use `/review` for a second pass.
6. **Commit, then `/clear`.**

### Orchestrator and sub sessions
One session may coordinate while others do the work.

- The orchestrator keeps its own context small: it delegates, avoids large reads and replies briefly.
- Pick work from GitHub Issues. Each sub session takes one issue, in its own worktree and branch.
- Give each a self-contained brief: issue number, files to read, what done looks like. It does not see the orchestrator's chat.
- Run sessions in parallel only if they won't edit the same files. Only one at a time syncs or playtests in a given Studio place.
- A sub session never merges. Check its result, test it in Studio, then merge (section 7, Merging). Archive finished sessions; keep those waiting on an answer.
- Record lasting decisions in `docs/decisions.md` or the issue, so later sessions find them.

### Model choice
- **Sonnet** by default: features, refactors, routine fixes.
- **Opus** for architecture decisions, hard bugs, and security reviews. It uses limits several times faster.

### Useful commands
| Command             | Use                               |
| ------------------- | --------------------------------- |
| `/clear`            | Reset between features            |
| `/compact`          | Shrink a long session mid-feature |
| `/context`          | See what is filling context       |
| `/usage`            | Check session and weekly limits   |
| `/model`            | Switch Sonnet / Opus              |
| `/rewind` (Esc Esc) | Undo back to an earlier point     |
| `/mcp`              | Check the Studio connection       |
| `/review`           | Review current changes            |

### CLAUDE.md rules
- Keep it under roughly 40 lines. It is read every session and costs tokens every time.
- It holds rules and pointers, not documentation. Details go in `docs/`.
- Changes to CLAUDE.md go through a pull request like code, since they change how both developers' Claude behaves.

### Saved workflows
Repeated prompts (for example, a security review of RemoteEvents or a "new system" checklist) should be saved as Claude Code skills in the repo so both developers use the same version.

---

## 9. Code practices

- **Client/server:** clients fire RemoteEvents with intent ("buy item 3"); the server checks everything (ownership, price, cooldown, distance) before acting.
- **Modules:** each system is a ModuleScript with a clear API. Scripts stay small and mostly just start modules.
- **Tags over names:** objects built in Studio get a CollectionService tag (`Coin`, `Spinner`, `Enemy`). Code finds tagged objects and gives them behavior, so building and coding stay independent.
- **Config in code:** prices, stats and item definitions live in `src/shared/Config/` tables, not hard-coded in logic.
- **Types:** use `--!strict` and type annotations where practical.
- **Loops:** no `while true do` for game logic. Use events, `RunService` connections, or `task.delay`.
- **Data:** all player data saves through one data module, with retries and session locking. Test saving on every change to the data shape.

---

## 10. Testing

Automated tests are written **alongside** features, never saved for the end. Manual playtesting still matters for feel, but anything with rules or math gets an automated test.

### What gets tested how

| Kind of code | Example | How it is tested |
| --- | --- | --- |
| Pure logic: no Roblox services or instances | Reward math, cooldown checks, inventory rules, input validation | **Unit tests** run headlessly (Lune) on every pull request in CI |
| Code that uses Roblox APIs | DataStore saving, RemoteEvent handlers, CollectionService setup | **Integration tests** (Jest Lua) run in Studio; in CI once Open Cloud is set up |
| Feel, visuals, physics, UI layout | Jump height, effects, menu flow | **Manual playtest** against the pull request's "How it was tested" notes |

### Rules
1. **New logic ships with tests in the same pull request.** A system's pull request is not ready for review without them.
2. **Every bug fix adds a test** that fails without the fix, when the bug is in testable code.
3. **Write code so it can be tested.** Keep rules and math in pure modules that take plain values (numbers, tables) and return results. Roblox-specific code (Touched events, DataStores, Instances) stays a thin layer that calls those modules. Pass services in as arguments where it helps, so tests can supply fakes.
4. **Tests run in CI.** Once the test runner exists, CI runs it and the ruleset blocks merging on failure.
5. **Test files** sit next to the module they test, named `<Module>.spec.luau`.

### Setup status
- [x] Unit test runner (Lune) added to `rokit.toml` and CI. **Do this in the first pull request that adds a system with logic.** No system merges without it.
- [ ] Integration tests with Jest Lua, run in Studio
- [ ] Integration tests in CI through Open Cloud Luau Execution (needs an API key stored as a GitHub secret and a test place)

Update this checklist as each step lands.

---

## 11. Asset pipeline

1. **Check the art style** in `docs/art-style.md`. Every asset must fit it.
2. **Source the asset**, in this order:
   - Build it from parts in Studio (simple props)
   - Creator Store (check license and quality)
   - Roblox built-in mesh generator (free)
   - Waspes or another generator (paid; only if needed)
   - Model it in Blender
3. **Clean up in Blender** when needed: fix scale and pivot, reduce triangle count, merge materials, export FBX.
4. **Import** with Studio's 3D Importer. Check that the triangle count is within Roblox's import limits.
5. **Place in Dev** and tag it if code needs to find it.
6. **Record the source** (generator, store link, or "original") in `docs/assets.md`.

---

## 12. Performance and quality checklist

Run before any publish:
- [ ] StreamingEnabled is on (unless there is a documented reason not to)
- [ ] MicroProfiler shows no frame spikes during normal play
- [ ] No unanchored parts that don't need physics
- [ ] Mesh and texture counts are reasonable; duplicates use the same asset
- [ ] Tested on mobile (Studio device emulator at minimum)
- [ ] Data saves and loads correctly after rejoin
- [ ] Every RemoteEvent handler validates its input

---

## 13. Communication

- **Tasks:** GitHub Issues. Every feature or bug has one issue, with a description, assigned to one person when work starts. Each issue gets these labels:

| Kind     | Labels                                                                       | How many     |
| -------- | ---------------------------------------------------------------------------- | ------------ |
| Type     | `feature`, `bug`, `chore` (tooling, docs, cleanup)                           | Exactly one  |
| Priority | `priority: high`, `priority: medium`, `priority: low`                        | Exactly one  |
| Area     | `sword`, `combat`, `movement`, `camera`, `npc`, `visuals`, `tooling`         | One or more  |

  The feature and bug forms add the type label; add priority and area after filing. A new area label is added to this table in the same change.
- **Who is touching what:** say so before starting work on a system the other person owns, to avoid conflicting branches.
- **Decisions:** anything that changes design, architecture or tooling gets a dated entry in `docs/decisions.md` with a one-line reason.
- **Weekly check-in:** review analytics (once live), check that open issues and their priorities are current, pick the next week's priorities.