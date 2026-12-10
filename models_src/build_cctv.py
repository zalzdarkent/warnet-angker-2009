"""Build a detailed 2009 Indonesian warnet box/bullet CCTV camera in Blender.

Coordinate convention (Blender Z-up -> Godot glTF maps (x, y, z) to (x, z, -y)):
  - Wall-mount baseplate back sits FLUSH at y = 0.0 (Godot z = 0.0).
  - Arm and camera extend toward -Y in Blender (Godot +Z, out from the wall into room).
  - Camera body pitches slightly downward (~18 deg) to watch the room below.

Exports directly to models/cctv_cam.glb with embedded 512x512 PBR textures
and material names prefixed with "hp_" so horror_polish.py preserves them.
"""
import math
import os
import sys
import tempfile

import bmesh
import bpy
import mathutils
import numpy as np

OUT_PATH = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "models/cctv_cam.glb"
TEX = 512


def fbm(size, seed, beta=2.0):
    rng = np.random.default_rng(seed)
    f = np.fft.fftfreq(size)
    fx, fy = np.meshgrid(f, f)
    r = np.sqrt(fx * fx + fy * fy)
    r[0, 0] = 1.0
    amp = np.power(r, -beta)
    amp[0, 0] = 0.0
    phase = rng.random((size, size)) * 2 * np.pi
    n = np.real(np.fft.ifft2(amp * np.exp(1j * phase)))
    return (n - n.min()) / (n.max() - n.min() + 1e-9)


def normal_from_height(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    nz = np.ones_like(h)
    ln = np.sqrt(gx * gx + gy * gy + nz * nz)
    return np.stack([-gx / ln * 0.5 + 0.5, -gy / ln * 0.5 + 0.5, nz / ln * 0.5 + 0.5], -1)


def to_image(name, arr, srgb):
    h, w, _ = arr.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(arr, 0.0, 1.0)
    img = bpy.data.images.new(name, w, h, alpha=False)
    img.pixels.foreach_set(rgba.ravel())
    img.update()
    tmp = tempfile.NamedTemporaryFile(suffix=".png", delete=False).name
    img.filepath_raw = tmp
    img.file_format = "PNG"
    img.save()
    img.pack()
    img.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
    os.unlink(tmp)
    return img


def srgb_to_lin(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((max(x, 0.0) + 0.055) / 1.055) ** 2.4 for x in c)


def make_pbr_mat(name, base_srgb, seed, rough_base=0.48, metallic=0.35):
    n1 = fbm(TEX, seed, 2.1)
    fine = fbm(TEX, seed + 17, 0.7)
    dirt = np.clip((n1 - 0.50) * 2.2, 0.0, 1.0)
    alb = np.clip((0.88 - 0.24 * dirt - 0.06 * fine)[..., None] * np.ones(3), 0.08, 1.0)
    nrm = normal_from_height(n1 * 0.5 + fine * 0.5, 2.0)
    rough = np.clip(rough_base + 0.26 * dirt + 0.08 * fine, 0.12, 0.96)
    orm = np.stack([1.0 - 0.3 * dirt, rough, np.full_like(rough, metallic)], -1)

    alb_img = to_image(f"hp_cctv_{name}_alb", alb, True)
    nrm_img = to_image(f"hp_cctv_{name}_nrm", nrm, False)
    orm_img = to_image(f"hp_cctv_{name}_orm", orm, False)

    mat = bpy.data.materials.new(f"hp_cctv_{name}")
    nt = mat.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs[0], out.inputs[0])

    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = alb_img
    tex.extension = "REPEAT"
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 1.0
    mix.inputs[7].default_value = (*srgb_to_lin(base_srgb), 1.0)
    nt.links.new(tex.outputs["Color"], mix.inputs[6])
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])

    orm_n = nt.nodes.new("ShaderNodeTexImage")
    orm_n.image = orm_img
    orm_n.extension = "REPEAT"
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(orm_n.outputs["Color"], sep.inputs[0])
    nt.links.new(sep.outputs[1], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs[2], bsdf.inputs["Metallic"])

    nimg = nt.nodes.new("ShaderNodeTexImage")
    nimg.image = nrm_img
    nimg.extension = "REPEAT"
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.inputs["Strength"].default_value = 0.85
    nt.links.new(nimg.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_emissive_mat(name, color_srgb, strength):
    mat = bpy.data.materials.new(f"hp_emissive_{name}")
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    lin = srgb_to_lin(color_srgb)
    bsdf.inputs["Base Color"].default_value = (*lin, 1.0)
    bsdf.inputs["Emission Color"].default_value = (*lin, 1.0)
    bsdf.inputs["Emission Strength"].default_value = strength
    bsdf.inputs["Roughness"].default_value = 0.2
    return mat


def make_glass_mat():
    mat = bpy.data.materials.new("hp_glass_cctv_lens")
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.015, 0.025, 0.032, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.06
    bsdf.inputs["Metallic"].default_value = 0.1
    return mat


def add_box(name, size, loc, rot_deg, mat, bevel_w=0.004):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = size
    ob.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if bevel_w > 0:
        m = ob.modifiers.new("bev", "BEVEL")
        m.width = bevel_w
        m.segments = 2
        with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
            bpy.ops.object.modifier_apply(modifier=m.name)
    ob.data.materials.append(mat)
    return ob


def add_cyl(name, r, depth, loc, rot_deg, mat, verts=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc)
    ob = bpy.context.active_object
    ob.name = name
    ob.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    ob.data.materials.append(mat)
    return ob


def add_cable(name, pts, r, mat):
    me = bpy.data.meshes.new(name)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    bm = bmesh.new()
    segs = 8
    rings = []
    for i, pt in enumerate(pts):
        p = mathutils.Vector(pt)
        if i < len(pts) - 1:
            t = (mathutils.Vector(pts[i + 1]) - p).normalized()
        else:
            t = (p - mathutils.Vector(pts[i - 1])).normalized()
        up = mathutils.Vector((0, 0, 1)) if abs(t.z) < 0.9 else mathutils.Vector((1, 0, 0))
        u = t.cross(up).normalized()
        v = t.cross(u).normalized()
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            ring.append(bm.verts.new(p + (u * math.cos(a) + v * math.sin(a)) * r))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(segs):
            ns = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][ns], rings[i + 1][ns], rings[i + 1][s]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob.data.materials.append(mat)
    return ob


