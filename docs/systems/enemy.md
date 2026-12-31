# Enemies

**Owner:** junodelacruz
**Code:** `src/server/Enemy/`, `src/shared/Enemy/`
**Config:** `src/shared/Config/Enemy.luau`, one file per type in `src/shared/Config/Enemies/`
**Studio tags:** `Enemy` on a Model in `Workspace`, with the string attribute `EnemyType`

## Purpose
Enemies notice players, chase them, swing at them, give up, walk home, and come back some time after a defeat. The first
type is the `Swordsman`, with one readable swing that a player can step out of.

## How it works
Everything is decided on the server. The rules are pure modules with tests; the last three touch the world.

- `EnemyState`: what one enemy is doing, its health, target and swing. The other rules come together here.
- `Perception`: does it notice a player? `TargetChoice`: which one does it go after?
- `EnemySwing`: when a swing starts, hits and ends. Its arc is the attack's `HitShape`.
- `PathRules`: when a new path is needed. `Route`: following it, and distances along the ground.
- `ClipSpeed`: how fast the run and attack clips play.
- `EnemyRegistry` and `EnemyValidator` (shared): the list of types, and the check that their data makes sense.
- `EnemyMover`: walks to a goal, straight or with `PathfindingService`.
- `EnemyBody`: the model: its sword, clips, turning and falling apart.
- `EnemyService`: updates every enemy each `updateInterval` from one `Heartbeat` connection.

### Rules
| Mode | What it does | Ends when |
| ---- | ------------ | --------- |
| `idle` | Stands at home | It notices a player: `chase` |
| `chase` | Goes to its target and faces it within `startDistance` | Close enough, rested and no wall between: `swing`. No target: `return` |
| `swing` | Stands still, facing where the target was at the start | After `duration`: `chase` or `return` |
| `return` | Walks home, ignores players and takes no damage | At home, or after `returnTimeout`, when it teleports there: `idle` at full health |
| `defeated` | Falls apart, and disappears after `defeatedVisibleTime` | After `respawnDelay`: a new body at home, `idle` |

- It notices players in a cone in front of it and, closer, on every side. Both need a clear line of sight.
- It goes for the nearest player it notices. It keeps that target, also out of sight, until the player dies or leaves,
  or it is farther than `leashDistance` from home. If the target dies while it notices another player, it goes for that
  one.
- A swing hits every player in its arc when the wind-up ends, from where they are then. The next can start after the
  swing and its `pause`.
- Walls stop noticing, swings and hits alike. The check is `LineOfSight` (see [attack.md](attack.md#rules)).
- A target is in combat mode through the source `enemy:<number>`, one per enemy. It goes off when the enemy gives up, is
  defeated or removed, or the player dies.
- A body that falls off the map or is destroyed counts as defeated, so it respawns.

### Health
The state holds the health. The body shows it as a [damage target](attack.md#damage-targets), and its Humanoid stays at
full health until the defeat. Players lose `Humanoid.Health`, so their death is Roblox's normal one.

On defeat the root part is anchored where it is until the body disappears, because clients show the last damage number
and play the last hit sound there.

### Walking
It walks straight when no wall is in the way and there is ground for the next `groundAhead` studs. Otherwise it follows
a path, computed at most every `minInterval`, and only when the goal has moved, or the last path is blocked or used up.
Without a path it stands still and tries again. The server owns its physics, so players cannot move it from their side.

## What clients can use
There are no remotes. All of this replicates by itself:

- **The swing:** the server plays the type's `animations.attack.clip` on the enemy's `Animator`, so
  `Animator.AnimationPlayed` and the clip's markers fire on clients, as they do for other players. It is the player's
  first attack clip for now. It plays at a third of its speed (`hitTime` / `windUp`) until the hit, so the time from `SlashStart` to
  the hit is 0.3 s, not the 0.1 s of a player's. `AttackVfx` draws the slash and plays the swing sound from it (see
  [attack-vfx.md](attack-vfx.md#enemies)).
- **`EnemySwing`:** a number on the model that goes up at the start of every swing, for anything that should not depend
  on the clip. The hit comes `windUp` seconds later. A new body has no value until its first swing.
- **The model:** has the tag `Enemy` for as long as it exists. Each life is a new model, so listen to the tag.
- **Damage and health:** the tag `Damageable`, `TargetHealth` and `TargetMaxHealth`. The tag goes at the defeat.
- **The sword:** a part with the template's name, joined by `SwordJoint`, always in the hand. The enemy does not have
  the players' `SwordDrawn` and `SwordInHand` attributes.

## Studio setup
To place an enemy, no code changes are needed:

1. Copy `StarterCharacter` into `Workspace` and put it on the ground where it should live. That spot and direction are
   its home. Delete its `Animate` script.
2. Leave every part unanchored, with `HumanoidRootPart` as the `PrimaryPart`.
3. On its `Humanoid`, set `DisplayDistanceType` to None and `HealthDisplayType` to AlwaysOff.
4. Add the tags `Enemy` and `Outlined`, and the string attribute `EnemyType` with the name of a type (`Swordsman`).

The server warns about a model with an unknown type or a broken rig, and leaves it as it is. A good model is replaced
by a copy when the game starts, so do not keep references to it. To end an enemy for good from code, take its `Enemy`
tag off before destroying it.

### Adding a type
1. Copy `src/shared/Config/Enemies/Swordsman.luau`. The file name and `id` are the type's name.
2. Add it to the list in `src/shared/Enemy/EnemyRegistry.luau`. The tests check the values.
3. An attack clip that is not one of the player's combo has no slash or swing sound yet: `AttackVfx` finds them by clip.

## Known limits
- The server sees players slightly in the past, so someone who has just stepped out can still be hit. That is why the hit
  reaches only 1 stud farther than `startDistance`.
- A client owns its character's physics, so an exploiter can avoid every hit. This must be fixed before enemies give
  rewards.
- A target that it cannot reach, such as a player on a ledge without a ramp, keeps it standing there, and the player in
  combat, until the player moves or dies.
- Enemies do not avoid each other. They can get in each other's way when they chase the same player.
