# Brainstorm (ideas only, nothing here is decided)

## Overview

### Title idea
"In This World"

### The game in one sentence
A top-down, RuneScape-style dungeon crawler with plenty of grinding, where you come of age, become a hero, and rise through dungeons.

## Story and opening
- A story to keep people engaged
- Inspiration: "in this town, you get a sword when you are 18" videos
- A short tutorial, so players do not leave
- After the tutorial, you become some sort of "hero"

### Story idea: stolen color
- You live in a world without color: everything is black and white
- As a child, you were born with a gift: you can see color
- That power was stolen and spread across the world
- Fight through areas and bosses to get each color back
- Each color you unlock returns that color in game and unlocks new powers for each class
- May shape future weapons, armor, clothing and especially VFX

## Classes and luck (RNG)
- Choose a class: swordsman, mage, others
- Lots of randomness
- When you come "of age" at the start, roll for a class or some sort of power
- Stealth class idea: sneak up on enemies and strike before they notice you
- Stealth mage idea: a hybrid of stealth and magic, fighting with a dagger and a wand

## Progression
- Unlock levels
- Get better items
- Go through dungeons
- Lots of grinding

## World, parties and dungeons
- An adventurers guild (maybe)
- Enter a dungeon with friends as a squad
- Idea: move each squad to its own Roblox server, so dungeons work with many players online

## Items
- Potion of healing
- Sword
- Bow
- Staff
- Dagger
- Wand
- Dagger and wand dual wield

## UI
- Interactable map, click to move
- Character customization menu
- On-screen indicator when you are in combat

## Combat (current direction)

### Starting and ending combat
- Players choose to enter combat by entering an area, cave or dungeon; it does not start suddenly
- Proposed: enemies start combat when they notice you
- Animals such as sheep can be fought to collect resources

### Camera and controls
- Entering combat switches from top-down click-to-move to third person with WASD and mouse look
- The camera returns to top-down a few seconds after combat ends
- The character faces the way it moves, and toward the camera when attacking
- Add a camera mode, with a free camera to take pictures.

### Attacks and abilities
- Proposed: attacks are a short arc where the camera faces, with no lock-on
- Basic attack chain of 3 to start (maybe 4), ending in a special finisher
- Attacking again in time continues the chain; it resets after a short pause
- Each swing takes a short step forward with movement locked
- Dash swing: attack after about 2 seconds of running for an area hit, with a cooldown
- More abilities later

### Enemies and hits
- New enemy types of the same kind are added as data
- The server decides hits from each attack's shape, not from the sword model
- Limb hurtboxes grouped as head, body and legs, with different reactions later

## Sword model and animations

### Sword
- Model made from a reference sheet with exploded views (test with Claude Opus 5.6 and Blender)
- Held rigidly in the right hand, rests on the back out of combat
- Instant swap first, draw and sheathe animations later

### Animations
- Now: sword idle, sword run, basic attacks, dash swing
- With enemies: player hit reaction; enemy wind-up, attack, hit and death
- Later: dodge roll, draw and sheathe, strafing

## Smallest version worth playing (proposal to discuss)
- Short opening: the coming-of-age ceremony
- One class (swordsman)
- A small town with a guild desk that gives one quest
- One dungeon with two enemy types and a boss
- Levels and a few weapon upgrades
- Progress saves

## Open questions

### Story and classes
- What is the story's central conflict?
- Is the sword ceremony the moment you choose a class? If everyone gets a sword at 18, how does a mage fit?
- Do you roll a class, a power, or both? Can you reroll, and how?
- Can every roll still finish the game and be fun to play?

### Gameplay loop and economy
- What does the player do every minute: fight, gather, or both?
- What do players spend their earnings on?
- Why do they come back tomorrow?
- What could we sell without making it unfair?
- If rerolls are ever sold for Robux (directly or through bought currency), Roblox's paid random item rules apply, including showing odds

### World and parties
- What is the guild for: quests, dungeon entry, ranks, parties?
- Is a dungeon a separate place or an area of the main map?
- Solo dungeons, group dungeons, or both?
- How do players form a squad?

### Combat
- Can you attack first from top-down, or do only enemies start combat?
- Does fighting a sheep switch to combat view, or can it be done from top-down?
- Do limb hits change damage, or only the reaction?
