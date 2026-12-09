#!/usr/bin/env sh
# Rebuild every 3D asset: Sand3D geometry -> Blender mesh cleanup + UVs.
set -e
cd "$(dirname "$0")/.."
"$HOME/.local/share/sand3d/.venv/bin/python" models_src/build_assets.py
blender -b --factory-startup -P models_src/clean_glb.py -- models/*.glb
