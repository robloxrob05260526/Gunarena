#!/usr/bin/env bash
# Fetches the Microsoft Rocketbox soldiers (MIT) used for operators and enemies
# and writes assets/models/rocketbox/military_male_XX.glb.
#   source: https://github.com/microsoft/Microsoft-Rocketbox (Professions/Military_Male_XX),
#   glb conversion from https://models.codelove.in/models/military-male-XX/
# Only the uniform albedo stays at 1024 px (normals, head and helmet
# go to 512, small props to 256), everything is dequantized (Godot cannot read
# KHR_mesh_quantization) and the clavicles are reparented (rb_reparent.py).
# Then run tools/import/bake_ga_anims.gd to rebake assets/anim/rbXX_rifle.res.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=$HERE/../../assets/models/rocketbox
GT=${GT:-npx -y @gltf-transform/cli@4}
TMP=$(mktemp -d)
mkdir -p "$OUT"
for i in 01 03 04; do
  curl -sfL -o "$TMP/$i.glb" "https://models.codelove.in/models/military-male-$i.glb"
  $GT resize "$TMP/$i.glb" "$TMP/$i.r.glb" --width 512 --height 512 --pattern "*normal*" >/dev/null
  for p in "*head_color*" "*helmet_color*"; do
    $GT resize "$TMP/$i.r.glb" "$TMP/$i.r.glb" --width 512 --height 512 --pattern "$p" >/dev/null
  done
  for p in "*knife_color*" "*pistol_color*"; do
    $GT resize "$TMP/$i.r.glb" "$TMP/$i.r.glb" --width 256 --height 256 --pattern "$p" >/dev/null
  done
  $GT dequantize "$TMP/$i.r.glb" "$TMP/$i.d.glb" >/dev/null
  python3 -I "$HERE/rb_reparent.py" "$TMP/$i.d.glb" "$OUT/military_male_$i.glb"
done
rm -rf "$TMP"
