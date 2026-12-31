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

## Try the duel

Two players fight: you defend, and a bot in the second window attacks. Build and open `trial.rbxl` as above, **not the
team's place**.

1. Open the Command Bar (View menu), paste this line and press Enter. It opens two client windows.

   ```lua
   local mode, ping = "Automatic", 100; workspace.AuthorityMode = Enum.AuthorityMode[mode]; game.ReplicatedStorage.Trial:SetAttribute("Duel", true); local n = settings().Network; n.InboundNetworkMinDelayMs = ping / 2; n.OutboundNetworkMinDelayMs = ping / 2; task.spawn(function() game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "") end)
   ```

2. Play in the window of **Player1**. WASD moves, Q rolls, E attacks. Leave Player2 alone; it starts after a few seconds.
3. Roll just before the white bar reaches you. Green means dodged, red means hit, blue is a roll. Its swings alternate
   between fast (0.3 s) and slow (0.6 s).
4. Stop the test in the Test tab, then repeat with `"Server"` instead of `"Automatic"`, and both with `200`.
   `"Automatic"` is remotes with the capped wait; `"Server"` is Server Authority.
5. Turn the delay off again, because Studio remembers it:

   ```lua
   local n = settings().Network; n.InboundNetworkMinDelayMs = 0; n.OutboundNetworkMinDelayMs = 0
   ```

Ask yourself: could you react to the slow swing? Did a dodge that looked right ever turn red? Did the bot jump around?

For a scripted run, also set the attribute `BotDefends` to true on `ReplicatedStorage.Trial`. The test then ends by
itself after a minute, and `ExecuteMultiplayerTestAsync` returns the log of all three sides.

Tests of the judging rules: `lune run test`.
