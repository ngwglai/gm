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

## Royal visual refresh (first implementation)

The three party map textures are replaced with directional chibi crops from a newly generated four-view sheet, normalized to the original 64×72 layout (front, left, right, back), with transparent backgrounds and bottom-aligned feet. The three separate 96×96 portrait files are cropped from the supplied character reference illustrations. These are face/bust portraits, not full-body standing illustrations. The legacy shared portrait atlas stays available for compatibility but is not the default portrait source. The first-volume dialogue uses portraits only; map sprites are no longer substituted for missing NPC portraits. The chapter and prototype UI use coordinated violet, ivory and gold colors. Palace attendants no longer reuse Livia’s specific identity. Existing world geometry, cutscene logic, hitboxes, saves and input mappings are unchanged.

Four role-based chibi textures (48×56, transparent, front-facing) have been extracted from generated design art. The king’s guard and marshal use separate role sprites, and the free-roam clerk, orphanage keeper and courier no longer impersonate the three heroines. These are provisional static role sprites, not four-direction named NPC sheets. Regression tests check their imported dimensions and dialogue separation.

Still outstanding: full-height transparent dialogue standees, individual NPC portraits and dedicated named NPC chibis, generated scene replacements, and an in-engine visual review. Do not treat concept collages as runtime art.
