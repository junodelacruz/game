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

- `AttackTurns`: which of the enemies fighting a player may attack (see [Taking turns](#taking-turns)).
- `EnemyState`: what one enemy is doing, its health, target and swing. The other rules come together here.
- `Perception`: could it see a player? `Detection`: how sure is it that somebody is there? `TargetChoice`: which one
  does it go after?
- `EnemySwing`: which attack, when it starts, hits and ends, where it aims and how far it lunges. Its arc is the
  attack's `HitShape`.
- `PathRules`: when a new path is needed. `Route`: following it, and distances along the ground.
- `Footwork`: how it circles, backs off and picks its moment. `EnemyGuard`: its guard. `EnemyDodge`: its dodge. Its stagger meter is `Combat/StaggerMeter`.
- `EnemyMoveView` (client): plays the movement clips by the way each enemy moves.
- `ClipSpeed` (shared): how fast the run and attack clips play, and where in its clip a swing is at any moment.
- `EnemyRegistry` and `EnemyValidator` (shared): the list of types, and the check that their data makes sense.
- `EnemyMover`: walks to a goal, straight or with `PathfindingService`.
- `EnemyBody`: the model: its sword, clips, turning and falling apart.
- `EnemyService`: updates every enemy each `updateInterval` from one `Heartbeat` connection, and a swinging one every
  frame.
- `EnemySwingView` (client): plays each swing's clip from the server's clock.
- `EnemyAlertView` (client): draws the detection meter; what to show is in `EnemyAlertLogic`.

### Rules
| Mode | What it does | Ends when |
| ---- | ------------ | --------- |
| `idle` | Stands at home | It notices a player: `chase` (see [Detection](#detection) for the steps between) |
| `chase` | Goes to its target and faces it within `startDistance` | Close enough, rested and no wall between: `swing`. No target: `return` |
| `swing` | Runs after its target and turns to it, then lunges (see [Swings](#swings)) | After the attack's `recovery`: `chase` or `return` |
| `flinch` | Stands, facing its target | After `flinch.duration`: `chase`, `return` or, if unaware at home, `idle` |
| `return` | Walks home, ignores players and takes no damage | At home, or after `returnTimeout`, when it teleports there: `idle` at full health |
| `defeated` | Falls apart, and disappears after `defeatedVisibleTime` | After `respawnDelay`: a new body at home, `idle` |

- It sees players in a cone in front of it and, closer, on every side. Both need a clear line of sight. Seeing somebody
  takes a moment: see [Detection](#detection).
- It goes for the player who filled its meter. It keeps that target until it loses them, the player dies or leaves,
  or it is farther than `leashDistance` from home. If the target dies while it notices another player, it goes for that
  one.
- Walls stop noticing, swings and hits alike. The check is `LineOfSight` (see [attack.md](attack.md#rules)).
- A target is in combat mode through the source `enemy:<number>`, one per enemy. It goes off when the enemy gives up, is
  defeated or removed, or the player dies.
- A body that falls off the map or is destroyed counts as defeated, so it respawns.

### Detection
Each enemy has one meter from 0 to 1, shared by all players: whoever it senses best fills it. The rules are in
`Detection` and the numbers in `detection` in `Config/Enemy`. **Setting `detection.instant = true` there brings back
noticing at once**, with no meter, noise or searching.

| Sensed | Meter |
| --- | --- |
| Seen | Fills by distance and angle: 2.5 per second right in front, 0.4 at 35 studs, half as fast at the side edge of the cone, 0.5 behind it within `closeRange` |
| Heard moving (8 studs per second or more, within 18 studs) | Fills 0.35 per second, up to 0.8 |
| Heard fighting (a swing or a roll within 40 studs) | Jumps to 0.7 |
| Nothing | Drains 0.25 per second |

Walls stop sight but not sound. Sound alone never fills it, so only sight or a hit finds a player.

| State | Mode | What it does | Ends when |
| --- | --- | --- | --- |
| Unaware | `idle` | Stands at home | The meter passes `suspiciousAt` (0.25) |
| Suspicious | `suspicious` | Stands and turns to what it noticed | `investigateAt` (0.6): investigating. Meter empty: `idle` |
| Investigating | `investigate` | Goes where it last saw or heard somebody and looks around | `lookTime` after it got there, or `timeout`: `return` |
| Alerted | `chase`, `swing`, `flinch` | Fights, as in the table above | `loseTime` (4 s) without seeing or hearing its target: searching |
| Searching | `search` | Goes where it last saw them and looks around; they stay in combat mode | Meter full: alerted. Otherwise `lookTime` or `timeout`: `return` |

- While it investigates or searches, the meter does not drain below `suspiciousAt`, so finding them again is quicker.
- An alerted enemy that cannot see its target runs to where it last saw or heard them, not to where they are.
- A hit tells it where the attacker is, and it is alerted at once.
- Walking home after investigating or searching, it still notices players and can be hurt. After giving up at the leash
  it does neither, as before.
- Clients read `EnemyDetection` (the meter) and `EnemyAwareness` (the state) from the model. `EnemyAlertView` draws a
  bar with `?` over the enemy, and `!` for a moment once it is alerted. Its sizes and colours are in
  `Config/EnemyAlert`.

Still to do in issue #117: crouching, marked cover and tall grass, a stealth strike, night and light, animations for
looking around, and enemies calling each other (a swing's noise already draws nearby ones).

### Swings
The shared numbers are `swing` in the type's file, each attack's are in `attacks`, and which attacks come in a row are
in `combos`.

1. It picks one of the combos at random and makes its first attack. The swing starts `swing.lead` (0.1 s) after that, so
   that a client hearing of it late still shows the whole wind-up.
2. It raises the sword during `windUp`, then holds it for a random time up to `holdMax`. Meanwhile it runs after its
   target, down to `stopDistance`, so backing away does not get out of reach.
3. It turns after its target until `lockTime` before the hit, and lunges up to `lunge` studs forward from
   `lungeTime` to `lungeSettle` before the hit, so that the body has also arrived on screens that see it late. The lunge stops `stopDistance` short of the target, at walls and at ledges.
4. The clip goes on `strikeTime` before the hit. The hit reaches every player in the arc, from where they are then.
   The damage follows as soon as [their press can have arrived](dodge.md#late-presses), unless they [dodged in time](dodge.md#late-presses) or
   [blocked or parried](guard.md). A parry ends the swing and leaves the enemy open, without stunning it. A defeat or flinch during
   that wait does not take the hit back.
5. It recovers for `recovery`, then waits a random `pause`. In a combo, only the last swing does this; see
   [combos](#combos) and [the opening](#the-opening-after-an-attack).

| Swordsman attack | Wind-up | Damage | Arc each side | Lunge | Can be flinched |
| --- | --- | --- | --- | --- | --- |
| Quick diagonal slash | 0.5 s | 15 | 50 | 8 | yes |
| Wide level sweep | 0.65 s | 15 | 80 | 5 | yes |
| Heavy thrust | 0.85 s | 30 | 30 | 10 | no |

### Varied attacks
The type's `variedCombos` take the place of `combos` while `variedAttacks` in `Config/Enemy` is true (issue #154).
**Set it to false to go back to the three attacks above.** Which answer works is in `AttackKinds` (shared, with tests),
and the server applies it.

| Added attack | Warning (lead + wind-up + hold) | Damage | Lunge | Answer |
| --- | --- | --- | --- | --- |
| Fast cut | 0.5 to 0.55 s | 10 | 8 | dodge, block or parry |
| Delayed cut | 1.2 to 1.3 s | 20 | 8 | dodge, block or parry; an early dodge or parry misses |
| Red sweep (`unblockable`) | 1.0 to 1.1 s | 25 | 10 | dodge (or get out of reach); a guard or parry does nothing |
| Blue thrust (`undodgeable`) | 0.75 to 0.8 s | 20 | 12 | block or parry; a roll does not avoid it |

- The three older attacks warn 0.6 to 0.95 s, 0.75 to 1.1 s and 0.95 to 1.3 s. Each single attack is one choice of the list, beside the [combos](#combos).
- The two special kinds cannot be flinched. Their warning is drawn by `TellView` (`tell` in `Config/AttackVfx`): a
  coloured cross on the sword tip and a ring that closes onto it as the blade arrives. Red with slanted arms: dodge.
  Blue with upright arms: guard. It is read from the attack's `kind`, so nothing extra is sent.
- The blue thrust turns after its target until 0.14 s before the hit, ignores the roll's damage-free time, and also
  reaches a player up to 18 studs away who began a roll at most 0.8 s before the blade, with no wall between.
- So that such a hit comes from the enemy, it dashes after that player from the start of the lunge until their damage
  shows (`catchFollow`, 0.21 s after the blade), turning after them past its lock, and stays `stopDistance` away. Walls
  and ledges still stop it. It only dashes after its target: another player it catches is hit where they are.
- `hitTime` is the clip's hit frame, which only sets how fast the client plays it; when the server hits is `lead`,
  `windUp` and the hold.

Every attack has two clips of its own, keyed in `assets/animation/swordsman`, with `SlashStart` 3 frames before the hit
in `clip`. `clip` moves the upper body and `legs` the hips and legs (issue #216).

| Attack | `clip` id | `legs` id | Hit frame (30 fps) | Raised pose |
| --- | --- | --- | --- | --- |
| Quick slash | `84034720817965` | `140434253589871` | 15 | sword arm high and back, chest turned away |
| Wide sweep | `108678814104359` | `114190941617113` | 20 | blade level, far out to the side |
| Heavy thrust | `130294593163621` | `78009952407326` | 26 | both hands on the hilt, drawn back |
| Fast cut | `110811878747918` | `140326538310981` | 12 | blade upright beside the head |
| Delayed cut | `133810905351996` | `138584555346722` | 33 | arm straight up, creeping back |
| Red sweep | `113748390488864` | `120185099730668` | 27 | low, blade out to the side |
| Blue thrust | `116447788684086` | `128252445597962` | 20 | hilt drawn back at chest height |

`legs` is apart because the Swordsman often still runs at its target during the wind-up, and planted feet would skate.
`EnemySwingView` shows it once the body is slower than `legsSpeed` (`clips` in `Config/Enemy`), and always from
`lungeTime` before the hit. The rule is `ClipSpeed.legsShow`. Until then the run or idle moves the legs.

### Combos
An enemy type can chain attacks in `combos` and `variedCombos` (issue #161). The Swordsman sometimes does: 4 of its 11
choices with varied attacks, 2 of 6 without. **Set `comboAttacks` in `Config/Enemy` to false for single swings only.**
`link` after a hit the next attack starts, aimed anew. It winds up for `followUp.windUp` instead of its own time, holds
up to `followUp.holdMax` and lunges at most `followUp.lunge`. Each swing is dodged, blocked and parried by itself.

| Combo | Varied attacks on | Off |
| --- | --- | --- |
| quick slash, sweep | yes | yes |
| sweep, quick slash | yes | yes |
| fast cut, sweep | yes | |
| quick slash, sweep, thrust | yes | |

- Hits come 0.7 to 0.75 s apart, each with 0.5 s of warning. That is more than `rearmTime`, so both can be parried, and
  room for one hit of the player's in between, not two.
- Follow-ups are normal attacks: a red or blue one could come before the player can answer it another way.
- A follow-up cannot be flinched. The first swing can, before its aim locks, as a single one.
- The combo ends early when the target is out of reach (`startDistance` plus `followUp.lunge`), behind a wall or gone.
  The last swing then recovers in full.
- A parry ends it too.

### The opening after an attack
Short, so that the player gets one hit, or two (issue #161):

- `recovery` and `pause` are short.
- Hit in its recovery, or up to `counter.window` (1.5 s) after its swing is over, it is not flinched and answers with a
  counter: the quick slash, wound up in `counter.windUp` (0.5 s of warning with the lead) with no hold, as soon as it
  can. A first player hit is free; a second one trades.
- A parry earns its whole recovery: no counter comes out of it.
- **`counterAttacks = false` in `Config/Enemy`** takes away the counter and the no-flinch time with it.

### Flinching
A hit stops the enemy for `flinch.duration` and cancels a light swing whose aim has not locked. A heavy swing, a locked
one and its recovery, a follow-up, a counter and the time after its swing ([the opening](#the-opening-after-an-attack))
cannot be flinched. After a flinch ends, no other starts for `flinch.immunity`, so a combo cannot
hold it still. Damage always applies. What it looks like is in [hit reactions](hit-reactions.md).

### Footwork
While it fights, an enemy with `footwork` in its type's file does not walk straight in (issue #164). **Set `footwork`
in `Config/Enemy` to false for the old behaviour.** The rules are in `Footwork`.

- Within `engageRange` (16 studs) and with a clear view it circles its target at `radius` (8), facing them, at half its
  speed. It changes direction every 1 to 2.5 s, and at once at a wall or a ledge. The way it moves turns gradually
  (`acceleration`). Farther away it runs after them as before.
- After its own swing it backs off to `retreatRadius` (11) for 1.1 s.
- Once its pause is over it waits for an opening, at most `patience` (1.5 to 3.5 s), then goes in anyway, so a fight
  cannot stall. Openings, from what the server sees:

| Opening | When |
| --- | --- |
| Recovery | the target swung 0.3 to 0.9 s ago |
| Roll | the target's latest roll began 0.3 to 1 s ago: it is ending |
| Held guard | up for `heldGuard` (0.6 s) or longer; it answers with `guardPunish` (heavy thrust or red sweep) |
| Stagger | the target is staggered |

- A counter, and the answer to its own block or parry, do not wait.

**Stare-offs.** A third of the waits (`stareChance` 0.35) are one instead: it circles 0.4 to 1.2 s, then stands behind
its guard facing its target and waits 1.2 to 2.5 s. It reacts to what the target does:

| The target | It |
| --- | --- |
| Swings at it | blocks, or with `stareParryChance` (30%) parries, and answers 0.6 s later |
| Swings short, rolls, holds a guard | goes in (the openings above) |
| Comes within `stareBreakRange` (5.5) | goes in |
| Does nothing | goes in when the time is up |
| Leaves `engageRange` | runs after them and drops it |

### Taking turns
Only one enemy at a time presses the attack on a player (issue #226). **Set `takeTurns` in `Config/Enemy` to false to
let them all attack at once.** The rules are in `AttackTurns`; only the server decides.

- A turn is 2 or 3 attacks (`turns.attacks`), a combo counting as one. Then the enemy that has waited longest takes
  over, once the last swing is over.
- The turn passes at once when its holder is stunned, defeated or loses the player. No new one starts while a swing is
  still on its way.
- It also passes after `turns.timeout` (8 s) without an attack, and from an enemy farther than `turns.nearRange` to one
  within it.
- The others circle at `footwork.waitRadius` (12), start no swings and have no stare-offs. They still guard, parry and
  roll.
- A waiting enemy that is hit in its opening, or parries the player, takes the next turn for one counter attack, unless
  the holder is mid-swing. Then the counter is dropped.
- Each player has their own order. With one enemy nothing changes.

### Its clips
Enemies stand and move as a player with the sword drawn does (issues #78 and #164): every client plays the sword idle,
and the sword movement graph (forward, back, strafes) from the way the body moves against the way it faces. Nothing is
sent for it. **Set `swordMovement` in `Config/Enemy` to false for the server's plain run.**

### Its guard
An enemy with `guard` in its type's file blocks and parries (issue #165). **Set `enemyGuard` in `Config/Enemy` to false
for none.** The rules are in `EnemyGuard`; only the server decides.

- When its target begins a swing within 11 studs, in front of it, and it does not [roll](#its-dodge), it parries or
  blocks it: of all swings, 12% parried and 38% blocked (issue #203). The guard is up 0.12 s later for 0.9 s and has no
  cooldown; a further swing keeps it up. It stands still behind it.
- It cannot guard while it swings, for 0.4 s after its swing's recovery (the player's turn), when it owes a counter, or
  from behind: a blow from more than 70 degrees off its facing goes through.
- A block takes no health and fills the stagger meter. Its answer comes as soon as the guard is down.
- A parry (only the first blow, within 0.2 s of the guard going up) stops the player attacking for 0.8 s
  ([guard.md](guard.md#parried-by-an-enemy)) and the counter swing follows, which they can still roll or guard.
- Clients show the player's guard clips on it, and the sparks and sound of a blocked or parried blow.

### Its dodge
An enemy with `dodge` in its type's file rolls away from some swings (issue #180), also the dash swing and the
charged slash. **Set `enemyDodge` in `Config/Enemy` to false for none.** The rules are in `EnemyDodge`; only the server
decides.

- When its target begins a swing within 16 studs, in front of it, it rolls 50% of the time, instead of raising its
  guard (issue #203). One draw per swing decides between the two. The roll starts 0.1 s later, lasts 0.5 s and covers
  9 studs to a side, or back. A swing begun during a roll gets no new answer. A swing it should roll from but cannot,
  it blocks.
- No blow reaches it in the first 0.3 s of the roll, so the second hit of a dash or charged swing can still land. A hit
  before the roll begins stops it.
- No dodge while it swings, flinches, is stunned or recovers (after a parry or a full charged slash), owes a counter,
  has its guard broken, or for 0.4 s after its own swing. A raised guard comes down for the roll.
- It takes the first way with no wall and with ground to land on, and stops at a wall or ledge that turns up on the
  way. With no way clear it stays.
- Afterwards it comes straight back to attack. It uses the player's roll clip, and `RollVfx` gives it the same dust and
  sound.

### Its stagger meter
From `stagger` in its type's file (issue #175), with the rules of the [player's](guard.md#stagger-meter). It works with
`enemyGuard` off too.

- Starts empty. A hit taken and a blocked hit each add 1.5 per point of damage, so the fourth hit of a combo fills it.
  Drains 20 per second from 2 s after the latest blow.
- Its blow parried adds 45. A full charged slash adds 90 instead of its damage, does not stun and, outside a swing,
  leaves it 1.1 s unable to attack or guard.
- Full, it is stunned for 2 s and the meter empties, **also out of a swing**, which is then gone. If a blocked blow
  filled it, that blow is still stopped and it cannot guard for 5 s (`guard.breakCooldown`).
- Within the stun immunity it stops just short of full, and the first hit afterwards stuns.
- A thin bar under its health bar fills with the meter (`EnemyStaggerMeter` on the model, 0 to 1).

### Breaking the player's guard
The heavy thrust has `breaksGuard`: **blocked, it breaks the player's guard** ([stagger meter](guard.md#stagger-meter)). A parry or
a roll answers it. An amber cross on the sword tip warns of it. `guardPunish` also lists the red sweep, which goes
through any guard. **Set `guardBreaks` in `Config/Enemy` to false** to make the thrust an ordinary attack.

### Health
The state holds the health (the swordsman 200, twice a player's). The body shows it as a [damage target](attack.md#damage-targets), and its Humanoid stays at
full health until the defeat. Players lose `Humanoid.Health`, so their death is Roblox's normal one.

On defeat the root part is anchored where it is until the body disappears, because clients show the last damage number
and play the last hit sound there.

### Walking
It walks straight when no wall is in the way and there is ground for the next `groundAhead` studs. Otherwise it follows
a path, computed at most every `minInterval`, and only when the goal has moved, or the last path is blocked or used up.
Without a path it stands still and tries again. The server owns its physics, so players cannot move it from their side.

## What clients can use
There are no remotes. All of this replicates by itself:

- **Detection:** `EnemyDetection` and `EnemyAwareness` (see [Detection](#detection)).
- **The swing:** `EnemySwingStartedAt` (in `Workspace:GetServerTimeNow()` time, set only while swinging),
  `EnemySwingAttack`, `EnemySwingHold` and `EnemySwingWindUp` on the model. `EnemySwingView` plays the attack's `clip` from them: a swing it
  hears of late starts partway in, so the blade still arrives on time. The server plays no attack clip. Because the clip
  plays on the client's `Animator`, `Animator.AnimationPlayed` and the clip's markers fire there, and `AttackVfx` draws
  the slash and plays the swing sound from `SlashStart` as before (see [attack-vfx.md](attack-vfx.md#enemies)). The
  attack's `legs` clip plays beside it (see [varied attacks](#varied-attacks)).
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
3. Set `combos` to lists of the attacks' numbers, `swing.followUp` and, if it should counter, `swing.counter`. One
   attack alone is `{ { 1 } }`.
4. Set each attack's `effect` to the combo attack whose slash and swing sound it should have.

Every type uses the same [hit reaction](hit-reactions.md) clips, which need the player's rig.

## Known limits
- A player is put in combat mode only once an enemy is alerted, and can only attack in combat mode. So outside a
  combat area an unaware enemy cannot be attacked first. The stealth strike has to solve this.
- The server sees players slightly in the past, so someone who has just got out can still be hit. That is why the hit
  reaches only 1 stud farther than `startDistance`, and the lunge does the rest.
- The lunge plays the run faster, which does not match the ground exactly.
- A client owns its character's physics, so an exploiter can avoid every hit. This must be fixed before enemies give
  rewards.
- A target that it cannot reach, such as a player on a ledge without a ramp, keeps it standing there, and the player in
  combat, until the player moves or dies.
- Enemies do not avoid each other. They can get in each other's way when they chase the same player, and two that
  circle can overlap.

## Death
With a clip in `Config/Death`, a defeated enemy staggers, drops to its knees, falls and lies until the respawn
(`EnemyBody.die`); the player does the same from `client/Combat/DeathView`, and the server keeps the character's joints
whole for it. Roblox switches an avatar's joints off at death anyway, so `KeepJoints` holds them on, and
`Players.RespawnTime` is raised to cover the clip and `linger`. The clip is the ending of the finisher's, so both deaths look alike (issue #194). While `clip` is `""`,
Roblox's normal death happens and the body falls apart. The clip is `assets/animation/finisher/death.py`.
