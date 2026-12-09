"""Post-process Sand3D GLB exports in headless Blender.

Cleans duplicate verts / degenerate faces, fixes normals and generates a UV map
so the assets are game-ready and texture-ready.

Usage:
  blender -b --factory-startup -P models_src/clean_glb.py -- models/*.glb
"""
import os
import sys

import bmesh
import bpy


def clean(path: str) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)

    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for ob in meshes:
        me = ob.data
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges)
        zero_faces = [f for f in bm.faces if f.calc_area() < 1e-9]
        if zero_faces:
            bmesh.ops.delete(bm, geom=zero_faces, context="FACES")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()

        if not me.uv_layers:
            me.uv_layers.new(name="UVMap")
        for o in bpy.context.scene.objects:
            o.select_set(o is ob)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.02)
        bpy.ops.object.mode_set(mode="OBJECT")

    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=False)
    print(f"CLEANED {os.path.basename(path)} ({len(meshes)} meshes)")


paths = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for p in paths:
    if os.path.isfile(p):
        clean(p)
