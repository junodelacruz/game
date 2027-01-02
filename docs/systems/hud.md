# HUD

**Owner:** junodelacruz
**Code:** `src/client/UI/` (`Hud`, `HudLogic`, `HudPlaceholders`, `Tagged`, `DialogueView`)
**Config:** `src/shared/Config/Hud.luau`
**Studio tags:** `HudHealth`, `HudStamina`, `HudStagger`, `HudDash`, `HudCombat`, `HudFill`, `HudText`, `HudDialogue`,
`HudDialogueTitle`, `HudDialogueBody`, `HudDialoguePrimary`, `HudDialogueSecondary`

## Purpose
Puts the combat state and the dialogue on screen. The code only fills in numbers, words and visibility; all styling is
done in Studio (issue #77). Client only, no remotes: it reads what the client already has.

## Styling a widget
1. Build it in a `ScreenGui` in `StarterGui` (turning `ResetOnSpawn` off is recommended).
2. Tag the outer GuiObject with the widget's tag. Names and layout are free.
3. For a bar, tag the filling element `HudFill` and build it at its **full** size. For words or a number, tag a
   `TextLabel`, `TextButton` or `TextBox` `HudText`. Both are optional and may be on the outer element itself.

A widget with a tagged element hides its placeholder. Several elements may carry the same tag; all are filled.

| Tag | Shown when | Fill | `HudText` | `HudState` |
| --- | ---------- | ---- | --------- | ---------- |
| `HudHealth` | hurt | health | health, rounded up | `full`, `hurt`, `dead`, `none` |
| `HudStamina` | not full | stamina | stamina | `full`, `spent` |
| `HudStagger` | in combat and not empty, or broken | the meter | the meter | `empty`, `filling`, `broken`, `none` |
| `HudDash` | cooling down or ready | cooldown left | `Dash swing 3.0` or `Dash swing ready` | `cooldown`, `ready`, `idle` |
| `HudCombat` | in combat | time left while leaving | `IN COMBAT` or the countdown | `combat`, `leaving`, `out` |

### Attributes
| Attribute | On | Set by | Meaning |
| --------- | -- | ------ | ------- |
| `HudAlways` (boolean) | widget | you | `true` keeps it visible |
| `HudFillAxis` (string) | fill | you | `Y` shrinks the height; anything else the width |
| `ClickThrough` (boolean) | any | you or code | the code sets `true` on everything in a widget except buttons; set `false` to stop clicks |
| `HudShare` (number) | widget | code | 0 to 1, the same as the fill |
| `HudState` (string) | widget | code | the table above, for colors and animations of your own |

The code sets the outer element's `Visible`, the fill's `Size` and the text. Nothing else, so colors, fonts, images,
strokes and gradients are yours. To shrink a fill from another side, change its `AnchorPoint` and `Position`.

## Styling the dialogue box
Tag the box `HudDialogue` and, inside it, `HudDialogueTitle`, `HudDialogueBody` (text elements),
`HudDialoguePrimary` and `HudDialogueSecondary` (a `TextButton`, or an `ImageButton` with a `HudText` element inside).
If the box itself is a button, pressing it advances the conversation. The code sets the box's `Visible`, the texts and
the primary button's `Visible`.

## Placeholders
- Stamina, stagger and dash: plain bars and words built in `HudPlaceholders`, looks in the config.
- Combat: Studio only, as a testing aid. A `HudCombat` element of your own shows in the published game too.
- Health: Roblox's own health bar, which is turned off once a `HudHealth` element exists.
- Dialogue: the box built in `DialogueView`.

## Not wired yet
The talk hint (`TalkHint`) and the camera dot (`Crosshair`) are still built in code. Health bars over targets and the
finisher cue are in the world, not part of the HUD.
