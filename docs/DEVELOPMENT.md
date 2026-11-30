# Development Workflow

## Engine version

Use **Godot 4.7.2 Stable**, Standard edition (not .NET), with GDScript.

Do not upgrade the engine version during feature work. Engine upgrades should be a deliberate project-wide change.

## Local setup

1. Download Godot 4.7.2 Standard for Windows x86_64.
2. Import the repository root `project.godot` in Godot Project Manager.
3. Open the project and run the main scene.

## Controls

- Move: WASD or arrow keys.
- The movement actions are registered by the player script at runtime so the initial prototype does not depend on manually editing Input Map settings.

## Automated checks

The GitHub Actions workflow:

1. Installs the pinned Godot version and export templates.
2. Imports the project in headless editor mode.
3. Runs a short headless startup smoke test.
4. Exports a Windows x86_64 build.
5. Uploads a short-lived build artifact.

The export preset is stored in `export_presets.cfg`.

## Development rules

- Keep gameplay logic in scripts and reusable scenes; avoid placing unrelated logic in the main scene.
- Keep story text and event data separate from engine code when the dialogue system is introduced.
- Keep generated editor cache (`.godot/`) and build output out of Git.
- Validate changes with Godot, not only by reading GDScript.
- Use placeholder visuals until movement, camera, collision, and scene layout have been tested.
- Keep every milestone runnable on Windows.

## Current milestone

**M0 — Project bootstrap and movement prototype**

- [x] Godot project configuration
- [x] Windows x86_64 export preset
- [x] Main scene and bedroom prototype map
- [x] Q-style placeholder player with eight-direction movement
- [x] Static collision for room boundaries and furniture
- [x] CI run verified (Godot 4.7.2)
- [x] Windows x86_64 build artifact generated (39.1 MB ZIP; 7-day retention)
- [ ] Visual playtest on Windows
