# Player health

**Owner:** junodelacruz
**Code:** `src/server/PlayerHealth/`
**Config:** `src/shared/Config/PlayerHealth.luau`
**Studio tags:** none

## Purpose
Players have 100 health and heal slowly, but never in combat.

## How it works
Health is the character's own `Humanoid.Health`, so death and respawn are Roblox's normal ones.

- `HealingRules`: the pure rules, with tests.
- `PlayerHealthService`: sets max health on every spawn, and every `healInterval` heals each living player who is
  not in combat by `healPerSecond` of their max health.

"In combat" is the `InCombatMode` attribute (see `combat-mode.md`). It stays on during the leave delay, so healing
starts only after that.

### Roblox's own healing
Roblox adds a Script named `Health` to every character, which heals 1% per second even in combat. The service
removes it, and keeps watching the character in case it is added late. Only a Script with that name directly in the
character is removed. So do not name a character script of your own `Health`.

## Remotes
None. Roblox replicates the Humanoid's health.

## Known limits
An exploiter can fake being outside a combat area and heal there (see "Known limits" in `combat-mode.md`).
