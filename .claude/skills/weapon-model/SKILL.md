---
name: weapon-model
description: Make or revise a weapon model for this Roblox game (sword, axe, dagger, staff and so on), from a ChatGPT reference sheet to a headless Blender model, preview renders and FBX export. Use when asked to design, model, change, render or export a weapon.
---

# Weapon model

A Python script per weapon builds the mesh from a reference sheet. The user makes the sheet, approves the model and does the Studio import. `assets/sword/` is the finished example.

## Rules
- Model only: no Luau, rigging, animation or Studio changes.
- **Two stops:** wait for the saved reference sheet before modeling, and for approval before export.
- Never commit reference images or `compare.png`, which contains one: the repo is public. `.gitignore` covers `assets/*/reference*.png` and `assets/*/previews/compare*.png`, so use those names.
- Leave approved weapons alone unless asked.
- Commit and push only when asked, on a new branch from an up-to-date `main`.

## Steps
1. **Read** [references/modeling-and-export.md](references/modeling-and-export.md) and `docs/art-style.md`.
2. **Ask** for anything missing: weapon type, name, total length in studs, one or two hands, colors, and the look they want.
3. **Prompt.** Fill in [references/reference-sheet-prompt.md](references/reference-sheet-prompt.md) and give it to the user in a code block, with what to attach. **Stop** until they have saved the sheet as `assets/<weapon>/reference.png`.
4. **Look** at the sheet. Confirm with `git check-ignore` that it is ignored. Give a short breakdown of parts, proportions and colors, and where the views disagree. The front view wins for outline, the side view for thickness. Continue without waiting, unless the sheet is unusable: then suggest a follow-up prompt.
5. **Measure** with `scripts/measure_reference.py`: first the boxes of the drawings, then a trace of the front and side views.
6. **Build.** Write `assets/<weapon>/build_<weapon>.py` on top of `scripts/weapon_kit.py`. Then build, check and render in one go, in Git Bash:
   ```sh
   BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
   "$BLENDER" -b --factory-startup --python-exit-code 1 --python <skill>/scripts/render_previews.py -- assets/<weapon>/build_<weapon>.py
   ```
7. **Look** at every preview yourself, and fix obvious mismatches before showing the user. Report triangles, size, origin, outline overlap, what you fixed and what is still a judgment call. **Stop** for approval. Repeat steps 6 and 7 for each change.
8. **Export** the approved model. It must exit 0:
   ```sh
   "$BLENDER" -b --factory-startup --python-exit-code 1 --python <skill>/scripts/export_fbx.py -- assets/<weapon>/build_<weapon>.py
   ```
   Add a row to `docs/assets.md`.
9. **Hand over** the Studio steps from modeling-and-export.md, with this weapon's size and grip offset filled in.

## Setup
Blender 5.3 (set `BLENDER` if it is not in the default place), and Python with Pillow for measuring.
