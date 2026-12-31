# Enemies

**Owner:** junodelacruz
**Code:** `src/server/Enemy/`, `src/shared/Enemy/`, `src/client/Enemy/`
**Config:** `src/shared/Config/Enemy.luau`, one file per type in `src/shared/Config/Enemies/`
**Studio tags:** `Enemy` on a Model in `Workspace`, with the string attribute `EnemyType`

## Purpose
Enemies notice players, chase them, lunge and swing at them, flinch when hit, give up, walk home, and come back some time
after a defeat. The first type is the `Swordsman`, with three attacks (issue #111).

## How it works
Everything is decided on the server; clients only draw the swings. The rules are pure modules with tests; the last
four touch the world.

- `EnemyState`: what one enemy is doing, its health, target and swing. The other rules come together here.
- `Perception`: does it notice a player? `TargetChoice`: which one does it go after?
- `EnemySwing`: which attack, when it starts, hits and ends, where it aims and how far it lunges. Its arc is the
  attack's `HitShape`.
- `PathRules`: when a new path is needed. `Route`: following it, and distances along the ground.
- `ClipSpeed` (shared): how fast the run and attack clips play, and where in its clip a swing is at any moment.
- `EnemyRegistry` and `EnemyValidator` (shared): the list of types, and the check that their data makes sense.
- `EnemyMover`: walks to a goal, straight or with `PathfindingService`.
- `EnemyBody`: the model: its sword, clips, turning and falling apart.
- `EnemyService`: updates every enemy each `updateInterval` from one `Heartbeat` connection, and a swinging one every
  frame.
- `EnemySwingView` (client): plays each swing's clip from the server's clock.

### Rules
| Mode | What it does | Ends when |
| ---- | ------------ | --------- |
| `idle` | Stands at home | It notices a player: `chase` |
| `chase` | Goes to its target and faces it within `startDistance` | Close enough, rested and no wall between: `swing`. No target: `return` |
| `swing` | Runs after its target and turns to it, then lunges (see [Swings](#swings)) | After the attack's `recovery`: `chase` or `return` |
| `flinch` | Stands, facing its target | After `flinch.duration`: `chase`, `return` or, if unaware at home, `idle` |
| `return` | Walks home, ignores players and takes no damage | At home, or after `returnTimeout`, when it teleports there: `idle` at full health |
| `defeated` | Falls apart, and disappears after `defeatedVisibleTime` | After `respawnDelay`: a new body at home, `idle` |

- It notices players in a cone in front of it and, closer, on every side. Both need a clear line of sight.
- It goes for the nearest player it notices. It keeps that target, also out of sight, until the player dies or leaves,
  or it is farther than `leashDistance` from home. If the target dies while it notices another player, it goes for that
  one.
- Walls stop noticing, swings and hits alike. The check is `LineOfSight` (see [attack.md](attack.md#rules)).
- A target is in combat mode through the source `enemy:<number>`, one per enemy. It goes off when the enemy gives up, is
  defeated or removed, or the player dies.
- A body that falls off the map or is destroyed counts as defeated, so it respawns.

### Swings
The shared numbers are `swing` in the type's file, each attack's are in `attacks`, and which attacks come in a row are
in `combos`.

1. It picks one of the combos at random and makes its first attack.
2. It raises the sword during `windUp`, then holds it for a random time up to `holdMax`. Meanwhile it runs after its
   target, down to `stopDistance`, so backing away does not get out of reach.
3. It turns after its target until `lockTime` before the hit, and lunges up to `lunge` studs forward in the last
   `lungeTime`. The lunge stops `stopDistance` short of the target, at walls and at ledges.
4. The clip goes on `strikeTime` before the hit. The hit reaches every player in the arc, from where they are then.
   The damage follows `lateWait` later, unless they [dodged in time](dodge.md#late-presses) or
   [blocked or parried](guard.md). A parry ends the swing and staggers the enemy. A defeat or flinch during
   that wait does not take the hit back.
5. It recovers for `recovery`, then waits a random `pause`. In a combo, only the last swing does this; see below.

| Swordsman attack | Wind-up | Damage | Arc each side | Lunge | Can be flinched |
| --- | --- | --- | --- | --- | --- |
| Quick diagonal slash | 0.5 s | 15 | 50 | 8 | yes |
| Wide level sweep | 0.65 s | 15 | 80 | 5 | yes |
| Heavy thrust | 0.85 s | 30 | 30 | 10 | no |

### Combos
`link` after a hit, the next attack of the combo starts, aimed anew. It winds up for `followUp.windUp` instead of its
own time, holds up to `followUp.holdMax` and lunges at most `followUp.lunge`, so the Swordsman's hits come 0.35 to
0.4 s apart. Each swing is dodged, blocked and parried by itself.

- The combo ends early when the target is out of reach (`startDistance` plus `followUp.lunge`), behind a wall or gone.
  The last swing then recovers in full.
- A parry or a flinch ends it too.
- The Swordsman's combos are slash and sweep in twos or a three; the heavy thrust only comes alone.
- A parry needs a new press at least `rearmTime` (0.5 s) after the last, so two hits in a row cannot both be parried
  by pressing twice. Parry the first, which ends the combo, or keep the guard held.

### Flinching
A hit stops the enemy for `flinch.duration` and cancels a light swing whose aim has not locked. A heavy swing, a locked
one and its recovery cannot be flinched. After a flinch ends, no other starts for `flinch.immunity`, so a combo cannot
hold it still. Damage always applies.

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

- **The swing:** `EnemySwingStartedAt` (in `Workspace:GetServerTimeNow()` time, set only while swinging),
  `EnemySwingAttack`, `EnemySwingHold` and `EnemySwingWindUp` on the model. `EnemySwingView` plays the attack's `clip` from them: a swing it
  hears of late starts partway in, so the blade still arrives on time. The server plays no attack clip. Because the clip
  plays on the client's `Animator`, `Animator.AnimationPlayed` and the clip's markers fire there, and `AttackVfx` draws
  the slash and plays the swing sound from `SlashStart` as before (see [attack-vfx.md](attack-vfx.md#enemies)). The
  clips are the player's swings without the legs, so the run or idle moves them.
- **`EnemySwing`:** a number on the model that goes up at the start of every swing, for anything that should not depend
  on the clip. A new body has no value until its first swing.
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
3. Set `combos` to lists of the attacks' numbers, and `swing.followUp`. One attack alone is `{ { 1 } }`.
4. Set each attack's `effect` to the combo attack whose slash and swing sound it should have.

There is no flinch clip yet: set `animations.flinch` once one is published.

## Known limits
- The server sees players slightly in the past, so someone who has just got out can still be hit. That is why the hit
  reaches only 1 stud farther than `startDistance`, and the lunge does the rest.
- The lunge plays the run faster, which does not match the ground exactly.
- A client owns its character's physics, so an exploiter can avoid every hit. This must be fixed before enemies give
  rewards.
- A target that it cannot reach, such as a player on a ledge without a ramp, keeps it standing there, and the player in
  combat, until the player moves or dies.
- Enemies do not avoid each other. They can get in each other's way when they chase the same player.
