# Cloud Bridge Crossing

A third-person 3D game for Godot 4: a martial artist crosses a rope bridge over a misty
gorge, climbs the temple stairway and strikes the gong.

## Run it

1. Open with Godot 4.8 (standard build). This version was tested with 4.8 only.
2. Let the first import finish, then press **F5**.

The level is built by code when the game starts, so the editor viewport looks empty.

## The environment

Golden-hour light over karst peaks, layered mountain ranges, a lake with islets and banks of
drifting mist. Wind moves the grass, pines and blossom trees, and the grass parts around the player.
From the start, follow the side stepping stones east to the **lake lookout**, composed after the
supplied key art. The temple is modelled in code after the supplied photographs. Paper lanterns at
the gates and temple are physics pendulums that swing in gusts and when struck. An original
pentatonic loop (synthesised guzheng and dizi) plays throughout.

Supplied assets used: the karst spire and cherry blossom models, the blossom card and bark maps,
and the grass, rock and plank textures. Sources and licence status are listed in
`assets/manifests/asset_manifest.csv`. Commercial-use rights are not verified.

Terrain3D is no longer used. The source-art folders carry a `.gdignore` file and Blender import is
switched off, so Godot does not import them.

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move / look | WASD / mouse | Left / right stick |
| Jump, second leap | Space | A |
| Horse stance (resist wind) | C or right mouse | Left shoulder |
| Punch / kick | F or left click / G | X / Y |
| Walk | Shift | - |
| Pause / restart | Esc / R | Back / - |
| Music on / off | M | - |

## Validation

    godot --headless --path . --import
    godot --headless --path . --script res://tests/test_runner.gd

The test drives the character across both gaps to the gong and checks the environment assets,
instanced grass, lantern physics, music loop, flock and chirp. Visuals were reviewed from renders
on a software (CPU) renderer. Frame rate has not been measured on a GPU: the heaviest views draw
about 1,800 calls and 4 million triangles, shadow passes included.

## Where to change things

| Want to change | File |
|---|---|
| Valley, cliffs, lake, gap and rail positions | `scripts/layout.gd` |
| Ground painting and collision | `scripts/terrain_builder.gd`, `shaders/terrain.gdshader` |
| Peaks, waterfalls, mist, water | `scripts/scenery.gd` |
| Trees, grass, flowers, rocks, lookout, far ranges | `scripts/nature.gd` |
| Temple, pagodas, gates | `scripts/architecture.gd` |
| Swinging lanterns | `scripts/hanging_lantern.gd` |
| Light, fog, colour grade | `_environment()` in `scripts/game.gd` |
| Music | `tools/make_music.py` |
| Derived textures and leaf cards | `tools/make_textures.py`, then `tools/set_import_options.py` |
| Character look and animation | `scripts/martial_artist.gd` |
| Movement and jump feel | `scripts/player.gd` |

## Character credit

"Zhou Lihui Handsome man in Hanfu" by HOU YAN, CC BY 4.0,
https://sketchfab.com/3d-models/zhou-lihui-handsome-man-in-hanfu-7d9cf13e036e45a09cc97e49f12a3f0b
(modified: re-posed, rigged, robe and sleeves replaced).
