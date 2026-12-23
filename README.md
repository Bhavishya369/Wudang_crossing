# Cloud Bridge Crossing

A third-person 3D game for Godot 4: a martial artist crosses a rope bridge over a misty
gorge, climbs the temple stairway and strikes the gong.

## Run it

1. Open with Godot 4.4 or newer (standard build; headless checks passed with Godot 4.8).
2. Terrain3D is optional. Without it, the project uses its procedural fallback terrain.
3. Press **F5**. If Godot 4.8 offers to migrate this Godot 4.4 project, enable **Back Up Project
   First** before accepting.

Without the addon the game still runs, using the procedural ground shader, and prints a warning.
The level is built by code when the game starts, so the editor viewport looks empty.
Expect a pause of several seconds on start while the terrain is generated.

## Environment and supplied assets

The runtime level uses a warm evening sky, low-angle sunlight, layered gorge mist, procedural
grass detail, blossom groves, distant karst spires, Chinese-style pagodas and a temple. A flock
of animated birds and synthesized chirps add movement and ambience.

The supplied blossom model is instanced without editing its source. The large supplied karst
model is preserved in its original archive; the separate working GLB in `assets/models/` has
reduced geometry and texture dimensions for background use. Asset sources, hashes, integration
details and unverified rights are recorded in `assets/manifests/asset_manifest.csv`. Creator and
licence details were not available for some supplied files; commercial-use rights are not verified.

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move / look | WASD / mouse | Left / right stick |
| Jump, second leap | Space | A |
| Horse stance (resist wind) | C or right mouse | Left shoulder |
| Punch / kick | F or left click / G | X / Y |
| Walk | Shift | - |
| Pause / restart | Esc / R | Back / - |

## Validation

The Godot 4.8 headless import and end-to-end gameplay checks pass with:

    godot --headless --path . --import
    godot --headless --path . --script res://tests/test_runner.gd

The test drives the character across both gaps to the gong and checks the environment assets,
bird animation and synthesized chirp. The running environment was also visually reviewed at the
bridge approach and temple landing; the evening sky, mist, grass, landmark layering, waterfalls
and blossom groves render as intended, with the animated flock visible against the skyline.
The Terrain3D calls in `scripts/terrain_builder.gd` are the part most sensitive to the addon version.

## Where to change things

| Want to change | File |
|---|---|
| Valley, cliffs, gap and rail positions | `scripts/layout.gd` |
| Ground textures and painting | `scripts/terrain_builder.gd` |
| Pillars, waterfalls, trees, mist | `scripts/scenery.gd` |
| Temples and pagodas | `scripts/architecture.gd` |
| Character look and animation | `scripts/martial_artist.gd` |
| Movement and jump feel | `scripts/player.gd` |
| Light and fog | `_environment()` in `scripts/game.gd` |
