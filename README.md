# NIGHTLINE PURSUIT — playable Windows prototype

A free Godot 4.3 night-highway motorcycle game prototype. The Windows build is produced automatically by GitHub Actions.

## Included
- Procedural divided night highway, lane markings, roadside forest and street lighting
- Imported 3D motorcycle model for the player
- Imported 3D car models used by highway traffic
- First-person and chase camera toggle
- Keyboard motorcycle controls and basic police pursuit prototype
- Speed, gear, distance and pursuit HUD
- Godot Compatibility renderer for broader hardware support

## Controls
- W / Up Arrow: accelerate
- S / Down Arrow: brake
- A / Left Arrow: steer left
- D / Right Arrow: steer right
- C: switch camera

## Build and download
Open the repository Actions tab, select the latest successful Build Windows EXE run, and download the NightlinePursuit-Windows artifact. Extract the ZIP and launch NightlinePursuit.exe.

Vehicle GLB files are downloaded from the public Hugging Face dataset during the build, then imported into the Godot project before export. This keeps large binary assets out of the GitHub source repository.

## Current status and limitations
This is still an early playable prototype, not a finished simulator. Vehicle models are fitted automatically to prototype dimensions; their orientation, materials and collision alignment should be visually checked in-game. Motorcycle physics, traffic behaviour, road geometry and police AI remain prototype-level. It has not yet been play-tested on a range of PCs.