def build_cctv():
    bpy.ops.wm.read_factory_settings(use_empty=True)

    housing_mat = make_pbr_mat("housing", (0.68, 0.65, 0.58), 601, 0.52, 0.18)   # aged 2009 off-white/beige shell
    dark_metal = make_pbr_mat("bracket", (0.20, 0.21, 0.23), 602, 0.44, 0.50)    # dark steel wall bracket & bezel
    bolt_mat = make_pbr_mat("bolt", (0.45, 0.47, 0.50), 603, 0.35, 0.60)
    cable_mat = make_pbr_mat("cable", (0.12, 0.12, 0.13), 604, 0.82, 0.0)
    lens_glass = make_glass_mat()
    ir_led_mat = make_emissive_mat("ir_led", (0.85, 0.10, 0.08), 0.75)
    rec_led_mat = make_emissive_mat("rec_led", (1.0, 0.14, 0.10), 2.2)

    parts = []

    # 1. Wall-mount baseplate FLUSH at y = 0.0 (thickness extends to y = -0.016)
    parts.append(add_box("wall_plate", (0.115, 0.016, 0.115), (0.0, -0.008, 0.0), (0, 0, 0), dark_metal, 0.003))
    for sx in (-0.042, 0.042):
        for sz in (-0.042, 0.042):
            parts.append(add_cyl(f"bolt_{sx}_{sz}", 0.006, 0.008, (sx, -0.018, sz), (90, 0, 0), bolt_mat, 6))

    # 2. Articulated L-bracket arm extending outward (-Y) & swivel joint
    parts.append(add_cyl("arm_base", 0.022, 0.028, (0.0, -0.026, 0.0), (90, 0, 0), dark_metal, 16))
    parts.append(add_cyl("arm_shaft", 0.014, 0.18, (0.0, -0.115, -0.022), (82, 0, 0), dark_metal, 14))
    parts.append(add_cyl("arm_knuckle", 0.020, 0.042, (0.0, -0.20, -0.036), (0, 90, 0), dark_metal, 16))
    parts.append(add_cyl("arm_riser", 0.015, 0.055, (0.0, -0.20, -0.008), (0, 0, 0), dark_metal, 14))

    # 3. Camera head assembly pitched down 18 deg around pivot (0, -0.20, 0.025)
    pivot = mathutils.Vector((0.0, -0.20, 0.045))
    pitch = mathutils.Euler((math.radians(-18.0), 0.0, 0.0), "XYZ")
    rm = pitch.to_matrix()

    def local_pt(x, y, z):
        return pivot + rm @ mathutils.Vector((x, y, z))

    # Main weatherproof camera body (11.5 x 25 x 9.5 cm)
    parts.append(add_box("cam_body", (0.112, 0.245, 0.092), local_pt(0, -0.02, 0.0), (-18, 0, 0), housing_mat, 0.008))
    # Rear cap plate
    parts.append(add_box("cam_rear_cap", (0.104, 0.014, 0.084), local_pt(0, 0.105, 0.0), (-18, 0, 0), dark_metal, 0.003))
    # Top overhanging sun-visor hood (iconic 2009 CCTV silhouette!)
    parts.append(add_box("sun_hood_top", (0.128, 0.305, 0.012), local_pt(0, -0.045, 0.054), (-18, 0, 0), housing_mat, 0.004))
    for side in (-1.0, 1.0):
        parts.append(add_box(f"sun_hood_side_{'l' if side < 0 else 'r'}", (0.010, 0.295, 0.058), local_pt(side * 0.062, -0.042, 0.028), (-18, 0, 0), housing_mat, 0.003))

    # Front dark face bezel
    parts.append(add_box("front_bezel", (0.104, 0.016, 0.084), local_pt(0, -0.145, 0.0), (-18, 0, 0), dark_metal, 0.003))
    # Protruding stepped lens barrel + recessed optical glass
    parts.append(add_cyl("lens_outer", 0.036, 0.042, local_pt(0, -0.165, 0.0), (72, 0, 0), dark_metal, 24))
    parts.append(add_cyl("lens_inner_ring", 0.026, 0.048, local_pt(0, -0.168, 0.0), (72, 0, 0), bolt_mat, 20))
    parts.append(add_cyl("lens_glass", 0.023, 0.012, local_pt(0, -0.188, 0.0), (72, 0, 0), lens_glass, 20))

    # Ring of 8 subtle red IR night-vision LEDs around lens + bright REC indicator LED
    for i in range(8):
        ang = 2.0 * math.pi * i / 8.0
        lx = math.cos(ang) * 0.031
        lz = math.sin(ang) * 0.031
        parts.append(add_cyl(f"ir_led_{i}", 0.0035, 0.006, local_pt(lx, -0.185, lz), (72, 0, 0), ir_led_mat, 8))
    parts.append(add_cyl("rec_led", 0.0055, 0.008, local_pt(0.038, -0.154, 0.028), (72, 0, 0), rec_led_mat, 10))

    # 4. Coax/power cable looping naturally from rear of camera into wall baseplate
    cable_pts = [
        local_pt(0.018, 0.110, -0.015),
        local_pt(0.022, 0.145, -0.045),
        (0.025, -0.085, -0.068),
        (0.020, -0.040, -0.050),
        (0.015, -0.008, -0.022),
    ]
    parts.append(add_cable("coax_cable", cable_pts, 0.0055, cable_mat))

    # Smooth shading + cube-projected UVs
    for ob in parts:
        for o in bpy.context.scene.objects:
            o.select_set(o is ob)
        bpy.context.view_layer.objects.active = ob
        size = float(np.clip(max(ob.dimensions), 0.08, 0.40))
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.cube_project(cube_size=size, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        bpy.ops.object.shade_smooth(keep_sharp_edges=True)

    os.makedirs(os.path.dirname(os.path.abspath(OUT_PATH)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=OUT_PATH,
        export_format="GLB",
        export_image_format="JPEG",
        export_jpeg_quality=88,
        use_selection=False,
    )
    print(f"BUILT CCTV {OUT_PATH}: {len(parts)} parts, {sum(len(o.data.polygons) for o in parts)} polys")


if __name__ == "__main__":
    build_cctv()
