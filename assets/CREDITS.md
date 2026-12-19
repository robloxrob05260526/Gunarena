# Asset credits

Every file under `assets/` comes from an outside source. Nothing here was drawn, modelled or synthesized for this project.
Edits made here are limited to: picking a resolution, trimming/splitting recordings into single takes, adding a short fade-out,
resampling to 48 kHz and converting FLAC/WAV to OGG Vorbis or 16-bit WAV.

All assets are **CC0 1.0 (public domain)** unless a line says otherwise. Attribution is not required, but it is given here anyway.

## Textures — Poly Haven (CC0) — `textures/`
Photoscanned PBR sets. Files per set: `_diff` (albedo, sRGB), `_nor_gl` (OpenGL normal, which Godot uses), `_arm` (R=AO, G=roughness, B=metal) or separate `_rough`/`_ao`/`_metal`.
Source: https://polyhaven.com/a/<name> · License: https://polyhaven.com/license

| Set | Resolution | Suggested use |
|---|---|---|
| [asphalt_02](https://polyhaven.com/a/asphalt_02) | 2k | roads, quay lanes |
| [brown_planks_05](https://polyhaven.com/a/brown_planks_05) | 1k | crates, wooden walls |
| [concrete_floor_worn_001](https://polyhaven.com/a/concrete_floor_worn_001) | 2k | main quay ground |
| [concrete_wall_008](https://polyhaven.com/a/concrete_wall_008) | 1k | warehouse walls |
| [container_side](https://polyhaven.com/a/container_side) | 2k | shipping container walls (corrugated, painted) |
| [corrugated_iron_02](https://polyhaven.com/a/corrugated_iron_02) | 1k | warehouse roofs/walls |
| [cracked_concrete](https://polyhaven.com/a/cracked_concrete) | 2k | damaged ground |
| [dark_planks](https://polyhaven.com/a/dark_planks) | 1k | pier boardwalk |
| [gravel_concrete](https://polyhaven.com/a/gravel_concrete) | 1k | yard edges |
| [metal_grate_rusty](https://polyhaven.com/a/metal_grate_rusty) | 1k | catwalks, drain grates |
| [metal_plate](https://polyhaven.com/a/metal_plate) | 1k | deck plates, walkways |
| [painted_metal_shutter](https://polyhaven.com/a/painted_metal_shutter) | 1k | warehouse roller doors |
| [rusty_corrugated_iron](https://polyhaven.com/a/rusty_corrugated_iron) | 1k | old sheds, rusted containers |
| [rusty_metal_02](https://polyhaven.com/a/rusty_metal_02) | 1k | rusted panels |

## HDRI skies — Poly Haven (CC0) — `hdri/`
| File | Source |
|---|---|
| simons_town_harbour_2k.hdr (main: real harbour, partly cloudy) | https://polyhaven.com/a/simons_town_harbour |
| small_harbor_01_2k.hdr (sunset variant) | https://polyhaven.com/a/small_harbor_01 |
| docklands_01_1k.hdr (overcast docks, light-weight) | https://polyhaven.com/a/docklands_01 |

## Props and weapons — Poly Haven (CC0) — `models/polyhaven/`
glTF 2.0 with 1K textures (diffuse / normal GL / ARM). Source: https://polyhaven.com/a/<name>

[ammo_box](https://polyhaven.com/a/ammo_box), [barrel_03](https://polyhaven.com/a/barrel_03), [bolt_action_rifle_7_62](https://polyhaven.com/a/bolt_action_rifle_7_62), [covered_car](https://polyhaven.com/a/covered_car), [hand_truck](https://polyhaven.com/a/hand_truck), [industrial_pastic_container](https://polyhaven.com/a/industrial_pastic_container), [lifebuoy](https://polyhaven.com/a/lifebuoy), [medical_box](https://polyhaven.com/a/medical_box), [metal_jerrycan](https://polyhaven.com/a/metal_jerrycan), [metal_jerrycan_green](https://polyhaven.com/a/metal_jerrycan_green), [metal_toolbox](https://polyhaven.com/a/metal_toolbox), [modular_chainlink_fence](https://polyhaven.com/a/modular_chainlink_fence), [modular_industrial_pipes_01](https://polyhaven.com/a/modular_industrial_pipes_01), [ocean_buoy](https://polyhaven.com/a/ocean_buoy), [old_military_crate](https://polyhaven.com/a/old_military_crate), [plastic_crate_03](https://polyhaven.com/a/plastic_crate_03), [propane_tank](https://polyhaven.com/a/propane_tank), [service_pistol](https://polyhaven.com/a/service_pistol), [small_lpg_tank](https://polyhaven.com/a/small_lpg_tank), [street_lamp_01](https://polyhaven.com/a/street_lamp_01), [utility_box_01](https://polyhaven.com/a/utility_box_01), [utility_box_02](https://polyhaven.com/a/utility_box_02), [wooden_crate_01](https://polyhaven.com/a/wooden_crate_01), [wooden_crate_02](https://polyhaven.com/a/wooden_crate_02), [wooden_military_crate](https://polyhaven.com/a/wooden_military_crate)

Notes: `service_pistol` and `bolt_action_rifle_7_62` are realistic weapon models. `modular_chainlink_fence` is heavy (~89k tris), so use LODs on mobile.
There is no CC0 photoreal shipping-container model on the allowed sources; build the container from a box mesh using the photoscanned `textures/container_side` set.

## Weapons — `models/weapons/`
| Folder | Asset | Author | Source | License |
|---|---|---|---|---|
| ak_loafbrr | AK rifle (2,670 tris, PBR 1K, includes magazine, bolt, trigger, bullets as separate nodes) | loafbrr | https://opengameart.org/content/ak | CC0 |
| m4a1 | M4A1 assault rifle (FBX + PBR textures: base color, metallic, roughness, normal, height; assign the material in Godot) | nisu, from 3dmodelscc0.com | https://opengameart.org/content/m4a1-assault-rifle | CC0 |

## Characters and animation — Quaternius (CC0) — `models/characters/`
| Folder | Asset | Source |
|---|---|---|
| quaternius_ubc | Universal Base Characters (Standard): `Superhero_Male_FullBody` realistic-proportion male, plus rigged hair, beard and eyebrows | https://quaternius.com/packs/universalbasecharacters.html (copy taken from the free Standard zip as mirrored in github.com/kirbycope/godot-3d-player-controller-v2) |
| quaternius_ual | Universal Animation Library (Standard), Godot glTF export: 46 clips on the same rig, including Idle, Walk, Jog, Sprint, Crouch idle/move, Pistol idle/aim/shoot/reload, Hit_Chest, Hit_Head, Death01, Roll, Jump | https://quaternius.com/packs/universalanimationlibrary.html (mirror: github.com/J-Ponzo/gltf-universal-animation-library) |

Both use the same humanoid skeleton, so the animations play on the character directly (or retarget via SkeletonProfileHumanoid).
The free version has pistol animations but no rifle-specific set.

## Sound effects — `sfx/`
All are real recordings unless noted.

| Folder / files | What | Author | Source | License |
|---|---|---|---|---|
| weapons/ak47, m4 (AR-15), pistol (Walther PPQ, M1911), shotgun (Benelli Nova), sniper (Tikka T3), smg (Carl Gustav M45) — `*_shot_near_NN.wav`, `*_shot_mid_NN.wav` | Real firearm recordings, 96 kHz originals, each take split into its own clip. "near" = beside the shooter, "mid" = mid distance (use for enemy/distant fire) | The Free Firearm Sound Library (Kickstarter-funded, 2013) | https://opengameart.org/content/the-free-firearm-sound-library | CC0 |
| weapons/reload/rifle_reload_airsoft_01.wav | Rifle reload recorded with an airsoft gun | SpringySpringo | https://opengameart.org/content/gun-reload-sounds | CC0 |
| weapons/reload/mag_insert_01-02.wav, single_round_insert.wav | Magazine / round loading | BMacZero | https://opengameart.org/content/gun-reload-sound-effects | CC0 |
| weapons/reload/pistol_reload_full_01.wav | Handgun mag drop, insert, slide rack | zer0_sol | https://opengameart.org/content/handgun-reload-sound-effect | CC0 |
| weapons/reload/bolt_action_clicks.wav | Real bolt-action rifle cycling and other clicks (long file, cut as needed) | LFA | https://opengameart.org/content/equipment-clicks-iii | CC0 |
| footsteps/concrete/step_concrete_01-06.ogg | Footsteps recorded in a subway | GboxMikeFozzy | https://opengameart.org/content/footsteps-0 | CC0 |
| footsteps/metal/step_metal_*.wav | Metal steps on concrete, 96 kHz recording | Thimras | https://opengameart.org/content/metal-footsteps-on-concrete | CC0 |
| impacts/metal_bing/bong/clink/thud_*.wav | Metal impacts (bullet hits on containers) | BMacZero | https://opengameart.org/content/metal-impact-sounds | CC0 |
| impacts/metal_hit_*, wood_hit_*, rock_hit_*, glass_breaking_*, wood_breaking_*, metal_falling_*.ogg | Recorded breaking / falling / hit sounds | rubberduck | https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx | CC0 |
| explosions/fw_bang_*.ogg, fw_cannon_*.ogg | Recorded firework bangs and cannon-type blasts (grenade / explosion layers) | rubberduck | https://opengameart.org/content/25-cc0-bang-firework-sfx | CC0 |
| explosions/impact_wall_debris.ogg | Heavy hit on a wall with debris | Thimras | https://opengameart.org/content/battle-at-sea | CC0 |
| ambience/sea_waves_01-04.ogg | Ocean waves, Alkai beach (from freesound #18363 by jasinski, extracted by qubodup) | jasinski / qubodup | https://opengameart.org/content/beach-ocean-waves | CC0 |
| ambience/seagull_01-05.ogg | Single seagull calls | Rango Mango | https://opengameart.org/content/solo-seagull-sound-effects | CC0 |
| ambience/outdoor_wind_loop.ogg | Outdoor ambience recording, loop | Kresiek The Furry | https://opengameart.org/content/amb-outside-1 | CC0 |
| ui/ui_*.wav | UI clicks, rollovers, switches ("all organic sounds") | Kenney | https://opengameart.org/content/51-ui-sound-effects-buttons-switches-and-clicks | CC0 |

## Fonts — `fonts/`
| File | Source | License |
|---|---|---|
| NotoSansTC-Bold.otf | https://github.com/notofonts/noto-cjk | SIL Open Font License 1.1 (`OFL-NotoSansCJK.txt`) |
| Rajdhani-Bold.ttf, Rajdhani-SemiBold.ttf | https://github.com/google/fonts/tree/main/ofl/rajdhani | SIL Open Font License 1.1 (`OFL-Rajdhani.txt`) |
