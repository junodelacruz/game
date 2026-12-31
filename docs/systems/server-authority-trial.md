# Server Authority trial (issue #113)

A trial and a recommendation. Nothing in the game changed, and the decision is not made yet. The trial code is in
`trials/server-authority/`, outside the Rojo project of the game.

## Recommendation

**Keep today's remotes, and add two things before tight dodge or parry windows:**

1. **Draw the enemy's swing from the server's clock.** The server says when the swing hits, and each client plays the
   clip so that the blade arrives at that moment. Today the client sees everything one network trip late.
2. **A capped wait.** The client sends the time of its press with the dodge. The server judges a hit up to 0.15 s late
   and counts a press from the claimed time, never more than 0.15 s before it arrived.

Do not move to Server Authority now. It does remove the delay completely, but it means rewriting how every character
moves, and for enemy attacks that only the server decides, it left the player **less** time to react than today.
Look again if the game gets player-against-player combat or if movement cheats become a problem.

## Why the delay has two halves

At 100 ms round trip you see the enemy's swing about 0.06 s late, and your press takes another 0.06 s to reach the
server. So a press timed to the blade on your screen counts 0.12 s late. Each of the two additions removes one half.

## Results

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

- **Movement, the largest part, for the whole game and not only combat.** It is one setting on `Workspace`. A
  `CFrame` written by the client was undone by the server, which is how facing and the attack step work today.
  `Humanoid:Move` called from our own code set `MoveDirection` but did not move the character (cause not found), which
  is how combat movement and the roll work. `CombatMovement`, `CombatFacing`, `ClickToMove`, the roll and the attack
  step would all need another way. The roll moved when the trial set the velocity.
- **Attack and dodge:** remotes become Input Actions under the Player, and the logic runs in `BindToSimulation` on both
  sides. State lives in attributes on the character, because Luau variables and Player attributes are not rolled back.
  The camera's yaw has to be sent as input. Sounds and effects are drawn from the attributes, outside the simulation.
- **Enemy:** `EnemyService` uses pathfinding (which yields) and its own random numbers, so it would stay on the server.
  Its swings stay unpredicted, with the reaction time in the table above.
- **Also:** it turns on streaming and deferred events, which every client script has to cope with.
- **State machine (#112):** plain values that fit in attributes (numbers, booleans, short strings), and no own clock.

## Risks

- **Capped wait:** a cheater can claim a press up to the cap earlier, so can dodge 0.15 s after seeing the hit land.
  Against computer enemies that only helps the cheater. Against players it would matter.
- **Capped wait:** above about 300 ms ping the cap no longer covers the upload.
- **Server Authority:** resimulating costs the client processor time (920 repeated steps in a one-minute run at 356 ms
  with two predicted objects). The cost on a slow computer or with many enemies was not measured.
- **Server Authority:** converting later costs more, because each new combat system has to be rewritten too.

## Not verified

- A person playing: the script has no reaction time and always presses on time.
- A real internet connection, more than one player, or a published game. All runs were one Studio playtest.
- Parry. It was taken to behave like dodge.
- Enemies that move, lunge or turn, the real animations, and animation under Server Authority.
- The "today" runs used a stand-in Roblox animation, not the Swordsman's clip.
- The capped wait was judged beside today's rule in the trial; it was not built into the game.
- Which way of moving a character is the right one under Server Authority.
