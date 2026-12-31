# Server Authority trial

Throwaway code for issue #113. It is **not** part of the game. Results and the recommendation are in
[docs/systems/server-authority-trial.md](../../docs/systems/server-authority-trial.md).

Never sync or run it in the team's place.

## Run

From this folder:

```powershell
rojo build trial.project.json -o trial.rbxl
```

1. Open `trial.rbxl` in Studio (a new, separate window).
2. Set the delay in Studio's network simulator.
3. Press Play and wait about a minute, until `ServerLog` in ReplicatedStorage ends with `done`.
4. Read `ServerLog` (server) and `ClientLog` (client) in ReplicatedStorage.
5. Set the network simulator back to off. Studio remembers it.

As built, the place runs **today's approach** (remotes). For **Server Authority**, set `Workspace.AuthorityMode` to
`Server` before pressing Play. To make only the server know when the next swing starts, add the boolean attribute
`ServerDecides` to `ReplicatedStorage.Trial` and set it to true.

A script presses the keys, so do not touch them. Q dodges and E attacks if you want to try by hand.

Tests of the judging rules: `lune run test`.
