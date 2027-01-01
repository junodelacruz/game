# Combat actions

**Owner:** junodelacruz
**Code:** `src/shared/Combat/ActionState.luau`, `src/client/Combat/`
**Config:** `src/shared/Config/Combat.luau`
**Studio tags:** none

## Purpose
One place decides what may interrupt what, and remembers early button presses (issue #112). A new move is a row in
a table instead of a check in every other move.

## How it works
- `ActionState` (shared, with tests): what a character is doing, the cancel rules and the waiting press. It is a plain
  table with the time passed in, with no services or remotes, so it can later run in a Server Authority simulation.
- `CombatActions` (client): holds the local character's state. Attack and dodge register what starts them and send it
  their presses; movement and facing ask it what is going on.

Server checks are unchanged: see the remotes in [attack.md](attack.md#remotes) and [dodge.md](dodge.md#remotes).

### Phases and the cancel table
`cancels` in the config says, for each phase, whether an attack, a dodge or moving may start and cut it short.

| Phase | When | Attack | Dodge | Guard | Move |
| --- | --- | --- | --- | --- | --- |
| `idle` | nothing going on | yes | yes | yes | yes |
| `windup` | a swing before its `hitTime` | no | yes | no | no |
| `strike` | from `hitTime` until `chainAt` (the finisher: `recoverAt`) | no | yes | no | no |
| `recovery` | the rest of the swing | yes | yes | yes | yes |
| `charge` | holding the attack button, see [attack.md](attack.md#charged-slash) | no | yes | yes | no |
| `roll` | the dodge roll | no | no | no | no |
| `guard` | [guarding](guard.md) | yes | yes | no | no |
| `stagger` | a [stun](hit-reactions.md#stun): a broken guard, a full stagger meter or a heavy hit, which first stops what is under way | no | no | no | no |

The released slash is an attack like any other, with its own wind-up, strike and recovery. A guard key held since
before the charge does not give it up; only a new press does.

After an enemy parries a blow, `lockAttack` refuses attacks alone for a moment, whatever the phase.

The table only says what may interrupt. The combo's timing, the gap and stamina of rolls and conditions such as standing on
the ground still apply.

### Early presses
- A press that may not start yet waits `buffer` seconds: `attack` 0.6, long enough to last from the start of a swing
  or a roll to its end, `dodge` 0.55, so a press during a roll rolls again after it, and `guard` 0.2 (a held key
  raises the guard whenever it can anyway).
- Only the latest press is remembered.
- A press is dropped when the character cannot do it at all, such as attacking with the sword sheathed.
- A click during the finisher, a charge, a charged slash or a dash swing is not remembered.

## Adding a move
1. Add its phase to `ActionState.Phase` and a row in `cancels`, and its column if it has a button.
2. Start it through `ActionState` and register its button with `CombatActions`.

## Known limits
- The server does not use the table. It checks attacks and rolls with its own rules.
- Being hit does not interrupt the player yet, apart from a broken guard.
