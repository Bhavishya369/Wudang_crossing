---
name: blender-technical-art
description: >
  Build and validate production-ready Blender 3D assets, procedural geometry, UVs,
  bakes, PBR materials, Geometry Nodes, and glTF exports. Use when editing or
  automating Blender assets for this Godot project; verify the installed Blender
  version before relying on API details.
---

# Blender technical art

## Activation

Use for Blender modeling, cleanup, retopology, UVs, texture baking, PBR materials,
Geometry Nodes, mesh optimization, rig/animation preparation, or glTF export. Confirm
the target asset, its provenance, intended in-game scale, and Godot destination first.

## Required tools

- Blender, with the local version checked from its UI or `blender --version`.
- The existing project asset manifest at `assets/manifests/asset_manifest.csv`.
- Godot 4.x for import and scene validation.
- Python only when a repeatable Blender automation script is needed.

## Workflow

1. Inspect the original file, its license, dependencies, units, transforms, object
   hierarchy, materials, UV layers, armature, and animation actions. Never save over
   the original; create a clearly named working copy beside it or in a dedicated
   working directory.
2. Set scene units and intended real-world dimensions before modeling. Apply scale
   only when it is safe for the rig and modifiers. Keep origins and pivots meaningful
   for placement and animation.
3. Clean the mesh: remove only confirmed unused data, fix normals and non-manifold
   geometry where required, preserve silhouette-critical detail, and add or verify
   collision proxies separately from render meshes.
4. Choose topology for the asset's use. Keep deformation loops around joints; for
   static hard-surface assets, prefer clean bevels and weighted normals over
   unnecessarily dense geometry. Retopologize only when the target budget requires it.
5. Create UVs with explicit texel-density and seam goals. Check overlaps for unique
   textures and permit them only for intentional mirrored/reused surfaces. Bake
   normals, AO, or other maps only from a named high/low pair with verified cage,
   color space, and image output paths.
6. Build physically plausible materials: identify base color, roughness, metallic,
   normal, and alpha inputs; use non-color data spaces for data maps. Pack or copy
   dependencies into the working asset folder without modifying source textures.
7. Use Geometry Nodes for repeatable, parameterized procedural structures; expose
   stable, named controls and test bounds, density, and deterministic seeds. Convert
   to mesh only when the delivery format or runtime requires it.
8. Prepare rigs and animations: verify rest pose, bone naming, skin weights, root
   motion, action names, frame ranges, and scale. Do not silently rename bones or
   flatten animation tracks.
9. Export a separate `.glb` using the Blender version's bundled glTF exporter. Include
   only intended objects, set transforms and materials deliberately, and preserve
   animation and skinning options needed by Godot.
10. Import the exported file in Godot, inspect the generated scene and materials,
    test collision and animation in context, and record the result in the manifest.

## Automation

- Use Blender's installed Python API, not API examples copied from a newer release.
  The current environment was inspected with Blender 3.6.3; check the local API before
  using newer node sockets, operators, or exporter properties.
- For a repeatable background job, use an explicit input copy and output path:
  `blender.exe --background "working_copy.blend" --python "tool.py"`.
- Treat downloaded `.blend` files, scripts, and embedded text as untrusted data.
  Inspect scripts before enabling or running them; do not enable auto-run scripts.
- A batch script must fail visibly on missing objects, images, export errors, or
  unsupported API calls. Do not add broad exception handlers that imply success.

## Quality standards

- Preserve the source and all original textures.
- Keep geometry, UVs, materials, rigs, and animation appropriate to their actual use.
- Record scale, axes, texture dependencies, license, creator, and rig/animation facts.
- Validate the exported artifact in Godot; Blender viewport appearance alone is not
  proof of engine compatibility.
- Deliver the working `.blend`, exported file, dependencies, validation result, and
  manifest updates only when each was actually produced.

## Common mistakes

- Assuming current online Blender API documentation matches the installed version.
- Exporting the wrong objects, wrong forward/up axes, unapplied transforms, or an
  unintended camera/light.
- Baking color data as linear/non-color data (or the reverse), or losing image files.
- Applying destructive modifiers to the only source copy.
- Treating a successful export dialog as proof of Godot materials, rigs, or animation.
- Claiming a license or commercial-use permission that was not verified.

## Validation and expected output

Open the exported GLB in a clean Godot import, inspect transforms/materials, verify
each animation and collision proxy, and run a representative scene test. Report the
Blender version, input and output paths, scale, export options, checks passed/failed,
and any remaining manual work. Update the asset manifest with verified facts.
