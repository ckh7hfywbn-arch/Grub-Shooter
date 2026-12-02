# Grub Shooter

First-person Grub-shooting story game, built in Godot 4.7. Plays on Windows PC with mouse and keyboard (and still on iPhone through Xogot).

## Prototype 1: Ryder's woods
- Glowing blue woods, Ryder's scrap-and-log cabin built into a giant mushroom and a rock, and the tunnel cart
- First-person touch controls: left side moves, right side looks, FIRE, JUMP, POWER
- Guppy rides on the blaster. Fire him and he hatches mid-air into his obsidian form, then bursts into purple and black shards
- A Grub Grabber Raider out in the woods, a power meter that fills as Guppy deals damage, and the Obsidian Burst power move

## Playing on PC
- WASD move, mouse look, left click fires Guppy, right click (or Q) Obsidian Burst, Shift sprint, Space jump
- Esc opens the menu: graphics Low / Medium / High (Medium is the default and is made for older cards like a GTX 960), mouse speed, fullscreen, FPS counter (F3)
- Windows build: every push to main builds `GrubShooter-Windows` on GitHub (Actions tab, newest run, Artifacts). Unzip and double-click `GrubShooter.exe`
- Or open the project in Godot 4.7 on the PC and press Play

## Adding the real 3D models
Put .glb files in the `models` folder (or in a `models` folder next to the .exe): `raider.glb`, `player.glb`, `guppy.glb`, `ryder.glb`, `grub_<name>.glb`. The game uses them instead of the built-in stand-ins. The Raider already swaps in; the others hook in as we build their scenes. See `models/README.txt`.
