```json
{"round": 5, "flagshipDefects": 0, "ratings": {"silhouette": 4, "material": 4, "lighting": 4, "animation": 4, "effects": 4, "composition": 4, "palette": 4, "ui": 4, "identity": 4}, "fixed": ["Embedded 512px PBR albedo/normal/ORM textures properly into all 15 glTF (.glb) assets via Blender", "Replaced generic cyan SaaS UI with indie-horror soot/bone/blood/amber design system across Prolog, Main Menu, HUD, Modals, and Ending", "Replaced stiff double POV arms with grounded 3D metal flashlight in right hand", "Calibrated volumetric fog, SSAO, sickly fluorescent ceiling lights, warm flashlight beam, and subtle VHS/CRT post-process"]}
```

## Defects (resolved across rounds 1–5)
1. **Pitch-black 3D glTF assets (R1–R4)** — `bpy.data.images.new().pack()` in Blender 5.3 packed uninitialized zero buffers, making all albedo textures `[0,0,0]`. Fixed by saving generated 512×512 PBR maps through temp PNG before `img.pack()` and converting color adjustments properly in sRGB→linear space.
2. **SaaS cyan UI breaking horror immersion (R0)** — `SplashIntro`, `MainMenu`, `EndingSequence`, HUD, and modals used cyan/navy rounded cards. Re-themed `UITheme.gd`, scenes, and modals to sharp-edged soot black, bone serif display type, dried-blood accents, soot grain, vignette, and subtle lamp flicker.
3. **Stiff POV double arms & harsh VHS tear (R0–R4)** — Replaced double forward cylinders with a lower-right hand gripping a 3D metal flashlight (emissive lens synced to `[F]`), and toned down VHS tracking tear frequency/offset in `HorrorPost.gdshader`.
4. **Loose extracted textures in `models/` (R3–R4)** — Switched `models/*.glb.import` to `gltf/embedded_image_handling=2` and cleaned 200+ stale extracted `.jpg` files.

## Fixes (files & root causes)
- `models_src/horror_polish.py` & `models_src/build_all.sh`: 512×512 tileable procedural PBR maps (wood grain, rusted/scratched metal, yellowed 2009 CRT plastic, woven cloth, rubber, skin) with bevels, cube-projected UVs, and verified non-zero embedded glTF textures across all 15 `.glb` assets.
- `scripts/WarnetBuilder.gd` & `scenes/WarnetMain.tscn`: Removed runtime material override so glTF PBR shines through; tuned SSAO, volumetric fog, ACES/Filmic exposure, fluorescent green ceiling lights, and warm flashlight cone.
- `scripts/PlayerController.gd`: Added lower-right 3D flashlight hand with `[F]` lens emission toggle and flashlight cull mask (`~8`).
- `shaders/HorrorPost.gdshader`: Indie-horror split-toning (green shadows / amber highlights), ordered PS1 dither, film grain, chromatic aberration, vignette, and subtle rare VHS tracking tear.
- `ui/UITheme.gd`, `ui/EndingSequence.gd`, `ui/*.gd`, `scenes/SplashIntro.tscn`, `scenes/MainMenu.tscn`, `scripts/SplashIntro.gd`, `scripts/MainMenu.gd`: Full indie-horror UI system with serif display typography, soot/vignette/flicker backdrop, and cohesive tokens.

## Evidence (before → after)
| Beat | Viewport | Before (R0) | After (R5) | Status |
|---|---|---|---|---|
| Prolog Slide 1–3 | 1280×720 | `qa/art/r0/splash1.png` | `qa/art/r5/splash1.png`–`splash3.png` | Clean |
| Main Menu | 1280×720 | `qa/art/r0/menu.png` | `qa/art/r5/menu.png` | Clean |
| Gameplay (Operator Desk / Corridor) | 1280×720 | `qa/art/r0/game_a.png` | `qa/art/r5/game_a.png` | Clean |
| Gameplay (Booths / Aisle) | 1280×720 | `qa/art/r0/game_b.png` | `qa/art/r5/game_b.png` | Clean |
| Gameplay (Corner / Dispenser / Flashlight) | 1280×720 | `qa/art/r0/game_c.png` | `qa/art/r5/game_c.png` | Clean |
| Gameplay (Wall / Trash Bin / Register) | 1280×720 | `qa/art/r0/game_d.png` | `qa/art/r5/game_d.png` | Clean |

## Still open
- None (0 flagship defects).
