#!/usr/bin/env bash
# Rebuilds the compact .glb models under assets/models from their sources.
# Needs node + @gltf-transform/cli 4.x (npx gltf-transform).
#   GA   = checkout of github.com/robloxrob05260526/Gray-arena (already
#          optimised CC0 / CC BY models, see assets/CREDITS.md)
#   PH   = folder of original Poly Haven gltf downloads (optional)
# Godot cannot read KHR_mesh_quantization, so every file is dequantized.
set -euo pipefail
GA=${GA:?set GA to the Gray-arena checkout}
PH=${PH:-}
OUT=$(cd "$(dirname "$0")/../.." && pwd)/assets/models
GT=${GT:-npx gltf-transform}

copy() {  # src dst
  mkdir -p "$(dirname "$2")"
  $GT dequantize "$1" "$2" >/dev/null
}

copy "$GA/soldier.glb" "$OUT/soldier/soldier.glb"
copy "$GA/art/op/egret.glb" "$OUT/operators/egret.glb"
for g in ar k47 s98; do copy "$GA/art/g3/$g.glb" "$OUT/guns/fp/$g.glb"; done
for g in ar k47; do copy "$GA/art/g3w/$g.glb" "$OUT/guns/tp/$g.glb"; done
for p in barrel_03 concrete_road_barrier_02 metal_jerrycan propane_tank \
         plastic_crate_02 portable_generator ammo_box wooden_military_crate old_military_crate \
         utility_box_02 medical_box metal_toolbox c_hlamp c_pbox c_shelf c_ext c_cart; do
  copy "$GA/art/m/$p.glb" "$OUT/props/$p.glb"
done
for p in aircon barrier car cement hydrant lamp trash tyre ubox bag; do
  copy "$GA/art/m5/$p.glb" "$OUT/props/m5_$p.glb"
done
for v in v_cont v_ural v_van v_wreck1 v_wreck2 v_burnt1 v_burnt2; do
  copy "$GA/art/m/$v.glb" "$OUT/vehicles/$v.glb"
done
for c in safe_kp safe_heavy tool_red tool_blue wpn_green wpn_case wpn_wood drw_green; do
  copy "$GA/art/c/$c.glb" "$OUT/loot/$c.glb"
done

# Poly Haven props Gray-arena does not have: shrink them the same way
if [ -n "$PH" ]; then
  for p in lifebuoy ocean_buoy small_lpg_tank; do
    $GT optimize "$PH/$p/$p.gltf" "$OUT/props/$p.glb" --compress false \
      --texture-compress webp --texture-size 512 --simplify true --simplify-error 0.002 --join true >/dev/null
  done
fi
