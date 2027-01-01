# Guard and parry

**Owner:** junodelacruz
**Code:** `src/client/Guard/`, `src/server/Guard/`, `src/shared/Guard/`, `src/client/Vfx/GuardVfx.luau`
**Config:** `src/shared/Config/Guard.luau`
**Studio tags:** none

## Purpose
Holding F raises the sword into a guard that blocks enemy swings. Pressing it just before the blade arrives parries
the swing and leaves the enemy open (issue #86).

## How it works
- `GuardRules` (shared, with tests): when the guard was up, and whether a hit is parried, blocked or goes through.
- `StaggerMeter` (server, in `server/Combat`, with tests): the stagger meter, and when it stuns.
- `GuardService` (server): takes requests, checks them, judges hits and owns the player's meter. `Stagger` (server) says who is
  staggered, so attacks and rolls can be refused.
- `StaggerBar` (client): the temporary bar, until the HUD (#77).
- `GuardPredict` (client): shows a block or parry of your own as the blade arrives, without waiting for the server.
- `GuardInput` (client): the key and telling the server. `GuardLogic` (with tests) says when the guard may be up.
- `GuardAnimation` (client): the clips. `GuardVfx` (client): the effects, sound, shake and screen warp of a blocked or parried hit and of a stun.
  `GuardSparkView` (client) draws the sparks, with their shapes over time in `GuardShape` (with tests).

### Rules
- It needs combat mode, the sword in the hand, a living character on the ground and not typing.
- The guard covers `halfAngle` each side of the way the character faces, which follows the camera.
- A guarding character stands still. It can attack or dodge at once; a key still held raises the guard again after.
- The client raises the guard at once and does not ask again, so the server remembers a raise that arrives during a
  swing's tail and applies it when the swing is free, if the key is still down (`GuardQueue`). The parry window counts
  from the press.
- A new press gives up a [charge](attack.md#charged-slash); a key held from before does not.
- It can cut a swing's recovery short, not its wind-up or strike. See the [cancel table](combat-actions.md).
- A blocked hit does no damage, also from the heavy thrust. An enemy's red (unblockable) attack goes through a block or
  a parry: see [varied attacks](enemy.md#varied-attacks).
- A hit within `parryWindow` of the press is parried: no damage, and the enemy loses its swing and stands helpless for
  `parryRecovery` (1.1 s), also out of a heavy attack. It is not a stun: it cannot attack or guard, and its
  [stagger meter](#stagger-meter) fills. Player hits during that do not shorten it.
- A press sooner than `rearmTime` after the last one cannot parry, so mashing does not work. Nor can a guard that a
  held key raised again by itself.
- A tap keeps the guard up for `minHold`.

### Stagger meter
The server keeps a meter of `stagger.max` (100) for each player (issue #175). It starts empty; full, the character is
stunned and it empties. The rules are in `server/Combat/StaggerMeter`, which enemies use too.

| What | Effect |
| --- | --- |
| Taking a hit | +`hitCost` (1.2) per point of damage: a slash 18, the heavy thrust 36 |
| Blocking | +`blockCost` (1) per point of damage: a slash 15, the heavy thrust 30 |
| Parrying | -`parryRelief` (25), and no cost |
| An enemy parries your blow | +`parriedFill` (45) |
| Holding the guard | nothing |
| Left alone | -`drain` (30) per second, from `drainDelay` (1 s) after the latest blow |

- **Full:** a stun of `stunTime` (2 s), unable to move, attack, roll or talk. A swing, charge or roll under way is
  stopped, its hit does not land and the combo starts over.
- **Guard break:** when a blocked blow fills it, that blow is still blocked and the character also cannot guard until
  `breakCooldown` (3 s) after.
- **Immunity:** during a stun and for `immunity` (2 s, `Config/Stun`) after one, the meter stops just short of full, so
  the first blow afterwards stuns. Stuns do not chain and no filled meter is lost.
- A bar above the dash label shows the meter while it is not empty, and turns red while the guard is broken.

Blocking an enemy's guard breaking attack (the heavy thrust, amber warning) breaks the guard at once, whatever the
meter holds and also within the immunity; see [enemy.md](enemy.md#breaking-the-players-guard).

### Parried by an enemy
An enemy can [parry](enemy.md#its-guard) the player. Their swing under way does not land, the combo starts over and
they cannot attack for `enemyParry.recovery` (0.8 s). It is not a stun: moving, rolling and guarding stay open, and
any of those cuts the `parried` clip of [hit reactions](hit-reactions.md). Their stagger meter fills by `parriedFill`
(45); only if that fills it are they stunned. The server sets the player attribute `ParriedAt`.

### Late presses
Guard presses use the same wait as [dodges](dodge.md#late-presses): the client sends the time of the press, the server
counts it from then, never more than `lateWait` before it arrived, and judges each hit after the player's ping plus
`lateMargin`, at most `lateWait`.

### Timing
Times from the moment the blade arrives on your screen, which is the server's hit time (`EnemySwingView` plays the clip
from the server's clock). The attacks' contact frame is 9 of 30 fps (the thrust 11).

| What | When |
| --- | --- |
| Parry: a new press | from `parryWindow` (0.2 s) before to `parryLate` (0.06 s) after |
| Block: the guard up | at the blade; a press after it only counts if it can parry |
| Your own flash, sound and shake | at the blade, or at a late press (predicted by `GuardPredict`) |
| Server judges | ping + `lateMargin` after, at most `lateWait`; a blow not yet answered waits `parryLate` more (0.12 to 0.21 s) |
| Damage, the enemy's stagger, others' view | when the server has judged, plus the trip back |

A late press must still reach the server within that wait: every press in the window counts unless it is held up more
than `lateMargin` beyond the measured ping, or the one-way delay is over 0.15 s. The prediction can be wrong where the server refused the guard or the enemy was not quite in reach; the damage
then shows that it went through.

### Animations
One-handed clips (issues #150 and #216, keys in `assets/animation/guard`), ids in `clips` in the config. Every one keys the whole body and the sword.

| Clip | Length | When it plays |
| --- | --- | --- |
| `guard_raise` | 0.2 s | The guard goes up; the sword is up by 0.13 s |
| `guard_hold` | 1.6 s, loops | While it is up, under the raise from the start |
| `block_hit` | 0.3 s | As your screen shows a blocked blow |
| `parry` | 0.53 s | As your screen shows a parried blow |
| `guard_break` | 2 s | The guard breaks; as long as the stun, and stretched if that changes |

- There is no version over the run: a guarding or staggered character stands still. If guarding ever allows moving,
  the clips need upper-body versions.
- A block or parry clip plays on after a tap lowers the guard. Moving, attacking or rolling cuts it.
- Other players see them through Roblox's animation replication. Only the character's own client starts them.

## Remotes
In `ReplicatedStorage.GuardRemotes`, created by the server.

| Remote | Direction | Payload | Server checks |
| ------ | --------- | ------- | ------------- |
| `Guard` | client to server | raised (boolean), time of the press or release, whether it is a new press | finite time, clamped to the last `lateWait`; to raise: combat mode, alive, sword in hand, not rolling; mid-swing it waits |
| `GuardResult` | server to all | defender (a player's or an enemy's character), attacker's root part, `"block"`, `"parry"` or `"broken"` (no attacker) | none |

The meter reaches its owner as the player attribute `StaggerMeter`, and a guard break as `GuardBrokenAt` (server clock).

## Shake and screen warp

The camera's angle and mode do not change; these are added to the picture and end at zero (issue #195). The shake is
`named` in `Config/CameraShake`, the warp is `Config/ScreenPunch`: a kick of the field of view that wobbles, a blur,
less color and more contrast, never more or less brightness, so nothing flashes. `Camera/ScreenPunch` shows both,
`ScreenPunchShape` (with tests) is the warp over time. A new one replaces the last.

| Name | When, on whose screen | Feel |
| --- | --- | --- |
| `block` | Your guard blocks a blow | Small, short, no blur |
| `parry` | You parry, or an enemy parries you | Stronger shake, the picture pushes in and wobbles, blur |
| `stagger` | You are stunned or your guard breaks, or your blow stuns or breaks an enemy | The picture swells and blurs, most color gone |
| `finisher`, `finisherPull` | Your own [finisher](finisher.md): the stab, then the pull | The heaviest |

With reduced motion on the device there is no shake, field of view change, blur or contrast: only less color.

## Sparks and sounds

Sparks fly from the place on the defender's blade nearest the attacker (issue #162). Values are in
`src/shared/Config/GuardVfx.luau`, one set for `block` and one for `parry`. A broken guard keeps the attack's hit flash.

| Layer | Block | Parry |
| --- | --- | --- |
| Core | Small star, 3 frames | Large star, 5 frames |
| Form and motion | 14 sparks | 30 faster and longer sparks, and a broken ring |
| Debris | 5 gold embers that fall | 10 embers |
| Dark backdrop | A wider black copy behind every line | The same |
| Contact | Sparks bounce once on the ground | The same |
| Tail | Each spark breaks in two and thins to nothing | The same |
| Light | Weak, warm | Brighter and wider |

The sounds are `block2` and `parry3`, built from CC0 steel recordings by
`assets/sounds/guard/build_guard_sounds.py`, approved by ear and set in `blocks` and `parries` in
`src/shared/Config/AttackSound.luau`. With no id there, an attack's hit sound plays instead.

## Known limits
- The server takes the client's word that a press is new. An exploiter could time presses with a script, but cannot
  parry more often than `rearmTime` allows.
- Touch and gamepad players cannot guard yet.
