"""Build a terrifying stylized indie-horror 3D ghost entity in Blender.

Coordinate convention (Blender Z-up -> Godot glTF maps (x, y, z) to (x, z, -y)):
  - Standing entity: feet/shroud bottom at z = 0.0, eye level at z = 1.64 m
    (aligned with the first-person player camera height!).
  - Faces +Y in Blender (= -Z in Godot), so Godot's look_at(player_pos, Vector3.UP)
    aims the screaming face and reaching claws STRAIGHT at the player's camera!

Exports directly to models/ghost_entity.glb with embedded 512x512 PBR textures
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

OUT_PATH = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "models/ghost_entity.glb"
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


def make_pbr_mat(name, base_srgb, kind, seed, rough_base=0.72):
    n1 = fbm(TEX, seed, 2.2)
    n2 = fbm(TEX, seed + 11, 1.2)
    fine = fbm(TEX, seed + 23, 0.65)
    uu = np.tile(np.linspace(0, 1, TEX, endpoint=False), (TEX, 1))
    vv = uu.T

    if kind == "corpse":
        # Pale ashen corpse skin with dark veins, bruises & dried blood streaks
        bruise = np.clip((n1 - 0.55) * 2.5, 0.0, 1.0)
        blood = np.clip((n2 - 0.72) * 3.8, 0.0, 1.0)
        base = (0.90 - 0.28 * bruise - 0.08 * fine)[..., None] * np.array([0.92, 0.94, 0.90])
        blood_c = np.array([0.38, 0.05, 0.04])
        alb = base * (1.0 - 0.65 * blood[..., None]) + blood_c * (0.65 * blood[..., None])
        height = n1 * 0.4 + fine * 0.6
        rough = np.clip(0.55 + 0.25 * bruise - 0.2 * blood, 0.25, 0.92)
        ns = 1.6
    elif kind == "shroud":
        # Tattered filthy burial cloth with soot & dried blood stains
        weave = 0.5 + 0.25 * np.sin(uu * 2 * np.pi * 80) * np.sin(vv * 2 * np.pi * 80)
        grime = np.clip((n1 - 0.42) * 2.2, 0.0, 1.0)
        blood = np.clip((n2 - 0.70) * 3.2, 0.0, 1.0)
        base = (0.78 + 0.16 * weave - 0.42 * grime)[..., None] * np.array([0.85, 0.82, 0.76])
        blood_c = np.array([0.28, 0.04, 0.03])
        alb = base * (1.0 - 0.7 * blood[..., None]) + blood_c * (0.7 * blood[..., None])
        height = weave * 0.5 + n1 * 0.5
        rough = np.clip(0.92 + 0.06 * grime, 0.80, 0.98)
        ns = 2.4
    else:  # hair
        strands = 0.5 + 0.35 * np.sin((uu + (n1 - 0.5) * 0.12) * 2 * np.pi * 110)
        alb = (0.65 + 0.35 * strands)[..., None] * np.ones(3)
        height = strands * 0.8 + fine * 0.2
        rough = np.clip(0.50 + 0.22 * (1.0 - strands), 0.35, 0.85)
        ns = 2.6

    alb = np.clip(alb, 0.03, 1.0)
    nrm = normal_from_height(height, ns)
    orm = np.stack([np.ones_like(rough), rough, np.zeros_like(rough)], -1)

    alb_img = to_image(f"hp_ghost_{name}_alb", alb, True)
    nrm_img = to_image(f"hp_ghost_{name}_nrm", nrm, False)
    orm_img = to_image(f"hp_ghost_{name}_orm", orm, False)

    mat = bpy.data.materials.new(f"hp_ghost_{name}")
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
    nmap.inputs["Strength"].default_value = 1.0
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


def make_void_mat():
    mat = bpy.data.materials.new("hp_ghost_void")
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.004, 0.003, 0.004, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.95
    return mat


def loft_tube(name, rings, mat, cap_ends=True, segs=18, subsurf=1, tatter_bottom=False):
    me = bpy.data.meshes.new(name)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)

    bm = bmesh.new()
    ring_verts = []
    for r_idx, (cx, cy, cz, rx, ry, rxd, ryd, rzd) in enumerate(rings):
        rot = mathutils.Euler((math.radians(rxd), math.radians(ryd), math.radians(rzd)), "XYZ").to_matrix()
        center = mathutils.Vector((cx, cy, cz))
        vs = []
        for i in range(segs):
            ang = 2.0 * math.pi * i / segs
            # Organic fabric folds or tattered bottom hem
            fold = 1.0 + (0.08 * math.sin(ang * 5.0 + r_idx * 0.7) if tatter_bottom else 0.0)
            dz = (0.06 * math.sin(ang * 7.0) if (tatter_bottom and r_idx == 0) else 0.0)
            p = mathutils.Vector((math.cos(ang) * rx * fold, math.sin(ang) * ry * fold, dz))
            vs.append(bm.verts.new(center + rot @ p))
        ring_verts.append(vs)

    for r in range(len(ring_verts) - 1):
        a, b = ring_verts[r], ring_verts[r + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((a[i], a[ni], b[ni], b[i]))

    if cap_ends:
        c0 = sum((v.co for v in ring_verts[0]), mathutils.Vector()) / segs
        p0 = bm.verts.new(c0)
        for i in range(segs):
            bm.faces.new((ring_verts[0][(i + 1) % segs], ring_verts[0][i], p0))
        c1 = sum((v.co for v in ring_verts[-1]), mathutils.Vector()) / segs
        p1 = bm.verts.new(c1)
        for i in range(segs):
            bm.faces.new((ring_verts[-1][i], ring_verts[-1][(i + 1) % segs], p1))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()

    if subsurf > 0:
        mod = ob.modifiers.new("sub", "SUBSURF")
        mod.levels = subsurf
        mod.render_levels = subsurf
        with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
            bpy.ops.object.modifier_apply(modifier=mod.name)

    ob.data.materials.append(mat)
    return ob


def add_ellipsoid(name, center, scale, rot_deg, mat, u=14, v=10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=u, ring_count=v, radius=1.0, location=center)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = scale
    ob.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    ob.data.materials.append(mat)
    return ob


def build_ghost():
    bpy.ops.wm.read_factory_settings(use_empty=True)

    corpse_mat = make_pbr_mat("corpse", (0.52, 0.54, 0.50), "corpse", 901, 0.68)
    shroud_mat = make_pbr_mat("shroud", (0.13, 0.12, 0.12), "shroud", 902, 0.96)
    hair_mat = make_pbr_mat("hair", (0.025, 0.025, 0.03), "hair", 903, 0.65)
    void_mat = make_void_mat()
    pupil_mat = make_emissive_mat("pupil", (1.0, 0.88, 0.80), 2.4)
    tooth_mat = make_pbr_mat("tooth", (0.62, 0.56, 0.44), "corpse", 904, 0.45)

    parts = []

    # 1. Tall gaunt tattered burial shroud / body (z = 0.08 .. 1.46, hunched slightly forward +Y)
    shroud_rings = [
        (0.0, -0.02, 0.08, 0.28, 0.20, 0, 0, 0),
        (0.0, -0.01, 0.45, 0.23, 0.16, 0, 0, 0),
        (0.0,  0.00, 0.85, 0.17, 0.13, -3, 0, 0),
        (0.0,  0.02, 1.18, 0.18, 0.12, -8, 0, 0),
        (0.0,  0.05, 1.38, 0.21, 0.11, -12, 0, 0),
        (0.0,  0.07, 1.46, 0.08, 0.07, -10, 0, 0),
    ]
    parts.append(loft_tube("ghost_shroud", shroud_rings, shroud_mat, cap_ends=False, segs=22, subsurf=1, tatter_bottom=True))

    # Gaunt elongated neck leaning forward (+Y)
    neck_rings = [
        (0.0, 0.06, 1.43, 0.048, 0.048, -12, 0, 0),
        (0.0, 0.10, 1.56, 0.040, 0.042, -16, 0, 0),
    ]
    parts.append(loft_tube("ghost_neck", neck_rings, corpse_mat, cap_ends=True, segs=12, subsurf=1))

    # 2. Terrifying gaunt elongated screaming head facing +Y (eye level z = 1.65 m)
    head_pos = mathutils.Vector((0.0, 0.12, 1.65))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=20, radius=1.0, location=(0, 0, 0))
    head = bpy.context.active_object
    head.name = "ghost_head"
    me = head.data
    for vert in me.vertices:
        x, y, z = vert.co.x, vert.co.y, vert.co.z
        # Elongated gaunt skull proportions
        nx = x * 0.084
        ny = y * 0.104
        nz = z * 0.138
        # Sunken gaunt cheeks (mid-lower sides)
        if y > 0.1 and -0.45 < z < 0.05 and abs(x) > 0.35:
            nx *= 0.84
        # Unnaturally stretched dropped screaming jaw at bottom-front (+Y, z < -0.2)
        if z < -0.15:
            t = (-z - 0.15) / 0.85
            nz -= 0.045 * t  # elongated dropped jaw!
            nx *= (1.0 - 0.28 * t)
        # Deep sunken eye sockets (+Y front, z ~ 0.08..0.32)
        if y > 0.55 and 0.04 < z < 0.30 and 0.14 < abs(x) < 0.56:
            ny -= 0.032
        # Deeply recessed gaping screaming mouth cavity (+Y front, z ~ -0.70..-0.12)
        if y > 0.58 and -0.72 < z < -0.10 and abs(x) < 0.44:
            mx = max(0.0, 1.0 - (abs(x) / 0.44) ** 2)
            mz = max(0.0, 1.0 - ((z + 0.41) / 0.31) ** 2)
            ny -= 0.048 * mx * mz
        # Sharp bony brow ridge & nose bridge
        if y > 0.65 and 0.28 < z < 0.42 and abs(x) < 0.60:
            ny += 0.010
        if y > 0.72 and -0.10 < z < 0.16 and abs(x) < 0.14:
            ny += 0.014 * (1.0 - abs(x) / 0.14)
        vert.co = mathutils.Vector((nx, ny, nz))
    me.update()
    head.location = head_pos
    head.data.materials.append(corpse_mat)
    parts.append(head)

    # Pitch-black hollow eye sockets + tiny piercing glowing pupils staring straight at camera (+Y)
    for side in (-1.0, 1.0):
        tag = "l" if side < 0 else "r"
        parts.append(add_ellipsoid(f"eye_void_{tag}", head_pos + mathutils.Vector((side * 0.033, 0.088, 0.024)), (0.022, 0.018, 0.024), (0, 0, 0), void_mat, 14, 10))
        parts.append(add_ellipsoid(f"eye_pupil_{tag}", head_pos + mathutils.Vector((side * 0.033, 0.105, 0.024)), (0.0052, 0.004, 0.0052), (0, 0, 0), pupil_mat, 10, 8))

    # Pitch-black screaming mouth interior + jagged teeth rows
    parts.append(add_ellipsoid("mouth_void", head_pos + mathutils.Vector((0.0, 0.086, -0.068)), (0.038, 0.024, 0.058), (0, 0, 0), void_mat, 14, 10))
    for i in range(6):
        tx = (i - 2.5) * 0.011
        # Upper teeth
        parts.append(add_ellipsoid(f"tooth_u_{i}", head_pos + mathutils.Vector((tx, 0.104, -0.026)), (0.0045, 0.004, 0.009), (0, 0, 0), tooth_mat, 8, 6))
        # Lower teeth
        parts.append(add_ellipsoid(f"tooth_d_{i}", head_pos + mathutils.Vector((tx, 0.100, -0.112)), (0.0045, 0.004, 0.009), (0, 0, 0), tooth_mat, 8, 6))

    # 3. Long straggly matted black hair (crown + 14 long draping strands down sides & shoulders!)
    parts.append(add_ellipsoid("hair_crown", head_pos + mathutils.Vector((0.0, -0.018, 0.032)), (0.095, 0.112, 0.115), (0, 0, 0), hair_mat, 18, 14))
    for i in range(14):
        ang = math.radians(-165 + i * (330.0 / 13.0))
        # Keep the entire screaming face & hollow eyes framed cleanly by straggly side locks
        if abs(math.degrees(ang)) < 48:
            continue
        sx = math.sin(ang) * 0.088
        sy = math.cos(ang) * 0.098
        length = 0.42 + (i % 3) * 0.11
        strand_rings = [
            (head_pos.x + sx * 0.85, head_pos.y + sy * 0.85, head_pos.z + 0.08, 0.024, 0.018, 0, 0, 0),
            (head_pos.x + sx * 1.15, head_pos.y + sy * 1.10, head_pos.z - length * 0.35, 0.022, 0.015, 0, 0, 0),
            (head_pos.x + sx * 1.30, head_pos.y + sy * 1.15 + 0.02, head_pos.z - length * 0.72, 0.016, 0.012, 0, 0, 0),
            (head_pos.x + sx * 1.38, head_pos.y + sy * 1.12 + 0.03, head_pos.z - length, 0.006, 0.005, 0, 0, 0),
        ]
        parts.append(loft_tube(f"hair_strand_{i}", strand_rings, hair_mat, cap_ends=True, segs=8, subsurf=0))

    # 4. Long bony clawed arms lunging straight forward (+Y) toward the player's face!
    for side in (-1.0, 1.0):
        tag = "l" if side < 0 else "r"
        arm_rings = [
            (side * 0.19, 0.04, 1.36, 0.044, 0.044, 0, side * 80, 0),
            (side * 0.25, 0.18, 1.34, 0.034, 0.034, 75, side * 15, 0),
            (side * 0.24, 0.36, 1.44, 0.028, 0.028, 82, side * -8, 0),
            (side * 0.20, 0.54, 1.54, 0.024, 0.024, 88, side * -12, 0),
        ]
        parts.append(loft_tube(f"ghost_arm_{tag}", arm_rings, corpse_mat, cap_ends=True, segs=10, subsurf=1))

        # Splayed bony palm + 5 long crooked claw fingers reaching straight at the camera!
        palm_pos = mathutils.Vector((side * 0.195, 0.58, 1.55))
        parts.append(add_ellipsoid(f"ghost_palm_{tag}", palm_pos, (0.034, 0.045, 0.016), (-18, side * 12, 0), corpse_mat, 10, 8))
        for f in range(5):
            fx = (f - 2.0) * 0.016 * side
            fz = (1.0 - abs(f - 2.0) * 0.28) * 0.022
            f_rings = [
                (palm_pos.x + fx * 0.8, palm_pos.y + 0.025, palm_pos.z + fz * 0.4, 0.007, 0.007, 85, 0, 0),
                (palm_pos.x + fx * 1.4, palm_pos.y + 0.080, palm_pos.z + fz + 0.012, 0.005, 0.005, 95, 0, 0),
                (palm_pos.x + fx * 1.7, palm_pos.y + 0.125, palm_pos.z + fz - 0.008, 0.002, 0.002, 115, 0, 0),
            ]
            parts.append(loft_tube(f"ghost_claw_{tag}_{f}", f_rings, corpse_mat, cap_ends=True, segs=6, subsurf=0))

    # Smooth shading + cube-projected UVs
    for ob in parts:
        for o in bpy.context.scene.objects:
            o.select_set(o is ob)
        bpy.context.view_layer.objects.active = ob
        size = float(np.clip(max(ob.dimensions), 0.10, 0.60))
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
    print(f"BUILT GHOST ENTITY {OUT_PATH}: {len(parts)} parts, {sum(len(o.data.polygons) for o in parts)} polys")


if __name__ == "__main__":
    build_ghost()
