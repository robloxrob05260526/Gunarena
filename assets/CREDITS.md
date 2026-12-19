# Asset credits

Every file under `assets/` comes from an outside source. Nothing here was drawn, modelled or synthesized for this project.
Edits made here are limited to: picking a resolution, trimming/splitting recordings into single takes, adding a short fade-out,
resampling, converting to mono OGG Vorbis, and shrinking textures/meshes for phones.

Most assets are **CC0 1.0 (public domain)**. Models marked **CC BY 4.0** require attribution, which is given here and in the game's credits screen.

## Textures — Poly Haven (CC0) — `textures/`
Photoscanned PBR sets, scaled down for phones (albedo 1024 px, normal / ARM 512 px).
Source: https://polyhaven.com/a/<name> · License: https://polyhaven.com/license

asphalt_02, brown_planks_05, concrete_floor_worn_001, concrete_wall_008, corrugated_iron_02, cracked_concrete,
gravel_concrete, metal_plate, rusty_corrugated_iron, rusty_metal_02.

## Sky — `sky/sky.jpg`
Cut down from a Poly Haven HDRI (CC0, https://polyhaven.com/hdris), taken from the already prepared
`art/env/sky.jpg` of github.com/robloxrob05260526/Gray-arena; the lower half is filled with the horizon haze.

## 3D models — `models/`
All models were reduced and their textures recompressed to WebP (512–1024 px) for mobile, using
`tools/pipeline/build_models.sh` (gltf-transform). Most come pre-optimised from the Gray-arena repository
(same owner), whose original sources and licences are listed below.

### Poly Haven (CC0) — `models/props/`
barrel_03, concrete_road_barrier_02, metal_jerrycan, propane_tank, plastic_crate_02, portable_generator, ammo_box,
wooden_military_crate, old_military_crate, utility_box_02, medical_box, metal_toolbox, hanging_industrial_lamp (c_hlamp),
power_box_01 (c_pbox), steel_frame_shelves_02 (c_shelf), korean_fire_extinguisher_01 (c_ext), tool_cart (c_cart),
exterior_aircon_unit, concrete_road_barrier, covered_car, cement_bag, fire_hydrant, street_lamp_01, metal_trash_can,
old_tyre, utility_box_01, trashbag (`m5_*`), lifebuoy, ocean_buoy, small_lpg_tank. https://polyhaven.com/models

### Soldier — `models/soldier/soldier.glb` (CC BY 4.0)
This work is based on "Modern Soldier" (https://sketchfab.com/3d-models/modern-soldier-358b4fb07f0146cb9b9063342db5897a)
by Blue Spirit (https://sketchfab.com/Blue-Spirit), licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/).
Changes: materials merged into one atlas, decimated to ~14k triangles, bound to a Mixamo skeleton (done in Gray-arena);
in this game it is retargeted to Godot's humanoid profile and tinted per squad.

### Guns — `models/guns/` (CC BY 4.0)

Downloaded from Sketchfab, licensed CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Changes: reoriented, rescaled, stray parts removed, meshes merged, simplified, textures resized to 1024 px WebP.

| Game item | Model | Author | Source |
|---|---|---|---|
| ar (HK416) | HK 416 A7 (free download) | r4m (r4m) | https://sketchfab.com/3d-models/hk-416-a7-free-download-a16768f0ffa24737a4fe324a411cfbd9 |
| s98 (M24) | M24 Sniper Rifle - Custom Scope | M37_R (ahmettanju.2013) | https://sketchfab.com/3d-models/m24-sniper-rifle-custom-scope-84b72eaf37a54ecb945017e3955455a0 |
| k47 (AKM) | AKM Assault Rifle (Game Ready Model) | kennethtzh (kennethtzh) | https://sketchfab.com/3d-models/akm-assault-rifle-game-ready-model-8b6ce77441f8446786e0680d61d327db |
`guns/tp/` are the same models further reduced (~1.3k triangles, 256 px textures) for the guns AI soldiers carry.

### Vehicles and containers — `models/vehicles/` (CC BY 4.0)

Downloaded from Sketchfab, licensed CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Changes: reoriented, rescaled to real-world size, meshes merged, simplified, textures resized to 1024 px WebP; container texture recoloured and its painted lettering removed.

| File | Model | Author | Source |
|---|---|---|---|
| v_wreck1 | Destroyed Car 03 / Backrooms Car (Gameready ver) | kryik1023 | https://sketchfab.com/3d-models/destroyed-car-03-backrooms-car-gameready-ver-efc4dfe2c7284a64bc9281eb4f61d402 |
| v_wreck2 | Fancy Car(Destroyed) | rajibkc | https://sketchfab.com/3d-models/fancy-cardestroyed-eb0941fd91e64707b2cc0917bff204e2 |
| v_burnt1, v_burnt2 | Burned-out Cars | kryik1023 | https://sketchfab.com/3d-models/burned-out-cars-701066df6b914fd08318524c7ccd96a7 |
| v_van | (FREE) Żuk 3D model | lionsharp | https://sketchfab.com/3d-models/free-zuk-3d-model-bb4OJb5V4L0hgYjM3vtGvPB7ZMt |
| v_ural | Ural 4320 | davidbroutian | https://sketchfab.com/3d-models/ural-4320-f953c51a5dbc4a15949f4dcc0905c4e8 |
| v_cont | Freight shipping container - Rusted | sousinho | https://sketchfab.com/3d-models/freight-shipping-container-rusted-2b787d1a02174d0bbca9eac34eb3a486 |
### Loot containers — `models/loot/` (CC BY 4.0)


- art/c/{vault_a,safe_heavy}.glb — "Heavy Duty Steel Safe with Digital Keypad" by MK2468 (https://sketchfab.com/3d-models/heavy-duty-steel-safe-with-digital-keypad-6fc5ead0c035452c9876e683b2d460c5), CC Attribution
- art/c/{safe_kp}.glb — "Safe model" by Jusai (https://sketchfab.com/3d-models/safe-model-4803501357d74061b7ae818cad809c31), CC Attribution
- art/c/{tool_blue}.glb — "Metal Tool Box Photoscan PBR" by Kless (https://sketchfab.com/3d-models/metal-tool-box-photoscan-pbr-9eaaee2e4aaa46849346407d26d7a2ba), CC Attribution
- art/c/{tool_red}.glb — "Old Tool Box" by Марк (https://sketchfab.com/3d-models/old-tool-box-31b3d48ddc8f4b40a4099647fa016305), CC Attribution
- art/c/{wpn_green}.glb — "Soviet Weapons Ammo Crate Box Animated Low Poly" by lil_bentley (https://sketchfab.com/3d-models/soviet-weapons-ammo-crate-box-animated-low-poly-e8566467ba3f4dffb686a669add07b3f), CC Attribution
- art/c/{wpn_case}.glb — "Military crate" by Noah (https://sketchfab.com/3d-models/military-crate-b658f15a9708442c956f5d0baa0ea665), CC Attribution
- art/c/{wpn_wood}.glb — "FREE Old war ammo case WW1-WW2" by remidoes3d (https://sketchfab.com/3d-models/free-old-war-ammo-case-ww1-ww2-d5d50decc3464768ad979bbee29e51af), CC Attribution
- art/c/{drw_green}.glb — "Rusty Filing Cabinet" by Amiel Goco (https://sketchfab.com/3d-models/rusty-filing-cabinet-619484b78fbe449ea5c0cdb68e8f2bd6), CC Attribution

## Characters and animation — Quaternius (CC0) — `models/characters/`
| Folder | Asset | Source |
|---|---|---|
| quaternius_ual | Universal Animation Library (Standard), Godot glTF export. Only the clips the AI uses are kept at import (`tools/import/keep_anims.gd`). | https://quaternius.com/packs/universalanimationlibrary.html (mirror: github.com/J-Ponzo/gltf-universal-animation-library) |

## Sound effects — `sfx/`
All are real recordings unless noted.

| Folder / files | What | Author | Source | License |
|---|---|---|---|---|
| weapons/ak47, m4 (AR-15), sniper (Tikka T3) — `*_shot_near_NN`, `*_shot_mid_NN` | Real firearm recordings, 96 kHz originals, each take split into its own clip. "near" = beside the shooter, "mid" = mid distance (use for enemy/distant fire) | The Free Firearm Sound Library (Kickstarter-funded, 2013) | https://opengameart.org/content/the-free-firearm-sound-library | CC0 |
| weapons/reload/rifle_reload_airsoft_01.wav | Rifle reload recorded with an airsoft gun | SpringySpringo | https://opengameart.org/content/gun-reload-sounds | CC0 |
| weapons/reload/mag_insert_01-02.wav, single_round_insert.wav | Magazine / round loading | BMacZero | https://opengameart.org/content/gun-reload-sound-effects | CC0 |
| weapons/reload/pistol_reload_full_01.wav | Handgun mag drop, insert, slide rack | zer0_sol | https://opengameart.org/content/handgun-reload-sound-effect | CC0 |
| weapons/reload/bolt_action_clicks.wav | Real bolt-action rifle cycling and other clicks (long file, cut as needed) | LFA | https://opengameart.org/content/equipment-clicks-iii | CC0 |
| footsteps/concrete/step_concrete_01-06.ogg | Footsteps recorded in a subway | GboxMikeFozzy | https://opengameart.org/content/footsteps-0 | CC0 |
| footsteps/metal/step_metal_*.wav | Metal steps on concrete, 96 kHz recording | Thimras | https://opengameart.org/content/metal-footsteps-on-concrete | CC0 |
| impacts/metal_bing/bong/clink/thud_*.wav | Metal impacts (bullet hits on containers) | BMacZero | https://opengameart.org/content/metal-impact-sounds | CC0 |
| impacts/metal_hit_*, wood_hit_*, rock_hit_*.ogg | Recorded breaking / falling / hit sounds | rubberduck | https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx | CC0 |
| explosions/fw_bang_*.ogg, fw_cannon_*.ogg | Recorded firework bangs and cannon-type blasts (grenade / explosion layers) | rubberduck | https://opengameart.org/content/25-cc0-bang-firework-sfx | CC0 |
| explosions/impact_wall_debris.ogg | Heavy hit on a wall with debris | Thimras | https://opengameart.org/content/battle-at-sea | CC0 |
| ambience/sea_waves_01-04.ogg | Ocean waves, Alkai beach (from freesound #18363 by jasinski, extracted by qubodup) | jasinski / qubodup | https://opengameart.org/content/beach-ocean-waves | CC0 |
| ambience/seagull_01-05.ogg | Single seagull calls | Rango Mango | https://opengameart.org/content/solo-seagull-sound-effects | CC0 |
| ambience/outdoor_wind_loop.ogg | Outdoor ambience recording, loop | Kresiek The Furry | https://opengameart.org/content/amb-outside-1 | CC0 |
| ga/*.mp3 (tail_*, whiz*, imp_*, ric*, bodyfall, dist*, firefight, st_grav*, amb_wind, amb_indoor) | Echo tails, bullet fly-bys, impacts, ricochets, body fall, distant gunfire, gravel steps, wind. Cut and normalised in the Gray-arena repo (snd/r); individual Freesound IDs are listed in its CREDITS.md | The Free Firearm Sound Library and Freesound authors | https://opengameart.org/content/the-free-firearm-sound-library · https://freesound.org | CC0 |
| ui/ui_*.ogg | UI clicks, rollovers, switches ("all organic sounds") | Kenney | https://opengameart.org/content/51-ui-sound-effects-buttons-switches-and-clicks | CC0 |

## Fonts — `fonts/`
| File | Source | License |
|---|---|---|
| NotoSansTC-Bold.otf (subset to the characters the game uses, `tools/pipeline/subset_font.py`) | https://github.com/notofonts/noto-cjk | SIL Open Font License 1.1 (`OFL-NotoSansCJK.txt`) |
| Rajdhani-Bold.ttf, Rajdhani-SemiBold.ttf | https://github.com/google/fonts/tree/main/ofl/rajdhani | SIL Open Font License 1.1 (`OFL-Rajdhani.txt`) |
