#!/usr/bin/env sh
# Rebuild every 3D asset: Sand3D geometry -> Blender mesh cleanup + UVs.
set -e
cd "$(dirname "$0")/.."
"$HOME/.local/share/sand3d/.venv/bin/python" models_src/build_assets.py
blender -b --factory-startup -P models_src/clean_glb.py -- models/*.glb
blender -b --factory-startup -P models_src/build_human_npc.py -- models/customer_npc.glb
blender -b --factory-startup -P models_src/build_cctv.py -- models/cctv_cam.glb
blender -b --factory-startup -P models_src/build_ac_unit.py -- models/ac_unit.glb
blender -b --factory-startup -P models_src/build_ghost_entity.py -- models/ghost_entity.glb
blender -b --factory-startup -P models_src/horror_polish.py -- models/*.glb
