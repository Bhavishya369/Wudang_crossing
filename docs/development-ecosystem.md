# Godot and Blender development ecosystem

## Workspace and compatibility

This is the existing **Cloud Bridge Crossing** Godot project. Its project feature
metadata targets Godot 4.4; the installed standard engine is Godot 4.8. The engine
version was not changed or downloaded again. The README documents the optional
Terrain3D addon; its absence produces the documented fallback mesh.

The current Blender installation is 3.6.3. Use that version's bundled Python API and
glTF exporter, not examples copied unverified from current Blender 5.x documentation.
The installed Blender check reports the `io_scene_gltf2` addon loaded and enabled.

## Agent Skills and agents

VS Code supports project skills in `.github/skills/<skill-name>/SKILL.md` and custom
agents in `.github/agents/*.agent.md`. This workspace now contains:

- **26 upstream skills**, copied as complete skill directories from
  [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills)
  (the upstream catalog contains 82 entries). The repository is Apache-2.0 licensed;
  its `LICENSE` and `NOTICE` are preserved in
  [`docs/third-party/gamedev-skills/`](./third-party/gamedev-skills/).
- **4 original skills**: Blender technical art, 3D asset pipeline, Godot save systems,
  and workspace game-development routing.
- **11 VS Code custom agent definitions**: Game Director, Lead Godot Engineer, Blender
  Technical Artist, 3D Asset Engineer, Physics Engineer, Gameplay AI Engineer,
  Environment Designer, Graphics and Shader Engineer, UI/UX Designer, Performance
  Engineer, and QA and Testing Engineer.

The Game Director is instructed to delegate to specialists sequentially only when the
active agent host exposes delegation. The files define agents; they do not prove that
parallel execution or a particular agent invocation occurred. The current session did
not invoke specialist agents.

### Upstream skill selection

The selected skills are:

- **Godot:** `godot-3d-essentials`, `godot-animation`, `godot-audio`,
  `godot-csharp`, `godot-gdscript`, `godot-gdscript-headless-testing`,
  `godot-multiplayer`, `godot-nodes-scenes`, `godot-physics`, `godot-resources`,
  `godot-shaders`, `godot-signals-groups`, `godot-ui-control`.
- **Disciplines:** `ai-behavior-trees-utility-ai`, `audio-design`, `camera-systems`,
  `create-game-assets`, `game-ai`, `game-feel`, `game-ui-ux`, `game-visuals`,
  `level-design`, `performance-optimization`, `physics-tuning`, `procedural-gen`,
  `shader-programming`.

The project is Godot 4.x and Blender-focused, so only relevant skill directories were
installed rather than copying the whole catalog. Anthropic and Microsoft skill
collections were inspected; no directly relevant Godot/Blender game-development skill
was selected from them. The Agent Skills standard and VS Code location/frontmatter
documentation were reviewed. Local names, folders, descriptions, internal references,
and agent-to-skill references were checked. Skill discovery follows the documented
workspace paths; an in-chat skill activation was not separately exercised.

The optional upstream raster-asset helpers use Pillow (`Pillow>=10,<14`); Pillow is
available in the current Python environment. The helpers were inspected before use.
They do not make network requests or delete files; the contact-sheet helper writes
only to its explicit `--out` path. Godot helper scripts are read-only validators.

## Asset pipeline

Follow [`asset-pipeline.md`](./asset-pipeline.md) and the project manifest at
[`assets/manifests/asset_manifest.csv`](../assets/manifests/asset_manifest.csv).
Original downloads must remain unchanged, each asset needs verified provenance and
license information, and unknown rights block integration. No third-party model was
downloaded during setup; the manifest currently contains only its header.

## Installed tools and licenses

| Tool | Detected version/status | License / notes |
|---|---|---|
| Godot Engine | 4.8 standard build; project metadata 4.4 | MIT; existing install retained |
| Blender | 3.6.3 | GPL; bundled glTF-Blender-IO addon is Apache-2.0 |
| Git | 2.55.0.windows.2 | GPL-2.0 |
| Git LFS | 3.7.1 | MIT |
| Python | 3.13.5; Pillow import available | PSF |
| .NET SDK | 10.0.405 | MIT |
| Visual Studio Code | 1.151.0 | Microsoft product license |
| Godot Tools VS Code extension | 2.7.1 installed | MIT; upstream Godot VS Code plugin |
| Material Maker | 1.8 installed through WinGet | MIT |
| Krita | Not installed | WinGet 5.3.5.0 is machine-scoped; see pending approval below |
| GIMP | Not installed | WinGet 3.2.6 download was stopped after exceeding four minutes |

