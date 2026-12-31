# Server Authority trial (issue #113)

A trial and a recommendation. Decided on 2026-12-31: keep remotes for now (`docs/decisions.md`).
Both additions below are in the game since issue #124
(see [dodge.md](dodge.md#late-presses) and [enemy.md](enemy.md#what-clients-can-use)). The trial code is in
`trials/server-authority/`, outside the Rojo project of the game.

## Recommendation

**Keep today's remotes now, also with player fights planned for later.** Before tight dodge or parry windows, add:

1. **Draw every swing from the server's clock.** The server says when the swing hits, and each client plays the clip so
   that the blade arrives at that moment. Today the client sees everything one network trip late.
2. **A capped wait.** The client sends the time of its press with the dodge. The server judges a hit up to 0.15 s late
   and counts a press from the claimed time, never more than 0.15 s before it arrived.

Server Authority works, including movement. The first trial's movement problem had a simple cause (below). It is still
not the better choice now, because of what the player who is being attacked sees: at the same ping they notice a swing
0.12 to 0.17 s later than with remotes. In a dodge and parry game that is the wrong side to lose time on.

What remotes do not give is protection from movement cheats. **Decide again before building player fights**, and choose
Server Authority then if the fights are competitive or open to strangers, where cheating matters more than that delay.
Until then, keep combat rules in pure modules that take the time as a value, as `ActionState` does.

**Whatever is chosen, player fights need slower swings.** Attack 1 hits after 0.3 s. A person needs about that long to
react, so it cannot be dodged on sight even with no delay at all.

## Why the delay has two halves

At 100 ms round trip you see the enemy's swing about 0.06 s late, and your press takes another 0.06 s to reach the
server. So a press timed to the blade on your screen counts 0.12 s late. Each of the two additions removes one half.

## Movement under Server Authority

It works. **Cause of the first trial's failure:** Roblox's own control script (`PlayerModule`, `ControlModule` and
`InputReplication`) calls `Humanoid:Move` for every player, on both sides, in every step. It passes what the built-in
move keys say, which is zero when our code drives the character. It runs in `RunService:BindToAnimation`, after
`BindToSimulation`, so it always overwrote our call. It does this with `DevComputerMovementMode` on Scriptable too.

A client's `CFrame` write was undone because the server owns the character. A write counts only when both sides make
it, inside the simulation.

At 100 ms, in one-second probes with 16 studs/s:

| What | Moved | Client and server |
| ---- | ----- | ----------------- |
| `Move` in `BindToSimulation`, any priority, or early in `BindToAnimation` | 0 studs | - |
| `Move` in `BindToAnimation` at priority 9000 | 16.0 | same, no correction |
| `Move` in `BindToSimulation` with the built-in `CharacterContext` removed | 16.0 | same, no correction |
| The same with `WalkSpeed` 32, and 0 | 32.0, and 0 | same, no correction |
| `CFrame` turned or moved in the simulation | as asked | same, no correction |
| A direction fired into a Scriptable binding of the built-in `MoveAction` | 15.7 | client only read |

### What would replace each part

The duel trial has all of these except click-to-move and the wall check, in about 200 lines (`DuelAuthority.luau`).
The effort is an estimate.

| Today | Under Server Authority | Effort |
| ----- | ---------------------- | ------ |
| `CombatMovement` (`Move` each frame) | Keys as an Input Action under the Player, `Move` in `BindToAnimation`, late | small |
| `CombatFacing` (`CFrame`) | The same turn rule in the simulation, with the yaw from `Player:GetCameraState()` | small; our own camera has to match it |
| Roll (`WalkSpeed`, `Move`, one turn) | The same, with the start time and direction as attributes on the character | small |
| Attack step (`CFrame`) | The same write in the simulation; the wall check runs there too | small |
| `ClickToMove` (`MoveTo`) | Paths and clicks stay on the client, which fires the direction to walk into a Scriptable binding | medium |
| `RunTransition`, dialogue `Facing` | Also write `WalkSpeed` and `CFrame`, so they move into the simulation | small each |
| `AttackService`, `DodgeService`, `CombatActions` | Input Actions and attributes instead of remotes and local variables | medium |
| Enemies | Can stay on the server; every lunge, flinch and effect needs a retest | medium |

Together that is **large**, mostly because everything that moves or fights has to be retested at once: it is one
setting for the whole place. Roblox's Character Controller Library is the other route. It is in beta and replaces the
movement system, so it is more work, not less.

## Two players fighting

A Studio test with one server and two clients, both with the same ping. One bot attacked 24 times, with a 0.3 s and a
0.6 s wind-up in turn. The other ran from side to side and dodged 0.05 to 0.20 s before the blade, or at once if it saw
the swing later than that. The dodge window was 0.25 s. "Remotes" has both additions from the recommendation.

| | Remotes 100 ms | Server Authority 100 ms | Remotes 200 ms | Server Authority 200 ms |
| - | - | - | - | - |
| Defender sees the swing, after it started on their clock | 0.065 s | 0.19 s | 0.11 s | 0.29 s |
| Time left to react, 0.3 s swing | 0.23 s | 0.12 s | 0.19 s | 0.01 s |
| Time left to react, 0.6 s swing | 0.54 s | 0.41 s | 0.49 s | 0.32 s |
| Dodges counted, 0.3 s swing | 12 of 12 | 12 of 12 | 12 of 12 | 8 of 12 |
| Dodges counted, 0.6 s swing | 12 of 12 | 12 of 12 | 12 of 12 | 12 of 12 |
| Attacker sees the other's roll after | 0.12 s | 0.19 s | 0.22 s | 0.29 s |
| Attacker's sure result, after the blade lands | 0.27 s | 0.20 s | 0.37 s | 0.29 s |
| Attacker first shown "hit", then "dodged" | never | 21 of 24 | never | 20 of 24 |
| Running defender, on their screen against the attacker's | 4.2 studs | 2.8 studs | 5.4 studs | 4.3 studs |

- Without the cap, remotes counted 18 of 24 at 100 ms and 12 of 24 at 200 ms.
- **Why Server Authority shows swings later:** the client runs ahead of the server so that its presses arrive in time.
  The other player's swing travels to the server and back out while the client's clock is already ahead. Your own
  actions feel instant; the other player's are later. Roblox documents that other players are drawn in the past.
- **The false "hit":** your client guesses the result before it knows about the dodge. The game would have to hold back
  the hit effect until the server confirms it, which gives the times in the "sure result" row.
- **Server Authority is better at** agreeing on where people are, quicker results, and refusing cheats.
- One attack press of 24 was lost in a first run with Server Authority at 100 ms, and none in the later runs. The
  running defender was corrected in 32 steps by up to 1 stud at 100 ms, and in 50 by up to 2.1 at 200 ms. The causes
  were not looked into.

### Cheating in player fights

| Cheat | Remotes | Server Authority |
| ----- | ------- | ---------------- |
| Running or rolling too fast, teleporting | Possible. The server has to check speed and distance, with room for lag | Blocked: the client only sends keys |
| Dodging after the blow | Up to 0.15 s after it, by claiming an earlier press | Not possible: a press counts when the server has it |
| A script that dodges every swing | Possible | Possible |

For player fights the cap can be tightened to about half of the ping the server measures for that player, and never
over 0.15 s. That shrinks the cheat at low ping but does not end it, because a cheater can also fake a high ping.

### The state machine from #112

`ActionState` fits both approaches as it is: plain values, with the time passed in. For Server Authority its state has
to be flattened into about eight attributes, because attributes hold no tables. `CombatActions` would be rewritten: it
keeps the state in a local variable and reads `os.clock()`, and neither survives a replay. For the capped wait nothing
in `ActionState` changes. The server does not use it yet, and for player fights it should, so that a client cannot skip
the cancel rules.

## Try it yourself

About ten minutes. A script cannot judge whether it feels fair; you can. The steps are in
[trials/server-authority/README.md](../../trials/server-authority/README.md#try-the-duel).

## Results against an enemy


Each run had 24 enemy swings with 0.6 s wind-up and a 0.25 s dodge window. A script pressed dodge 0.05, 0.10, 0.15 or
0.20 s before the blade, with no human reaction time. Network delay was Studio's network simulator.

### Dodges that counted, out of 24

| Ping | Today | Capped wait | Server Authority |
| ---- | ----- | ----------- | ---------------- |
| 100 ms | 15 | 21 | 24 |
| 200 ms | 6 | 18 | 24 |
| "3G" preset, 356 ms, jitter | 1 | 8 | 24 |

Half of the swings in "Today" and "Capped wait" were drawn from the server's clock. Only those show what the
recommendation would do:

| Ping | Capped wait, clip as replicated today | Capped wait and server clock |
| ---- | ------------------------------------- | ---------------------------- |
| 100 ms | 9 of 12 | 12 of 12 |
| 200 ms | 6 of 12 | 12 of 12 |
| 356 ms | 0 of 12 | 8 of 12 |

At 356 ms the upload alone is longer than the 0.15 s cap. That is the cap doing its job.

### How late the press counted (timed to the blade on screen)

| Ping | Today | Server Authority |
| ---- | ----- | ---------------- |
| 100 ms | 0.116 s | 0.000 s |
| 200 ms | 0.216 s | 0.000 s, once 0.017 s |

### Your own hit showing (0.30 s swing)

| Ping | Today | Server Authority |
| ---- | ----- | ---------------- |
| 100 ms | 0.42 s | 0.30 to 0.32 s |
| 200 ms | 0.52 s | 0.30 to 0.33 s |

### Time left to react to a new enemy swing

This is the catch. A real enemy decides on the server when to swing, so the client cannot predict it. Under Server
Authority the client runs *ahead* of the server, so news from the server arrives even later in the client's time.
Out of the 0.6 s wind-up:

| Ping | Client learns of the swing after (Server Authority) | Time to react, Server Authority | Time to react, today | Time to react, capped wait |
| ---- | --------------------------------------------------- | ------------------------------- | -------------------- | -------------------------- |
| 100 ms | 0.18 s | 0.42 s | about 0.48 s | about 0.54 s |
| 200 ms | 0.29 s | 0.31 s | about 0.38 s | about 0.49 s |
| 356 ms | 0.48 s | 0.12 s | about 0.15 s | about 0.30 s |

The first two columns are measured. The last two are calculated from the measured delays (0.6 s minus the round trip
today; minus only the download with the cap), not measured with a person. People need about 0.3 s to react (study).

When both sides knew the schedule in advance, the Server Authority client saw swings 0.004 s late. The same effect is
available to either approach: **let the enemy announce a swing a moment before it starts**, which is the same as a
longer wind-up.

## What would change

### Recommended path (small to medium)

- **Dodge:** the `Dodge` remote carries one number, the server time of the press. Check that it is a finite number, then
  clamp it to the cap. Put the rule in `DodgeRules`, with tests. Only the dodge and later the parry need it.
- **Enemy:** the server sets the hit time as an attribute. The client plays the swing clip to match it, instead of the
  server playing it. Judging a hit waits until the cap has passed, so `EnemyState`'s hits become pending first.
- **Attack:** no change needed.
- **Combat state machine (#112):** inputs take the time they were made (`now` as an argument, no `os.clock` inside).
  A late parry can then be applied at its claimed time.
- **Cost of the wait:** when you *are* hit, damage shows up to 0.15 s later than today.

### Server Authority path (large)

- **Movement, for the whole game and not only combat:** see the table under "Movement under Server Authority".
- **Attack and dodge:** remotes become Input Actions under the Player, and the logic runs in `BindToSimulation` on both
  sides. State lives in attributes on the character, because Luau variables and Player attributes are not rolled back.
  The camera's yaw has to be sent as input. Sounds and effects are drawn from the attributes, outside the simulation.
- **Enemy:** `EnemyService` uses pathfinding (which yields) and its own random numbers, so it would stay on the server.
  Its swings stay unpredicted, with the reaction time in the table above.
- **Also:** it turns on streaming and deferred events, which every client script has to cope with.
- **State machine (#112):** plain values that fit in attributes (numbers, booleans, short strings), and no own clock.

## Risks

- **Capped wait:** a cheater can claim a press up to the cap earlier, so can dodge 0.15 s after seeing the hit land.
  Against computer enemies that only helps the cheater. Against players it matters: see "Cheating in player fights".
- **Capped wait:** above about 300 ms ping the cap no longer covers the upload.
- **Server Authority:** resimulating costs the client processor time (920 repeated steps in a one-minute run at 356 ms
  with two predicted objects). The cost on a slow computer or with many enemies was not measured.
- **Server Authority:** converting later costs more, because each new combat system has to be rewritten too.

## Not verified

**Only a person can judge** (the scripts have no reaction time and always press on time):

- Whether a swing that starts partly played looks acceptable, and whether dodges and hits feel fair on both sides.
- Whether the attacker minds the result coming 0.2 to 0.4 s after the blade.

**Not tested:**

- A real internet connection, different pings for the two players, more than two players, or a published game.
- Hits missed or landed because the two screens disagree on distance. The duel's scripted runs ignored range.
- Parry. It was taken to behave like dodge.
- The game's own animations, effects, camera and click-to-move under Server Authority. The trial drew a plain bar.
- The game's own code: both approaches were built in the trial only.
- Server Authority's cost on a slow computer or with many enemies.
