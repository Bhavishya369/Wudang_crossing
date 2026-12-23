# 3D asset pipeline

## Required lifecycle

**Downloaded model → provenance and license review → immutable source copy → Blender
working copy → cleanup/material/rig validation → GLB export → Godot import → collision
setup → gameplay test → measured optimization**

Do not treat a successful download as permission to use an asset. Verify the source
license and attribution requirements before integration or commercial distribution.
When the terms are unknown or unclear, leave the asset blocked and ask for review.

## Storage and provenance

- Keep originals and their original textures unchanged.
- Place reviewed working copies and exports in the existing project asset structure;
  do not reorganize the project solely to match a template.
- Record one row per asset in [`asset_manifest.csv`](../assets/manifests/asset_manifest.csv).
- Record the source URL, creator, exact license, attribution, format, source and working
  paths, hash, scale, texture dependencies, rig, animations, collision, test, and
  optimization status. Use `unknown` or `pending` rather than guessing.
- Do not put credentials, private URLs, or user secrets in the manifest.

## Processing and validation

1. Inspect archive contents and file types without executing embedded scripts.
2. Verify model dimensions, coordinate axes, transforms, origins, topology, UVs,
   material slots, texture paths/color spaces, armature, skin weights, and animation
   actions in Blender.
3. Use a separate working file. For geometry, baking, or retopology changes, retain a
   reversible source and export to a new GLB.
4. Import the GLB in the project's Godot 4.x version. Check scale/orientation, material
   maps, skeleton paths, animation playback, and import warnings.
5. Add intentional collision geometry; do not assume the render mesh is an appropriate
   collider.
6. Exercise the asset in its actual scene, then measure memory, texture sizes, mesh
   complexity, and draw-call cost before claiming optimization.
7. Update the manifest only after a check passes. Leave blocked or unverified statuses
   visible.

## Current state

The manifest is initialized with its schema header only. No new third-party assets were
downloaded or licensed as part of this setup. The Blender-to-Godot workflow is defined
by [`3d-asset-pipeline`](../.github/skills/3d-asset-pipeline/SKILL.md) and
[`blender-technical-art`](../.github/skills/blender-technical-art/SKILL.md).
