# Dodge roll

**Owner:** junodelacruz
**Code:** `src/client/Dodge/`, `src/server/Dodge/`, `src/server/Combat/HitWait.luau`, `src/shared/Dodge/`, `src/client/Vfx/RollVfx.luau`
**Config:** `src/shared/Config/Dodge.luau`; effects in `Dust.luau` and `AttackSound.luau`
**Studio tags:** none

## Purpose
Left Shift rolls out of the way of attacks in combat (issue #79).

## How it works
- `DodgeRules` (shared, with tests): the cooldown, the damage-free window, the press time and the roll's speed.
- `DodgeService` (server): takes requests and remembers when each player last rolled.
- `DodgeInput` (client): the key, and moving the character. `DodgeLogic` (with tests) says when and which way.
- `DodgeAnimation` (client): plays the clip.
- `RollVfx` (client): dust and sound for every player's roll.

### Rules
- It needs combat mode, a living character on the ground and not typing, with the sword drawn or not, in every
  cursor mode.
- It goes where WASD points, or forward with no key held: `distance` studs in `duration`, fast at first. The
  Humanoid moves the character, so walls, enemies and slopes work as when running.
- The next roll can start `cooldown` after this one did. A press just before that is
  [remembered](combat-actions.md#early-presses) and rolls as soon as it can.
- No enemy hit does damage in the first `invulnerableTime`, also from inside its arc. It is the whole roll (issue
  #163): 0.25 s of it read as being hit while rolling. See [late presses](#late-presses). The exception is an enemy's blue (undodgeable) attack: see
  [varied attacks](enemy.md#varied-attacks).
- It cuts off an attack at any point: a hit that has not landed is lost, but the
  [combo](attack.md#rules) carries on. No attack starts
  during a roll; a click made in it attacks as it ends.

### Late presses
A press takes time to reach the server, so a dodge made just before the blade on your screen used to count too late
(issue #124). Now the client sends the time the roll began, on the server's clock, and the server waits before it
judges a hit:

- A hit is held for the player's ping plus `lateMargin` (0.06 s), at most `lateWait` (0.15 s; `HitWait.forPing`), then
  does damage unless a roll covered the moment the blade arrived. A normal hit also waits `parryLate` (0.06 s) for a
  parry, so on a good connection damage shows about 0.12 s after the blade, and at worst 0.21 s (it was 0.25 s for
  everybody, issue #163).
- The roll counts from the claimed time, never more than `lateWait` before the request arrived, nor after it. The
  cooldown is measured between these times too.
- A press made after the blade never counts, however early the client claims it, once the request arrives after the
  hit was judged.
- The cost: damage cannot show with the blade exactly, a cheater can dodge up to 0.15 s after it (by faking a high
  ping), and a press held up by a lag spike longer than the margin is lost.

### Animation and effects
The clip (`Roll/Dodge`) is a shoulder roll, curled tight, with the left arm guarding the head. It is as long as
`duration`, so change them together. It is made by `animations/make_roll_v1.py`, which git ignores; see the
`blender-animation` skill. Its markers `TakeOff` and `Land` kick up dust. One sound covers the whole roll, built by
`assets/sounds/dodge/build_dodge_sounds.py`.

## Remotes
In `ReplicatedStorage.DodgeRemotes`, created by the server.

| Remote | Direction | Payload | Server checks |
| ------ | --------- | ------- | ------------- |
| `Dodge` | client to server | time of the press, `GetServerTimeNow` | finite number, clamped to the last `lateWait`; combat mode, alive, cooldown (up to `cooldownSlack` early) |

## Known limits
- The client moves its own character, so the server cannot limit how far or fast an exploiter rolls.
- Only the client checks that the character is on the ground.
- Like walking with WASD, a roll can leave a ledge.
- Damage from a new source must wait as `server/Combat/HitWait` says and then ask `DodgeService.isInvulnerable`
  for the moment it landed.
- Touch and gamepad players cannot roll yet.