Godot Tools is configured in [`.vscode/settings.json`](../.vscode/settings.json) to
use the existing WinGet Godot 4.8 executable and headless language-server mode. This
path is specific to the current Windows installation; update it if the executable is
moved or the project is used on another machine.

### Pending/manual installs

- **Krita:** The official WinGet manifest identifies its installer as machine-scoped.
  A user-scope install returned “No applicable installer found”; no machine-wide
  installer was launched. Exact command, after approval:
  `winget install --exact --id KDE.Krita --source winget --accept-source-agreements --accept-package-agreements`
- **GIMP:** The official package is available from the `winget` source. The initial
  source lookup timed out, and a direct download was stopped after exceeding four
  minutes at the user's request. User-scope retry command:
  `winget install --exact --id GIMP.GIMP --source winget --scope user --accept-source-agreements --accept-package-agreements`
- No additional Godot download is needed. The existing Godot 4.8 installation and
  bundled glTF exporter were verified; no Godot version change was made.

## Sources and licenses

- [Godot Engine](https://github.com/godotengine/godot) — MIT;
  [stable documentation](https://docs.godotengine.org/en/stable/) and
  [demo projects](https://github.com/godotengine/godot-demo-projects) reviewed;
  no demos were copied into the project.
- [Blender](https://github.com/blender/blender) and
  [Python API documentation](https://docs.blender.org/api/current/) reviewed. Use
  the installed Blender 3.6.3 API for actual automation.
- [glTF-Blender-IO](https://github.com/KhronosGroup/glTF-Blender-IO) — Apache-2.0;
  already bundled with Blender, not separately downloaded.
- [Material Maker](https://github.com/RodZill4/material-maker) — MIT; installed v1.8.
- [Git LFS](https://github.com/git-lfs/git-lfs) — MIT; installed v3.7.1.
- [Godot Tools for VS Code](https://github.com/godotengine/godot-vscode-plugin) —
  MIT; extension `geequlim.godot-tools` 2.7.1 installed.
- [Anthropic skills](https://github.com/anthropics/skills) and
  [Microsoft skills](https://github.com/microsoft/skills) — reviewed, but no
  project-relevant skill directories were installed.
- [Agent Skills standard](https://agentskills.io/) and
  [VS Code Agent Skills reference](https://code.visualstudio.com/docs/agents/reference/agent-skills-reference)
  — used to validate workspace paths and metadata.

## Verification

- 26 upstream and 4 original skill folders: frontmatter, matching names, local
  references, and duplicates checked.
- 11 agent definitions: frontmatter, supported tool aliases, and skill references
  checked.
- Godot project reference helper: **0 errors, 0 warnings** across 15 files.
- GDScript compile helper: **13 checked, 0 broken**.
- Audio bus helper: **0 unknown buses**.
- Existing end-to-end project test: **0 failures**; player starts on the ground,
  crosses without falling, and wins by striking the gong.
- The generic 3D visibility helper reports 102 meshes behind the initial camera in
  this runtime-generated level. It checks a single camera pose and is inconclusive for
  this scene; no game code was changed. Verify visual framing during an interactive
  playtest.
- Blender 3.6.3 and its bundled glTF exporter were checked successfully.

The project folder is not a Git repository, so a Git checkpoint could not be made.
All additions were kept to the skills, agents, asset manifest, VS Code setting, and
documentation paths listed here.

## Layout added

```text
.github/
  agents/                  11 *.agent.md definitions
  skills/                  26 upstream + 4 original skills
.vscode/
  settings.json            Godot Tools executable and LSP configuration
assets/
  manifests/
    asset_manifest.csv     provenance and integration schema; header only
docs/
  asset-pipeline.md
  development-ecosystem.md
  third-party/gamedev-skills/
    LICENSE
    NOTICE
```
