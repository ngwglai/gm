# Image2.6 Character Art Integration

This branch integrates the generated character illustrations into the playable Godot project rather than leaving them as standalone images.

- Replace the map character renderer with imported Image2.6 chibi sprite assets.
- Replace dialogue portraits with pose-specific character illustrations based on the supplied character references.
- Keep the original character IDs (`nerisya`, `livia`, `noa`) stable so dialogue data remains compatible.
- Validate the project and export a Windows build through GitHub Actions.
