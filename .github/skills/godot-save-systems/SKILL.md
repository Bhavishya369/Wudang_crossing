---
name: godot-save-systems
description: >
  Design versioned, robust Godot 4 save/load flows using user:// storage, validated
  data, explicit migrations, and recoverable writes. Use when adding save slots,
  settings persistence, checkpoints, or migration tests in this project.
---

# Godot save systems

## Activation

Use for player settings, progression, checkpoints, save slots, or migration of
persistent game data. First inspect the existing save code, project conventions, and
Godot version; extend existing systems instead of adding a duplicate manager.

## Required tools

- Godot 4.x and its GDScript/C# runtime.
- Existing project test runner or focused headless tests.
- `user://` paths for user data; never write saves into project source paths.

## Workflow

1. Define the data contract: stable fields, types, defaults, version, slot identity,
   and which values are authoritative. Keep runtime nodes/resources out of the
   persisted schema unless their serialization is explicitly designed.
2. Use a documented, versioned representation. JSON is suitable for portable
   primitive data; use `FileAccess`/`ConfigFile` for settings or Godot resources only
   where their compatibility and trust boundaries are understood.
3. Validate parsed data before applying it: root shape, required keys, numeric ranges,
   enum values, collection sizes, and references. Reject invalid or oversized values
   explicitly and report the failure; do not silently substitute a success-shaped save.
4. Keep serialization and game-state application separate. Parse and validate into a
   temporary structure, then apply it only after the entire save passes validation.
5. Version each format. Migrate one version at a time with deterministic functions;
   preserve the original save until the migrated file is fully written and reopened.
6. Write to a temporary file in the same `user://` directory, check each file error,
   flush/close, then replace the destination using Godot's file APIs. Preserve a
   recoverable backup when a migration or replacement could lose the last good save.
7. Handle missing files as a normal first-run state. Distinguish missing, corrupt,
   unsupported-version, permission, and I/O errors in logs/UI.
8. Test new saves, round trips, malformed JSON, missing fields, old versions, unknown
   versions, interrupted writes, and multiple slots. Keep test data isolated from
   real user saves.

## Security and integrity

- Keep all save paths under `user://`; normalize slot IDs and reject path separators,
  traversal components, and unexpected extensions.
- Do not enable object deserialization for untrusted save files. Never execute scripts
  or instantiate arbitrary classes from user-controlled save data.
- A checksum can detect accidental corruption but is not authentication; do not
  describe it as anti-cheat protection.
- Do not delete the last valid save automatically. Ask before destructive migration
  or slot cleanup.

## Quality standards

- Format is versioned, bounded, and validated before state changes.
- Write failures and recovery actions are visible.
- Migrations are repeatable and covered by tests for each supported prior version.
- Existing saves remain readable or fail with a clear, actionable error.

## Common mistakes

- Writing into `res://`, assuming exported projects can write there.
- Changing the format without a version or migration path.
- Applying half-parsed data before discovering a later invalid field.
- Swallowing `FileAccess` errors or returning default data as if loading succeeded.
- Deserializing objects from files that may be modified by players.
- Deleting or replacing the only valid save before a new one is verified.

## Validation and expected output

Run a headless round-trip and migration test with temporary test paths. Report the
schema version, paths, errors handled, migration coverage, and test results. Never
claim resilience to power loss unless the exact write/replace behavior was tested on
the target filesystem.
