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
- **Inventory** (Dec 2026): one pack, `story.inventory` (`scripts/story/inventory.gd`). Every item is defined in
  `scripts/story/items.gd` (DEFS, SLOTS, RECIPES, `blaster_stats`); `story.capsules` / `story.stash` are views of it.
  Saved under `"inv"` (old `"stash"` saves migrate). The screen is `scripts/ui/inventory_screen.gd`
  (I key / touch pack button / chest / bench). Mods change `player.stats()`, which every shot uses. Bandages
  (3 grass fiber; pull grass with E) heal 35, with X = quick use. Unequipping the blaster is allowed only at home with no job running.
  Tests: `--savetest` covers the pack rules, and the storytest drives the pack screen (`_packtest`, shots `f0*`).
- `scripts/story/story.gd` — opening, hub, cutscenes, first Raider encounter (`_first_contact`, `_enc_reveal`,
  `_fight_tips`, `_on_story_raider_down`, `_enc_read_order`, `_enc_aftermath`), checkpoints, save/load.
- `scripts/story/missions.gd` — mission system (`start_story`, `begin_fight`, `_complete` grants rewards once).
- `scripts/story/story_ui.gd` — dialogue, `bark()` subtitles, `show_note()`, letterbox, white flash.
- `scripts/raider.gd` — Raider AI (idle/fight, telegraphed wind-up shots, line of sight, cover flanking,
  unstick, leash; `scripted`, `tutorial`, `force_anim` for story control).
- `scripts/player.gd`, `scripts/touch_controls.gd`, `scripts/hud.gd`, `scripts/ui/loading_screen.gd`.
- `scripts/art/` — procedural models/materials; `models/*.glb` override built-in stand-ins.
- **Design system** (Dec 2026): `docs/ART_DIRECTION.md`. UI tokens live in `scripts/ui/ui_kit.gd` (`K.role()`,
  `K.FS_*` type scale, `K.RARITY`, `K.T_*` motion, `K.panel()`, `K.keycap()`, `K.item_tile()`); lighting grades
  (ADVENTURE / MYSTERY / COZY / TECH) and practical light colors in `scripts/art/moods.gd`. Use tokens, not raw colors.
- **UI language** (Dec 2026 overhaul): see ART_DIRECTION §3, §10–12. Menus are `MenuScreen` pages in two styles
  (`set_style("rail")` for title / pause main, default "panel" with `add_tabs`, `add_section`, help via row meta "help");
  subclasses override `side_card_size()` / `draw_side_card()`. UI sounds: `MenuScreen.ui("hover"|"confirm"|"back"|
  "open"|"close"|"tab"|"error"|"reward")`. Settings (`scripts/settings.gd`) cover graphics / audio (Music + SFX buses) /
  controls / accessibility; nodes in group `settings_listeners` get `apply_settings()`. Prompts take a world position:
  `ui.show_prompt(label, pos)`. The pack has a PROFILE tab (player turntable, vitals, loadout, field record).
- `tools/blender/` — headless Blender 5 build scripts (`kit.py`; use `_fcurves` helper for layered channelbags).
  Facing in Godot: ParentModel yaw = atan2(dx, dz); Ryder/player add PI.
- Locomotion (Dec 2026 pass): one shared gait in `kit.py` (`kit.gait`, `kit.human_locomotion`: heel-toe roll,
  hip sway/twist, shoulder counter-rotation, strafes `_l`/`_r`, backpedal `_back`). Ground speed per clip is
  measured at build (`kit.measure_speeds`) into `models/gait_speeds.json`; `scripts/art/gait.gd` (`Gait.rate`,
  `Gait.directional`) plays clips at actual speed so feet don't skate; `GaitDriver` does it for story-driven models.
- **Don't rebuild whole .glb models**: the build scripts have drifted from the committed meshes. Build to /tmp,
  then graft only the clips you changed: `python3 tools/blender/graft_anims.py models/x.glb /tmp/x.glb models/x.glb clip1,clip2`
  (refuses if the skeleton differs; meshes stay byte-identical). Then add the clips' speeds to `models/gait_speeds.json`.
  Blender here = `pip install bpy==5.3.1` (Python 3.13); run builders with `PYTHONDONTWRITEBYTECODE=1`.
- `tools/sfxgen/` — procedural SFX generators writing to `sfx/`. New sound names must be added to `sfx.gd` NAMES.

## Commands
- After adding assets or new class files: `godot --headless --import`
- Full story playthrough test (prints `STORY OK`):
  `godot --headless -- --storytest=/tmp/stt --freshstory` (add `--touch` for the phone path)
- UI test: `godot --headless -- --uitest --nostory` (add `--touch`). Known pre-existing failure on touch:
  "POWER fires Obsidian Burst".
- Save / New Game / Continue test (prints `SAVETEST DONE, fails=0`; restores your real save after):
  `godot --headless -- --savetest` (also checks the pack rules and that every setting reaches its system)
- Every interface screenshot (loading, title, HUD states, dialogue, results, pause, all settings tabs, controls,
  lab, pack incl. PROFILE, note), prints `UISHOTS DONE`, restores the save:
  `xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 -- --uishots=DIR --hub`
- Everyone walking/running/strafing (animation check): `godot -- --gaitmovie --nostory --write-movie /tmp/gait.avi --fixed-fps 30`
- Screenshot tests need a display: in the cloud use `xvfb-run -a godot --rendering-driver opengl3 ...` (plain
  `--headless` hangs at the first screenshot).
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
