# Grub Shooter — notes for Claude Code

First-person, story-driven Grub-shooting game in **Godot 4.7.2** (GDScript). Original IP inspired by Slugterra.
Repo: `ckh7hfywbn-arch/Grub-Shooter`, branch `main`. Every push to `main` runs CI that builds the
Windows build (`GrubShooter-Windows` artifact) and the browser build on GitHub Pages:
https://ckh7hfywbn-arch.github.io/Grub-Shooter/
Pushes to `claude/**` branches publish a test copy at https://ckh7hfywbn-arch.github.io/Grub-Shooter/preview/
(main link untouched; no Windows zip; both links share one browser save, same site).

## Working with Stewey (the owner)
- Stewey is the **sole story creator**. Ask him story and character questions (a few multiple-choice
  questions) before inventing lore. Character designs get an approval step before going in.
- When he says he's at work or away: **don't ask questions**, make reasonable choices, keep going, report after.
- Visuals should be bright, cool and fun by default (moonlit-blue night, glowing woods).
- Check your own screenshots and videos before showing them; catch anything clearly wrong first.
- **PC (Windows, mouse + keyboard) is the main platform.** Phone/touch must still work.
  Touch players must never see keyboard keys in hints (use `story._ctl(what)` for platform-correct text).
- Hands-on answers: exact steps, short summaries.

## Layout
- `scripts/main.gd` — boot, flags, test runners (`_run_uitest`, `_run_storytest`, `_run_introtest`, `_run_savetest`, movies),
  `respawn_player()`, `apply_title_choice()` (New Game / Continue).
- Save: `user://story.json` via `Story.load_save()` / `save()`. New Game = `Story.erase_save_file()` + `story.reset_progress()`;
  any new saved field must also be reset there. Continue is offered for any valid save; a save from before the
  opening is finished replays the opening with only the look kept (so opening rewards can't be granted twice).
- `scripts/story/story.gd` — opening, hub, cutscenes, first Raider encounter (`_first_contact`, `_enc_reveal`,
  `_fight_tips`, `_on_story_raider_down`, `_enc_read_order`, `_enc_aftermath`), checkpoints, save/load.
- `scripts/story/missions.gd` — mission system (`start_story`, `begin_fight`, `_complete` grants rewards once).
- `scripts/story/story_ui.gd` — dialogue, `bark()` subtitles, `show_note()`, letterbox, white flash.
- `scripts/raider.gd` — Raider AI (idle/fight, telegraphed wind-up shots, line of sight, cover flanking,
  unstick, leash; `scripted`, `tutorial`, `force_anim` for story control).
- `scripts/player.gd`, `scripts/touch_controls.gd`, `scripts/hud.gd`, `scripts/ui/loading_screen.gd`.
- `scripts/art/` — procedural models/materials; `models/*.glb` override built-in stand-ins.
- `tools/blender/` — headless Blender 5 build scripts (`kit.py`; use `_fcurves` helper for layered channelbags).
  Facing in Godot: ParentModel yaw = atan2(dx, dz); Ryder/player add PI.
- `tools/sfxgen/` — procedural SFX generators writing to `sfx/`. New sound names must be added to `sfx.gd` NAMES.

## Commands
- After adding assets or new class files: `godot --headless --import`
- Full story playthrough test (prints `STORY OK`):
  `godot --headless -- --storytest=/tmp/stt --freshstory` (add `--touch` for the phone path)
- UI test: `godot --headless -- --uitest --nostory` (add `--touch`). Known pre-existing failure on touch:
  "POWER fires Obsidian Burst".
- Save / New Game / Continue test (prints `SAVETEST DONE, fails=0`; restores your real save after):
  `godot --headless -- --savetest`
- Intro screenshots: `-- --introtest=DIR --introfrom=N --introto=N`
- Movies: `godot -- --intromovie` / `--hubmovie` / `--debriefmovie` / `--encmovie --hub`
  with `--write-movie /tmp/x.avi --fixed-fps 30`, then `ffmpeg -i /tmp/x.avi -c:v libx264 -preset veryfast out.mp4`.
- Full tests can take several minutes; run them in the background and poll.
- CI status: `gh run list -R ckh7hfywbn-arch/Grub-Shooter -L 2`

## Conventions
- Use explicit types for variables whose type can't be inferred (Godot treats it as a parse error here).
- Rewards must be granted exactly once; story triggers must not be bypassable; Raiders must never get stuck.
- Don't commit `tools/blender/__pycache__`.

## Open items
- The job order's signature is torn on purpose: Stewey will name the boss behind "Crew Four".
- Touch uitest "POWER fires Obsidian Burst" failure (pre-existing).
