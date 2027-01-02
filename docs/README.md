# Docs index
- WORKFLOW.md: team process, tools, setup, git and Claude practices
- design.md: core loop, progression, monetization, scope
- art-style.md: visual rules and references
- sound-style.md: how sounds are designed, their layers and what to avoid
- decisions.md: dated log of decisions and reasons
- assets.md: source and license of every asset
- systems/: one file per major system; README.md holds the template
  - systems/attack.md: the sword attack, charged slash, dash swing, training dummies and how to add one
  - systems/attack-vfx.md: the visual effects of attacks, their layers and how to tune them
  - systems/combat-actions.md: what may interrupt what in combat, and how early button presses are remembered
  - systems/combat-mode.md: combat and noncombat mode, combat areas and how to add one
  - systems/dodge.md: the dodge roll, its timing, damage-free start and effects
  - systems/guard.md: guarding with the sword and parrying, the stagger meter, their timing and animations
  - systems/knockback.md: how far blows push, what pushes whom and the values
  - systems/hit-reactions.md: the flinch, stagger and parried clips, and when each plays
  - systems/finisher.md: the finisher move, its trigger, camera and impact frames
  - systems/enemy.md: enemies, how they detect, chase and attack, how to place one and add a type
  - systems/npc-dialogue.md: NPC definitions, dialogue states, how to add an NPC, dialogue camera and camera modes
  - systems/outlines.md: ink outlines, the `Outlined` tag, the limit and performance
  - systems/hud.md: the HUD and dialogue box, and the tags a UI element built in Studio needs
  - systems/saving.md: saved progress, its session lock, how to change the data, and setup outside the code
  - systems/server-authority-trial.md: the trial of Server Authority for combat and the recommendation (#113)
  - systems/player-health.md: player max health, and healing outside combat
  - systems/sword.md: carrying, drawing and sheathing the sword, its template and remotes
  - systems/grass.md: mesh grass that sways in the wind and around the player

Skills with step-by-step guides are in `.claude/skills/`: `animation`, `weapon-model` and `vfx`.
