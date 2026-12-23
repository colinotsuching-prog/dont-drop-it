# Poly Haven assets for DON'T DROP!

Source assets are from [Poly Haven](https://polyhaven.com/). Its [asset license](https://polyhaven.com/license) is CC0 1.0 and permits commercial use, modification and redistribution. Attribution is included here even though CC0 does not require it. Verified on 2026-11-30.

## Downloaded and used for the classroom

| Asset | Artist | Source geometry | Source dimensions (width × depth × height) |
|---|---|---:|---|
| [School Desk 01](https://polyhaven.com/a/SchoolDesk_01) | Ethan Place | 4,162 triangles | 0.712 × 0.546 × 0.883 m |
| [School Chair 01](https://polyhaven.com/a/SchoolChair_01) | Ethan Place | 5,072 triangles | 0.566 × 0.675 × 1.006 m |

Each asset folder contains the original 1K glTF, its binary geometry, diffuse/normal/ARM images, original API metadata, and a provenance manifest recording every download URL, byte size and verified MD5. The source files have not been modified.

`tools/build_classroom_realism.py` imports those assets into Blender, fits them to the existing desk/seat/back collision envelopes, and builds only the Classroom. It preserves all original colliders, books, backpacks and placement. The packed `art/Classroom-Realism.blend` retains source UVs and PBR textures. The current local Roblox mesh path has no texture uploads, so the runtime GLB uses per-polygon colors sampled from the diffuse textures and quantized into small palettes. Full-resolution texture detail remains available in the Blender master for a future textured import.

Previous classroom outputs are retained in `art/backups/classroom-before-polyhaven/`.

The final runtime bake uses six desk colors and four chair colors: 212 glTF primitives and 212,772 triangles for the complete classroom. The earlier 12/8-color trial produced 292 primitives, so the smaller palette removes 80 draw sections without changing geometry. The original classroom had 148 primitives and 153,996 triangles. All 109 collision proxies remain identical. Source desk height is fitted to 3.3285 studs; chair width is 2.31 studs and back height is 3.78 studs.

## Verified candidates for the other maps

These are researched candidates, not installed assets. Triangle counts are the rounded values on the official pages; inspect geometry and fit it before import.

| Map | Candidate | Artist | Approximate geometry |
|---|---|---|---:|
| Living Room | [Sofa 02](https://polyhaven.com/a/sofa_02) | Kirill Sannikov | 3K triangles |
| Supermarket | [Steel Frame Shelves 01](https://polyhaven.com/a/steel_frame_shelves_01) | James Ray Cock | 4K triangles |
| Supermarket | [Cash Register 01](https://polyhaven.com/a/CashRegister_01) | Joe Seabuhr | 10K triangles |
| Kitchen | [Electric Stove](https://polyhaven.com/a/electric_stove) | Kuutti Siitonen | 14K triangles |
| Kitchen | [Brass Pot 01](https://polyhaven.com/a/brass_pot_01) | Rico Cilliers | 4K triangles |
| Gym seating | [Painted Wooden Bench](https://polyhaven.com/a/painted_wooden_bench) | Kirill Sannikov | 630 triangles |
| Gym equipment prop | [Football](https://polyhaven.com/a/football) | Amal Kumar | 4K triangles |

The gym ball candidate is a soccer ball, not a basketball or a replacement for the gameplay balloon.
