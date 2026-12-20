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

## Decals — ambientCG (CC0) — `textures/decals/`
| File | ambientCG asset |
|---|---|
| line_edge.webp | RoadLines020C |
| line_dash.webp | RoadLines030C |
| crosswalk.webp | RoadLines035B |
| asphalt_damage.webp | AsphaltDamage001 |
| stain_a.webp / stain_b.webp / stain_c.webp | Leaking004 / Leaking001 / Leaking003 |
| manhole.webp | ManholeCover009 |

Source: https://ambientcg.com (CC0 1.0), resized to 512 px.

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

### Soldiers — `models/rocketbox/military_male_{01,03,04}.glb` (MIT)
Microsoft Rocketbox avatars "Military_Male_01/03/04", Copyright (c) 2020 Microsoft, MIT License
(https://github.com/microsoft/Microsoft-Rocketbox). glb conversion via https://models.codelove.in/.
Changes: textures resized, clavicles reparented, rebuilt by `tools/pipeline/build_rocketbox.sh`.

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions: The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

### Soldier animation — `anim/rbXX_rifle.res`
Rifle idle / walk / jog / sprint / crouch / death clips from Gray-arena (art/anim/soldier_anim.json,
keyed on the Mixamo skeleton of "Modern Soldier" by Blue Spirit, https://sketchfab.com/3d-models/modern-soldier-358b4fb07f0146cb9b9063342db5897a, CC BY 4.0),
transferred onto the Rocketbox skeletons by `tools/import/bake_ga_anims.gd`.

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

## Item icons — `ui/items/`

Copied (downscaled to 256 px) from the owner's own project [Gray-arena](https://github.com/robloxrob05260526/Gray-arena) `art/i/`, which renders them from 3D models. Gun icons come from these CC BY 4.0 Sketchfab models:

| Item | Model | Author | Source |
|---|---|---|---|
| ar | HK 416 A7 (free download) | r4m (r4m) | https://sketchfab.com/3d-models/hk-416-a7-free-download-a16768f0ffa24737a4fe324a411cfbd9 |
| s98 | M24 Sniper Rifle - Custom Scope | M37_R (ahmettanju.2013) | https://sketchfab.com/3d-models/m24-sniper-rifle-custom-scope-84b72eaf37a54ecb945017e3955455a0 |
| k47 | AKM Assault Rifle (Game Ready Model) | kennethtzh (kennethtzh) | https://sketchfab.com/3d-models/akm-assault-rifle-game-ready-model-8b6ce77441f8446786e0680d61d327db |

The rest, as recorded in Gray-arena's CREDITS.md (paths there are `art/i/`):

### Gun inventory icons (art/i/<gun>.webp)

Rendered from the CC BY gun models listed above.

### Helmet / armor icons (art/i/h4–h6, a5, a6)

Rendered from Sketchfab models, CC BY 4.0:

| Item | Model | Author | Source |
|---|---|---|---|
| h4 | Tactical Helmet with Headset (Game-Ready) | Exactly (txyrm70) | https://sketchfab.com/3d-models/tactical-helmet-with-headset-game-ready-82adf376164f4d99a4e0b2949930e2ad |
| h5 | V.I.P.R Tactical Helmet System | KallMor (kallmor) | https://sketchfab.com/3d-models/vipr-tactical-helmet-system-0dca440a0d8649aabb1de9ca5b5f2d35 |
| h6 | Spetsnaz Ballistic Helmet // Concept | KPrenders (kp_renders) | https://sketchfab.com/3d-models/spetsnaz-ballistic-helmet-concept-469cb9a13815463ea03fd93eb90f6c4f |
| a5 | Modern Tactical Vest / Plate Carrier | Exactly (txyrm70) | https://sketchfab.com/3d-models/modern-tactical-vest-plate-carrier-abe8e567ae72431384ee7535845b6f45 |
| a6 | Military Armor 3D Model | Exactly (txyrm70) | https://sketchfab.com/3d-models/military-armor-3d-model-7cab57de2b844a60a43af4fd8b61a4a4 |

### Collectible icons (art/i/pliers, bulb, cans, gmask, dwatch, mmeter, goblet, binoc, radio, compass, ccase, laptop, pwatch, vcam, dagger, bronze, bust, moonr, spinst)

Rendered from Poly Haven CC0 models (https://polyhaven.com/models): pliers, lightbulb_01, russian_food_cans_01, old_gas_mask, digital_wrist_watch, retro_multimeter, brass_goblets, binoculars, vintage_radio_transceiver, seadogs_compass, cigarette_case, classic_laptop, vintage_pocket_watch, vintage_video_camera, ornate_medieval_dagger, bronze_whale_statue, marble_bust_01, moon_rock_01, vintage_spacecraft_instrument.

### Ammo icons (art/i/am_*.webp)

Procedural cartridges (three.js lathe geometry), made for this game.

### Item icons (art/i/*.webp, rendered from 3D models)

Rendered in three.js with studio lighting. Sketchfab models are CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/); Poly Haven models are CC0. Changes: parts isolated, recoloured where noted (jade, phase), rendered to 2D.

| Icon(s) | Model | Author | Source | License |
|---|---|---|---|---|
| a1 | Vest | eKross | https://sketchfab.com/3d-models/vest-a1a17b557c464838b9e770d3d5099d54 | CC BY |
| a2 | Combat Vest | csheffield | https://sketchfab.com/3d-models/combat-vest-ce92c014efd140deb6e918b3c59bf539 | CC BY |
| a3 | Modern Tactical Vest / Plate Carrier | txyrm70 | https://sketchfab.com/3d-models/modern-tactical-vest-plate-carrier-abe8e567ae72431384ee7535845b6f45 | CC BY |
| a4 | Tactical Plate Carrier Vest - Game Ready | txyrm70 | https://sketchfab.com/3d-models/tactical-plate-carrier-vest-game-ready-3b51e6329dbb4b0aa14e43f12eb6c42a | CC BY |
| ag | Low-Poly Magpul AFG | notcplkerry | https://sketchfab.com/3d-models/low-poly-magpul-afg-a92a52cbb5854f7c8e33507f579073f7 | CC BY |
| antib | Medicines | person-x | https://sketchfab.com/3d-models/medicines-c071c69e73b0495692703cae47d21611 | CC BY |
| arep | Tactical Pouch, #PBR# | yronthal | https://sketchfab.com/3d-models/tactical-pouch-pbr-e1a44f3ce11b4adfa6cd65270db3b767 | CC BY |
| b1 | Old Soviet Backpack | twilightfox | https://sketchfab.com/3d-models/old-soviet-backpack-bb89dfa7ec13478e85645497dfeafdcd | CC BY |
| b2 | military_backpack_-_italian_army__-_free | inreality | https://sketchfab.com/3d-models/military-backpack---italian-army----free-2b4e4303a4ec42f69c3c91c16ea72828 | CC BY |
| b3 | Tactical Backpack 1T | yronthal | https://sketchfab.com/3d-models/tactical-backpack-1t-62728f54804a4c5fa082bf0fed4f49e3 | CC BY |
| band | Worn bandages | sousinho | https://sketchfab.com/3d-models/worn-bandages-4de901157af74589b7e30156797d2e8b | CC BY |
| cigar | Red Dot Cigar Box | IUI-UniversityLibrary | https://sketchfab.com/3d-models/red-dot-cigar-box-bf5152c1f1fc44f4a81dbca1d502304c | CC BY |
| core | Sci Fi Power Cell | roger.soucy | https://sketchfab.com/3d-models/sci-fi-power-cell-814eedf8b7b345948d733f4f923cbecf | CC BY |
| drone | Quadrocopter 2 | yanix | https://sketchfab.com/3d-models/quadrocopter-2-6885c5f1a68148e1b2b3a4f69b8b3d70 | CC BY |
| gold | Gold Bar Single | arpitsaini003 | https://sketchfab.com/3d-models/gold-bar-single-07cee58f90b64f8195f0279e97dea53e | CC BY |
| gpu | GeForce 256 GPU | TymonG | https://sketchfab.com/3d-models/geforce-256-gpu-bd441b3653fa425e9fc80c931aa3cbd6 | CC BY |
| gren | M69 Frag Grenade | rileylewandowski | https://sketchfab.com/3d-models/m69-frag-grenade-e94d90f68bdb4fd68d7a0aac6d9c5dd0 | CC BY |
| battery | Battery 12v DC | LtxxwSibeRia | https://sketchfab.com/3d-models/battery-12v-dc-4f2331084ef24a759580091ff7575fc0 | CC BY |
| chip | Circuit Board TI | vanart | https://sketchfab.com/3d-models/circuit-board-ti-1f42057bfd3a4a7da383f935576268bb | CC BY |
| h2 | PBR Tactical Helmet | simoncoenen | https://sketchfab.com/3d-models/pbr-tactical-helmet-ad5de2de22af429cbcaf2a96e3520b80 | CC BY |
| h3 | altyn_helmet | B4_Cobra | https://sketchfab.com/3d-models/altyn-helmet-f29ab6e7e9684411b82125d3ae5154f6 | CC BY |
| heart | Realistic Human Heart | neshallads | https://sketchfab.com/3d-models/realistic-human-heart-3f8072336ce94d18b3d0d055a1ece089 | CC BY |
| ifak | Tactical FIRST AID KIT | ruskoschey | https://sketchfab.com/3d-models/tactical-first-aid-kit-011c33c121284bc88bb765a85511dae1 | CC BY |
| jade | Open Source Buddha | norgeotloic | https://sketchfab.com/3d-models/open-source-buddha-98fcee769d8040f8a86b9e58e60f76db | CC BY |
| laser | Zenitco / Зенит Perst 4 Laser Sight Attachment | valterjherson1 | https://sketchfab.com/3d-models/zenitco-perst-4-laser-sight-attachment-3ebaa8bc75c34a538f4dd28e33eda119 | CC BY |
| h1 | M1 Helmet | Efarys | https://sketchfab.com/3d-models/m1-helmet-6131ae334da74d279af337839fddee22 | CC BY |
| hdd | SSD NoName Sata | hlupich | https://sketchfab.com/3d-models/ssd-noname-sata-5a182a80361f407e965adaaee077e3cd | CC BY |
| morph | Autoinjector | MilchFrische | https://sketchfab.com/3d-models/autoinjector-e426b178833847919a1ba24381d0066b | CC BY |
| stim | Medical Syringe | AlexOlTroi | https://sketchfab.com/3d-models/medical-syringe-22e711221a094a48a6ffe826d3fd6185 | CC BY |
| nvg | AB NightVision Goggle | Netraraj | https://sketchfab.com/3d-models/ab-nightvision-goggle-b5e66700ecad4bcfb86d08298b66252b | CC BY |
| pain | Pill Bottle | stfuaahil | https://sketchfab.com/3d-models/pill-bottle-c5bfdf003ead4c4793f4e9b93a9b1b79 | CC BY |
| phase | Ice Cluster2 (free) | chrismartin1337 | https://sketchfab.com/3d-models/ice-cluster2-free-eb83bbed188e47bf9910b08e41e2956b | CC BY |
| satphone | Portable Radio – Walkie Talkie (Dual Band) | oblivionhero | https://sketchfab.com/3d-models/portable-radio-walkie-talkie-dual-band-0b44c0e7c01c4ba883d748640c022d8e | CC BY |
| screw | Nuts And Bolts | ryankingart | https://sketchfab.com/3d-models/nuts-and-bolts-12be63d7149444a69ccc6ab81f52439d | CC BY |
| surg | SURGICAL INSTRUMENT | ferofluid | https://sketchfab.com/3d-models/surgical-instrument-2971a44d334b45ff926792e92a6bcee7 | CC BY |
| tablet | Scifi Tablet | Blender3D | https://sketchfab.com/3d-models/scifi-tablet-dc7caedb09dc4e6aa6f9cf9da045a323 | CC BY |
| tape | Duct Tape | kuroderuta | https://sketchfab.com/3d-models/duct-tape-cc5c8dfdcad44c6d83c0c197d5d24f77 | CC BY |
| usb | USB Flash Drive | artikdev | https://sketchfab.com/3d-models/usb-flash-drive-b7cfb7e2809e4c64afb713140c982489 | CC BY |
| energy | HexaBerry Soda Cans | hexabear2020 | https://sketchfab.com/3d-models/hexaberry-soda-cans-96aa6a20264848ab9c5be2478594ec44 | CC BY |
| ammo | ammo_box | Poly Haven | https://polyhaven.com/a/ammo_box | CC0 |
| board | circuit_board | Poly Haven | https://polyhaven.com/a/circuit_board | CC0 |
| bottle | wine_bottles_01 | Poly Haven | https://polyhaven.com/a/wine_bottles_01 | CC0 |
| camera | Camera_01 | Poly Haven | https://polyhaven.com/a/Camera_01 | CC0 |
| cig | cigarette_pack | Poly Haven | https://polyhaven.com/a/cigarette_pack | CC0 |
| fuel | metal_jerrycan | Poly Haven | https://polyhaven.com/a/metal_jerrycan | CC0 |
| docs | binder_notebook | Poly Haven | https://polyhaven.com/a/binder_notebook | CC0 |
| lighter | vintage_lighter | Poly Haven | https://polyhaven.com/a/vintage_lighter | CC0 |
| med | medical_box | Poly Haven | https://polyhaven.com/a/medical_box | CC0 |
| statue | horse_statue_01 | Poly Haven | https://polyhaven.com/a/horse_statue_01 | CC0 |
| vase | antique_ceramic_vase_01 | Poly Haven | https://polyhaven.com/a/antique_ceramic_vase_01 | CC0 |

### Item icons, 2026-12-10 realism pass (art/i/*.webp)

Rendered in three.js (tools/pipeline/icons, cfg.json). Sketchfab models are CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Changes: parts isolated, phone screen blanked, rendered to 2D. `lbar`, `sbar`, `hstop` are procedural (made for this game, icon2.html PROC).

| Icon | Model | Author | Source |
|---|---|---|---|
| cpu | 3D PBR Quantum GenX3 Processor / CPU (Imaginary) | mustafaozgen | https://sketchfab.com/3d-models/3d-pbr-quantum-genx3-processor-cpu-imaginary-a50bafa2d9914caa9bf185cd16e6935f |
| gren | M67 | Firewarden | https://sketchfab.com/3d-models/m67-52dc34ff97984927b0322326e3171467 |
| sample | Blood tube vacutainer | sinnervoncrawsz | https://sketchfab.com/3d-models/blood-tube-vacutainer-f8ab14f2d03d475285637e10e5b5133d |
| vg | ALFA mod 4 RIOT | heavypayload | https://sketchfab.com/3d-models/alfa-mod-4-riot-a3d66ae7c690404cacc07ddc63fa3b21 |
| hstock | MAB GEN2 stock | heavypayload | https://sketchfab.com/3d-models/mab-gen2-stock-f8b712a315254354963e9713e6e3a9ed |
| lstock | Zenitco PT-1 Stock Lowpoly | valterjherson1 | https://sketchfab.com/3d-models/zenitco-pt-1-stock-lowpoly-1-cf00001c4bdb4b0382d63dfa0a0adef0 |
| thermal | FLIR E5 | rubiez | https://sketchfab.com/3d-models/flir-e5-c5c37e8cd607424fbdb06c7ae2924924 |
| morph | Morphine Auto Injector | doodyk2019 | https://sketchfab.com/3d-models/morphine-auto-injector-338fcd5ea9de466ab71641ff9f528724 |
| phone | Cell Phone | MattGilchrist | https://sketchfab.com/3d-models/cell-phone-793b092deff04d9fae3a368230bbc06f |
| energy | Beer can | illusive_skarwing | https://sketchfab.com/3d-models/beer-can-b3257907af8248ab99cd27ff8c6a86d1 |


## Lobby

The lobby operator is the Rocketbox soldier 04 above. Lobby layout and colours follow the Gray-arena lobby. `ui/map_harbor.jpg` is an in-game render.

## Fonts — `fonts/`
| File | Source | License |
|---|---|---|
| NotoSansTC-Bold.otf (subset to the characters the game uses, `tools/pipeline/subset_font.py`) | https://github.com/notofonts/noto-cjk | SIL Open Font License 1.1 (`OFL-NotoSansCJK.txt`) |
| Rajdhani-Bold.ttf, Rajdhani-SemiBold.ttf | https://github.com/google/fonts/tree/main/ofl/rajdhani | SIL Open Font License 1.1 (`OFL-Rajdhani.txt`) |
