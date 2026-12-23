---
name: 3d-asset-pipeline
description: >
  Track provenance and move 3D assets safely through inspection, Blender cleanup,
  GLB export, Godot import, collision, animation, and optimization. Use when adding
  downloaded or custom models to this workspace; never infer commercial-use rights.
---

# 3D asset pipeline

## Activation

Use whenever an external model, texture, animation, or custom Blender asset is being
added, processed, or integrated. Read `assets/manifests/asset_manifest.csv` before
working and preserve any existing project organization.

## Required tools

- File inspection and SHA-256 hashing.
- Blender for asset cleanup and glTF/GLB export.
- Godot 4.x for import and runtime validation.
- The project manifest. Optional image helpers require Pillow and must be run only
  with explicit input paths and output destinations.

## Workflow

1. Create a unique asset record before integration. Record the original source URL,
   creator, exact license text or identifier, attribution, file format, local source
   path, and a cryptographic hash. Mark missing provenance or permissions as unknown;
   unknown does not mean free or commercially usable.
2. Keep downloaded originals immutable. Make a working copy in a separate path and
   record the relationship between original, working file, and output.
3. Inspect file type, size, archive contents, external dependencies, dimensions,
   transforms, unit scale, axes, mesh count, material slots, UVs, armature, animation
   names, and embedded scripts. Do not execute files or scripts from an asset package.
4. Review the license and attribution requirements before use or redistribution.
   Record restrictions, creator notices, and any source page. If terms are absent,
   conflicting, or unclear, stop before integration and request clarification.
5. Clean only the working copy in Blender. Correct scale/origin, normals, topology,
   UVs, materials, texture paths, rigs, and animation without replacing the source.
   Optimize the runtime mesh independently from high-detail bake sources.
6. Export a new GLB with only intended render objects, armature, actions, and
   dependencies. Check exporter settings against the installed Blender release.
7. Import into Godot and verify orientation, scale, material maps/color spaces,
   skeleton paths, animation playback, and import warnings. Create collision shapes
   intentionally; do not use dense visual meshes as physics colliders by default.
8. Measure the integrated asset's memory, texture dimensions, mesh complexity, and
   draw-call contribution in context. Set LODs or compression based on a measured
   target and preserve source-quality data.
9. Update the manifest with verified values and explicit status for license review,
   export, import, collision, rig/animation, tests, and optimization.

## Manifest rules

Use the existing CSV header as the schema. Keep one asset per row, quote values that
contain commas or newlines, and use stable relative paths. Distinguish:

- `source_file`: immutable downloaded/original source.
- `working_file`: editable copy used for cleanup.
- `license`: exact verified license, or `unknown`.
- `license_verified`: `yes`, `no`, or `pending`.
- `integration_status`: `not_started`, `in_progress`, `blocked`, or `verified`.

Never put credentials, private URLs, or user secrets in the manifest.

## Quality standards

- No original model or texture is overwritten.
- No third-party asset is treated as authorized merely because it was downloadable.
- All paths, hashes, scale, dependencies, rig and animation notes are verified.
- The Godot import is opened and tested before integration is called complete.
- Failed or incomplete checks remain visible in the manifest.

## Common mistakes

- Keeping only the GLB and losing the original source, attribution, or editable copy.
- Assuming a platform listing grants commercial rights.
- Exporting external textures with broken relative paths or incorrect color spaces.
- Using a visual mesh as a collider without considering simulation cost.
- Changing root bone names or animation actions without checking consumers.
- Calling an asset optimized based only on file size.

## Validation and expected output

Run the project-reference checker from `godot-nodes-scenes` when scenes or resources
change; open the imported model in Godot; test collision and animation in a representative
scene; and compare measured resource cost with the game's targets. Deliver the updated
manifest row, source/work/export paths, attribution/license evidence, validation results,
and any unresolved restrictions.
