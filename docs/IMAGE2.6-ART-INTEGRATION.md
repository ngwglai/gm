# Image2.6 Character Art Integration

The generated character art is now part of the playable Godot project.

## Committed assets

- `assets/characters/noa.webp` — Noa's 2×2 four-view chibi atlas.
- `assets/characters/livia.webp` — Livia's 2×2 four-view chibi atlas.
- `assets/characters/nerisya.webp` — Nerisya's 2×2 four-view chibi atlas.
- `assets/portraits/characters.webp` — three dialogue portrait crops in one horizontal atlas.

The chibi atlases use a consistent 2×2 layout: front, left profile, right profile, and back. The renderer selects the closest of those four views for the player's movement direction. The source art is pose-based rather than a multi-frame animation sheet, so movement is represented with a small vertical step bob.

## Runtime integration

- The player and Livia use the generated four-view chibi atlases.
- Nerisya's visible face in the bedroom scene is cropped from her generated chibi sprite instead of being drawn from placeholder primitives.
- Dialogue portraits are cropped from the shared portrait atlas using the stable IDs `noa`, `livia`, and `nerisya`.
- Existing dialogue data and save identifiers remain unchanged.

## Validation

The P0 core test checks that all three sprite atlases and portrait crops load, that each sprite atlas has the expected dimensions, and that the four directional source regions are selected correctly. The Windows GitHub Actions workflow then imports the Godot project, runs the smoke test and core tests, and exports the Windows client.
