# Sword

**Owner:** junodelacruz
**Code:** `src/server/Sword/`, `src/client/Sword/`
**Config:** `src/shared/Config/Sword.luau`
**Studio tags:** `SwordTemplate` on the sword MeshPart in `ServerStorage`

## Purpose
Every character carries a sword on its back and can draw it into the right hand with the draw key. Drawing and
sheathing are animated (see [character.md](character.md#sword-idle-and-run)). [Attacking](attack.md) needs it in
the hand. There is no pickup or touch button. With it drawn, standing and running have their
own animations (see [character.md](character.md#sword-idle-and-run)).

## How it works
- `SwordState`: the pure rules, with the tests.
- `SwordBuilder`: clones the template and joins it to a body with one `Motor6D`, named `SwordJoint`. Players and
  [enemies](enemy.md) share it.
- `SwordService`: gives each player's character a sword and moves it between two places.
- `SwordInput` (client): the draw key, and telling the server when a conversation starts and ends.
- `SwordInputLogic` (client): the pure decision for the draw key, with the tests.

| Sword is | Body attachment | Sword attachment |
| -------- | --------------- | ---------------- |
| Sheathed | `UpperTorso.BodyBackAttachment` | `SheathAttachment` |
| Drawn | `RightHand.RightGripAttachment` | `GripAttachment` |

The `Motor6D` is the sword's own joint. The character's `AnimationConstraint` joints are not touched.

- `give(player)` gives the current character a sheathed sword. Spawning calls it; a pickup can call it later.
- `setDrawn(player, drawn)` draws or sheathes, with no cooldown or clip lock. Combat can call it.
- The character attribute `SwordDrawn` says which was asked for. It changes at once.
- The character attribute `SwordInHand` says where the sword is. It changes at the swap time.
- `isReady(player)` is true while the living character holds the sword and is not putting it away.

### Swap timing
The sword moves at the clip's swap time, not when `SwordDrawn` changes. Each carry style in the config (`styles`)
has a draw and a sheathe clip with an `id`, a `length` and a `swapTime`; a weapon carried the same way reuses them.

| Clip (`back`) | Length | Swap time |
| ------------- | ------ | --------- |
| draw | 0.6 s | 7/30 s |
| sheathe | 25/30 s | 14/30 s |

- The draw key is ignored until the clip ends.
- A newer change, death, respawn or leaving cancels a pending swap.
- Entering dialogue after the draw's swap sheathes normally. Before it, the sword has not left the back, so the
  draw is only cancelled, and the client stops the draw clip.

### Rules
- No drawing or sheathing when dead, without a sword or in dialogue.
- Entering dialogue sheathes, even during a clip. Leaving it does not draw again.
- A respawned character starts sheathed and not in dialogue.
- Drawing does not depend on combat or noncombat mode.

### Draw key
`drawKey` in the config (R), bound with the Input Action System. It sends `SetDrawn` with the opposite of the
character's `SwordDrawn`. Nothing is sent while typing, in a conversation or before the character has a sword. A
conversation is from `NpcInteraction.started` to `ended`, so the key still works while the question is open.

## Studio setup
Each place needs its own template.

1. Copy the MeshPart inside the `StarterSword` model to `ServerStorage` and tag the copy `SwordTemplate`.
2. Give the copy two attachments. The mesh's blade points along +Y and its origin is not the grip. The grip's
turn keeps the cutting edge down when drawn.

| Attachment | Position | Orientation |
| ---------- | -------- | ----------- |
| `GripAttachment` | `0, -1.32, 0` | `18, -92, 27` |
| `SheathAttachment` | `0, 0, -0.18` | `0, 0, -145` |

The server sets the clone unanchored, massless and non-colliding, and removes its tags, so the template's own
settings do not matter. To change where the sword sits, move the attachments.

## Remotes
In `ReplicatedStorage.SwordRemotes`, created by the server.

| Remote | Direction | Payload | Server checks |
| ------ | --------- | ------- | ------------- |
| `SetDrawn` | client to server | boolean | type; one request per 0.25 s; the rules above |
| `SetInDialogue` | client to server | boolean | type; no cooldown, so it is never lost |

`SetInDialogue` is taken on trust: a client that never sends it can draw while talking. Such a client could attack while
talking, but attacks only hit training dummies and enemies, and a conversation grants nothing. Anything where this would matter for
fairness must track dialogue on the server.

## Known issues
Seen in a playtest, to fix with the draw and carry animations:

- Running with the sword sheathed, the lower blade sinks into the hips and legs. Standing still looks clean.
- Standing with the sword drawn, the end of the handle is close to the hip and can touch it.
