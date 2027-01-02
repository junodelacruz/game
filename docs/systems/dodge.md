# Dodge roll

**Owner:** junodelacruz
**Code:** `src/client/Dodge/`, `src/server/Dodge/`, `src/server/Combat/HitWait.luau`, `src/shared/Dodge/`, `src/client/Vfx/RollVfx.luau`
**Config:** `src/shared/Config/Dodge.luau`; effects in `Dust.luau` and `AttackSound.luau`
**Studio tags:** none

## Purpose
Left Shift rolls out of the way of attacks in combat (issue #79). Rolls can be chained, and stamina limits how often.

## How it works
- `DodgeRules` (shared, with tests): the gap between rolls, the damage-free windows, the press time and the roll's speed.
- `Stamina` (shared, with tests): what a roll costs and how it fills again.
- `DodgeService` (server): takes requests, and remembers each player's last roll and stamina.
- `DodgeInput` (client): the key, and moving the character. `DodgeLogic` (with tests) says when and which way.
- `DodgeAnimation` (client): plays the clip.
- `Hud` (client): shows the stamina while it is not full; see `hud.md`.
- `RollVfx` (client): dust and sound for every player's roll.

### Rules
- It needs combat mode, a living character on the ground and not typing, with the sword drawn or not, in every
  cursor mode.
- It goes where WASD points, or forward with no key held: `distance` studs in `duration`, fast at first. The
  Humanoid moves the character, so walls, enemies and slopes work as when running.
- The next roll can start `gap` (0.1 s) after this one ends. A press made during a roll is
  [remembered](combat-actions.md#early-presses) and chains then. [Stamina](#stamina) limits how many.
- No enemy hit does damage in the first `invulnerableTime`, also from inside its arc. It is the whole roll (issue
  #163): 0.25 s of it read as being hit while rolling. See [late presses](#late-presses). The exception is an enemy's blue (undodgeable) attack: see
  [varied attacks](enemy.md#varied-attacks).
- It cuts off an attack at any point: a hit that has not landed is lost, but the
  [combo](attack.md#rules) carries on. No attack starts
  during a roll; a click made in it attacks as it ends.

### Stamina
From `stamina` in the config: a bar of 100, each roll costs 25, and it fills 30 per second once 0.8 s have passed
since the latest roll began. That is 4 rolls from full; once empty, one every 1.6 s or so. A press with too little is
dropped, not remembered. A new life starts full.

The server decides. The client keeps its own copy with the same rules, so a press answers at once; nothing is sent.
The server allows a roll `cooldownSlack` early, so it is never stricter than an honest client.

### Chains and protection
Each roll is damage-free as a whole, so without a break a chain would protect for good. Two things stop that:

- `DodgeRules.protect` starts a roll's protection no sooner than `gap` after the protection before it ended, however
  close together a client claims to have pressed. So between two rolls there are always 0.1 s in which a hit counts,
  and a chain is protected at most 0.5 of every 0.6 s.
- Stamina ends the chain after 4 rolls (about 2.4 s). After that a roll comes every 1.6 s, about 30% protected.

The server keeps the protection of the latest two rolls, because a hit is judged a moment after it lands, when the
next roll of a chain may have begun.

### Late presses
A press takes time to reach the server, so a dodge made just before the blade on your screen used to count too late
(issue #124). Now the client sends the time the roll began, on the server's clock, and the server waits before it
judges a hit:

- A hit is held for the player's ping plus `lateMargin` (0.06 s), at most `lateWait` (0.15 s; `HitWait.forPing`), then
  does damage unless a roll covered the moment the blade arrived. A normal hit also waits `parryLate` (0.06 s) for a
  parry, so on a good connection damage shows about 0.12 s after the blade, and at worst 0.21 s (it was 0.25 s for
  everybody, issue #163).
- The roll counts from the claimed time, never more than `lateWait` before the request arrived, nor after it. The
  gap and the stamina are measured between these times too.
- A press made after the blade never counts, however early the client claims it, once the request arrives after the
  hit was judged.
- The cost: damage cannot show with the blade exactly, a cheater can dodge up to 0.15 s after it (by faking a high
  ping), and a press held up by a lag spike longer than the margin is lost.

### Animation and effects
The clip (`dodge_roll_v2`, source `assets/animation/dodge/roll.py`) lunges, reaches for the ground with the left hand, goes over
the left shoulder and comes up over the right foot. It is as long as `duration` and holds the ground only at `distance` and
`startSpeed`, so change them together. Enemies roll with it too. To change it, use the `animation` skill. Its markers `TakeOff` and `Land` kick up dust. One sound covers the whole roll, built by
`assets/sounds/dodge/build_dodge_sounds.py`.

## Remotes
In `ReplicatedStorage.DodgeRemotes`, created by the server.

| Remote | Direction | Payload | Server checks |
| ------ | --------- | ------- | ------------- |
| `Dodge` | client to server | time of the press, `GetServerTimeNow` | finite number, clamped to the last `lateWait`; combat mode, alive, not staggered, gap since the last roll and stamina (both up to `cooldownSlack` early) |

## Known limits
- The client moves its own character, so the server cannot limit how far or fast an exploiter rolls.
- Only the client checks that the character is on the ground.
- Like walking with WASD, a roll can leave a ledge.
- Damage from a new source must wait as `server/Combat/HitWait` says and then ask `DodgeService.isInvulnerable`
  for the moment it landed.
- Touch and gamepad players cannot roll yet.
