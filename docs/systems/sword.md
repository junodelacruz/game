# Sword

**Owner:** junodelacruz
**Code:** `src/server/Sword/`
**Config:** `src/shared/Config/Sword.luau`
**Studio tags:** `SwordTemplate` on the sword MeshPart in `ServerStorage`

## Purpose
Every character carries a sword on its back and can draw it into the right hand. Server side only so far: there is
no key, animation, combat or pickup yet.

## How it works
- `SwordState`: the pure rules, with the tests.
- `SwordService`: clones the template into the character and moves one `Motor6D` between two places.

| Sword is | Body attachment | Sword attachment |
| -------- | --------------- | ---------------- |
| Sheathed | `UpperTorso.BodyBackAttachment` | `SheathAttachment` |
| Drawn | `RightHand.RightGripAttachment` | `GripAttachment` |

The `Motor6D` is the sword's own joint. The character's `AnimationConstraint` joints are not touched.

- `give(player)` gives the current character a sheathed sword. Spawning calls it; a pickup can call it later.
- `setDrawn(player, drawn)` draws or sheathes, with no cooldown. Combat can call it.
- The character attribute `SwordDrawn` says which it is.
- Changing the state and moving the sword are separate (`attach`), so an animation can later time the swap.

### Rules
- No drawing or sheathing when dead, without a sword or in dialogue.
- Entering dialogue sheathes. Leaving it does not draw again.
- A respawned character starts sheathed and not in dialogue.
- Drawing does not depend on combat or noncombat mode.

## Studio setup
Each place needs its own template.

1. Copy the MeshPart inside the `StarterSword` model to `ServerStorage` and tag the copy `SwordTemplate`.
2. Give the copy two attachments. The mesh's blade points along +Y and its origin is not the grip. The grip's
turn keeps the cutting edge down when drawn.

| Attachment | Position | Orientation |
| ---------- | -------- | ----------- |
| `GripAttachment` | `0, -1.32, 0` | `0, -90, 0` |
| `SheathAttachment` | `0, 0, -0.18` | `0, 0, -145` |

The server sets the clone unanchored, massless and non-colliding, and removes its tags, so the template's own
settings do not matter. To change where the sword sits, move the attachments.

## Remotes
In `ReplicatedStorage.SwordRemotes`, created by the server.

| Remote | Direction | Payload | Server checks |
| ------ | --------- | ------- | ------------- |
| `SetDrawn` | client to server | boolean | type; one request per 0.25 s; the rules above |
| `SetInDialogue` | client to server | boolean | type; no cooldown, so it is never lost |

`SetInDialogue` is taken on trust: a client that never sends it can draw while talking. That only affects looks
today. Anything that depends on it later must track dialogue on the server.

## Next
The client must send `SetDrawn` on the draw key and `SetInDialogue` when a conversation starts and ends.
