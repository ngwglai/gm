# Image2.6 Character Art Integration

## Included assets

- `assets/characters/noa.webp`: Noa's 2×2 four-view chibi atlas.
- `assets/characters/livia.webp`: Livia's 2×2 four-view chibi atlas.
- `assets/characters/nerisya.webp`: Nerisya's 2×2 four-view chibi atlas.
- `assets/portraits/characters.webp`: shared 3-column dialogue portrait atlas.

Each chibi atlas is 64×72 pixels with 32×36 cells arranged as front, left profile, right profile and back. Dialogue portraits are cropped into 96×96 AtlasTexture regions.

## Runtime integration

- `data/phase2/characters.json` points each character profile at its Image2.6 WebP atlas.
- The Phase 2 stage renderer keeps its existing optional-atlas interface and draws the WebP source regions through `CharacterArt`.
- The Phase 2 dialogue HUD uses the shared Image2.6 portrait atlas.
- The P0 bedroom test map uses the generated Nerisya face crop while preserving the existing blanket and room drawing.
- Original SVG and JPG prototype references remain in the repository for compatibility and comparison; the Phase 2 runtime uses the WebP assets.

## Validation

Both P0 and Phase 2 regression suites check asset loading. The Phase 2 suite additionally checks atlas dimensions, portrait crops and the four directional source regions. A fresh Windows CI run is required after this integration.
