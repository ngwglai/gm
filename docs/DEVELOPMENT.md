# Development Workflow

## Engine version

Use **Godot 4.7.2 Stable**, Standard edition (not .NET), with GDScript.

Do not upgrade the engine version during feature work. Engine upgrades should be a deliberate project-wide change.

## Local setup

1. Download Godot 4.7.2 Standard for Windows x86_64.
2. Import the repository root `project.godot` in Godot Project Manager.
3. Open the project and run the main scene.

## Game flow

- Startup: title menu with New Game, Continue, Load, Settings and Exit.
- New Game: starts in Nerisya's bedroom and resets story flags for the new run.
- Continue: prefers autosave, then falls back to the first available manual slot.
- Load: choose one of three manual slots or the autosave from the title menu.
- Pause: Esc opens the in-game save/load menu, with Settings and Return to Title.
- Settings: master volume and fullscreen/windowed mode are persisted in `user://settings.cfg`.

## Controls

- Move: WASD or arrow keys.
- Interact / advance dialogue: E, Enter or Space.
- Dialogue choices: 1–3, or click the on-screen buttons.
- Pause menu: Esc.
- Quick save: F5 (manual slot 1).
- Quick load: F9 (manual slot 1).

## Save data

Save files are stored under Godot's per-user `user://saves/` directory:

- `slot_1.json` through `slot_3.json`: manual save slots.
- `autosave.json`: automatic save.

Saved state includes the map id, player position and story flags. Automatic saves are written after map transitions, important story flags, every 30 seconds and on window close.

## Architecture

- `scripts/autoload/game_state.gd`: global map, pause and story-flag state.
- `scripts/autoload/dialogue_manager.gd`: JSON-backed dialogue playback and branching.
- `scripts/autoload/save_manager.gd`: manual and automatic save files.
- `scripts/interactable.gd`: shared interaction behavior for NPCs, props and doors.
- `scripts/main.gd`: map switching, save/load orchestration and HUD updates.
- `scripts/ui/game_ui.gd`: title menu, save selection, settings, dialogue, interaction, pause and save UI.
- `user://settings.cfg`: local audio/display preferences, separate from game save slots.
- `scripts/maps/`: map drawing, collision, spawn points and placed interactables.
- `data/dialogues/dialogues.json`: story dialogue and choice data.

## Automated checks

GitHub Actions runs on game-related pushes and pull requests:

1. Installs the pinned Godot version and export templates.
2. Imports the project and rejects script parse/load errors.
3. Runs a short headless startup smoke test.
4. Runs `tests/test_core.tscn` to check map links, interaction detection, save/load restoration, dialogue branching and conditional choices.
5. Exports a Windows x86_64 executable and uploads it as a build artifact.

## Development rules

- Keep gameplay logic in reusable scripts and scenes.
- Keep story text and event data separate from engine code.
- Keep generated editor cache (`.godot/`) and build output out of Git.
- Validate changes with Godot, not only by reading GDScript.
- Keep every milestone runnable on Windows.
