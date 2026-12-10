"""Build a realistic stylized indie-horror seated human warnet customer in Blender.

Coordinate convention (Blender Z-up -> Godot glTF maps (x, y, z) to (x, z, -y)):
  - Seated on chair at origin (chair seat top ~= z 0.45m, backrest ~= y +0.18m).
  - Faces -Y (toward the CRT monitor & keyboard in Godot +Z!).
  - Hands rest forward toward keyboard/mouse (y ~= -0.32..-0.38, z ~= 0.76).
  - Feet rest on floor (z = 0.0).

Exports directly to models/customer_npc.glb with embedded 512x512 PBR textures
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

OUT_PATH = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "models/customer_npc.glb"
TEX = 512


# --------------------------------------------------------------------------
# Procedural 512x512 PBR maps (same reliable temp-PNG pack pipeline)
# --------------------------------------------------------------------------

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


def make_pbr_mat(name, base_srgb, kind, seed, rough_base=0.85, metallic=0.0):
    n1 = fbm(TEX, seed, 2.0)
    fine = fbm(TEX, seed + 19, 0.7)
    uu = np.tile(np.linspace(0, 1, TEX, endpoint=False), (TEX, 1))
    vv = uu.T

    if kind == "hoodie":
        weave = 0.5 + 0.22 * np.sin(uu * 2 * np.pi * 110) * np.sin(vv * 2 * np.pi * 110)
        v = 0.80 + 0.14 * weave + 0.12 * n1 - 0.10 * fine
        height = weave * 0.5 + n1 * 0.5
        rough = np.clip(rough_base + 0.08 * fine, 0.75, 0.98)
        ns = 1.8
    elif kind == "denim":
        twill = 0.5 + 0.28 * np.sin((uu + vv * 0.5) * 2 * np.pi * 130)
        v = 0.78 + 0.16 * twill + 0.14 * n1
        height = twill * 0.6 + fine * 0.4
        rough = np.clip(rough_base + 0.06 * fine, 0.78, 0.96)
        ns = 2.2
    elif kind == "hair":
        strands = 0.5 + 0.32 * np.sin((uu + (n1 - 0.5) * 0.08) * 2 * np.pi * 95)
        v = 0.75 + 0.25 * strands
        height = strands * 0.8 + fine * 0.2
        rough = np.clip(0.55 + 0.18 * (1.0 - strands), 0.38, 0.80)
        ns = 2.4
    elif kind == "skin":
        v = 0.90 + 0.08 * n1 + 0.04 * fine
        height = fine * 0.35
        rough = np.clip(0.58 + 0.12 * fine, 0.45, 0.75)
        ns = 0.6
    else:  # plastic / shoe
        v = 0.84 + 0.12 * n1 + 0.06 * fine
        height = fine * 0.4 + n1 * 0.3
        rough = np.clip(rough_base + 0.14 * fine, 0.25, 0.92)
        ns = 1.4

    alb = np.clip(v[..., None] * np.ones(3), 0.05, 1.0)
    nrm = normal_from_height(height, ns)
    orm = np.stack([np.ones_like(rough), rough, np.full_like(rough, metallic)], -1)

    alb_img = to_image(f"hp_npc_{name}_alb", alb, True)
    nrm_img = to_image(f"hp_npc_{name}_nrm", nrm, False)
    orm_img = to_image(f"hp_npc_{name}_orm", orm, False)

    mat = bpy.data.materials.new(f"hp_npc_{name}")
    nt = mat.node_tree
    for node in list(nt.nodes):
        nt.nodes.remove(node)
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


# --------------------------------------------------------------------------
# Organic mesh builders (lofted anatomical tubes + sculpted forms)
# --------------------------------------------------------------------------

def loft_tube(name, rings, mat, cap_ends=True, segs=18, subsurf=1):
    """Create a smooth organic lofted mesh from a list of (center, rx, ry, rot_x_deg, rot_y_deg, rot_z_deg).

    Each ring is an ellipse in its local XY plane transformed by its Euler rotation and center.
    """
    me = bpy.data.meshes.new(name)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)

    bm = bmesh.new()
    ring_verts = []
    for cx, cy, cz, rx, ry, rxd, ryd, rzd in rings:
        rot = mathutils.Euler((math.radians(rxd), math.radians(ryd), math.radians(rzd)), "XYZ").to_matrix()
        center = mathutils.Vector((cx, cy, cz))
        vs = []
        for i in range(segs):
            ang = 2.0 * math.pi * i / segs
            p = mathutils.Vector((math.cos(ang) * rx, math.sin(ang) * ry, 0.0))
            vs.append(bm.verts.new(center + rot @ p))
        ring_verts.append(vs)

    for r in range(len(ring_verts) - 1):
        a, b = ring_verts[r], ring_verts[r + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((a[i], a[ni], b[ni], b[i]))

    if cap_ends:
        # Cap bottom & top with centered pole for clean subdivision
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


def add_ellipsoid(name, center, scale, rot_deg, mat, u=16, v=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=u, ring_count=v, radius=1.0, location=center)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = scale
    ob.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    ob.data.materials.append(mat)
    return ob


def build_human_head(skin_mat, hair_mat, eye_mat, lip_mat):
    """Build an anatomical human head facing -Y (slightly tilted down toward CRT)."""
    # Cranium + tapered jawline/chin via sculpted sphere
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=18, radius=1.0, location=(0, 0, 0))
    head = bpy.context.active_object
    head.name = "human_head"
    me = head.data
    for vert in me.vertices:
        x, y, z = vert.co.x, vert.co.y, vert.co.z
        # Base oval human proportions: width ~0.078, depth ~0.096, height ~0.112
        nx = x * 0.078
        ny = y * 0.095
        nz = z * 0.112
        # Taper lower jaw & chin (z < 0, especially front y < 0)
        if z < 0.0:
            t = -z
            nx *= (1.0 - 0.32 * t)
            if y < 0.0:
                ny *= (1.0 + 0.08 * t * (1.0 - t))  # gentle chin projection forward (-Y)
            else:
                ny *= (1.0 - 0.25 * t)  # tuck under occiput at back (+Y)
        # Subtle brow ridge & recessed eye sockets at front (-Y)
        if y < -0.55 and 0.02 < z < 0.24 and 0.14 < abs(x) < 0.56:
            ny += 0.008  # slight eye socket indentation
        if y < -0.65 and 0.22 < z < 0.36 and abs(x) < 0.55:
            ny -= 0.006  # subtle brow ridge
        # Subtle nose bridge & tip at front (-Y)
        if y < -0.75 and -0.22 < z < 0.14 and abs(x) < 0.16:
            nt = max(0.0, 1.0 - abs(x) / 0.16)
            nz_t = max(0.0, 1.0 - abs(z + 0.06) / 0.18)
            ny -= 0.018 * nt * nz_t
        vert.co = mathutils.Vector((nx, ny, nz))
    me.update()

    # Position head on top of neck, slightly forward-slouched & looking down at monitor
    head_pos = mathutils.Vector((0.0, -0.025, 1.185))
    head_rot = mathutils.Euler((math.radians(-10.0), 0.0, 0.0), "XYZ")
    head.location = head_pos
    head.rotation_euler = head_rot
    head.data.materials.append(skin_mat)

    parts = [head]

    # Eyes (facing -Y, recessed cleanly into sockets)
    for side in (-1.0, 1.0):
        e_local = mathutils.Vector((side * 0.029, -0.084, 0.012))
        e_world = head_pos + head_rot.to_matrix() @ e_local
        parts.append(add_ellipsoid(f"eye_{'l' if side < 0 else 'r'}", e_world, (0.009, 0.006, 0.006), (-10, 0, 0), eye_mat, 12, 8))

        # Ears (left/right sides)
        ear_local = mathutils.Vector((side * 0.077, 0.005, -0.005))
        ear_world = head_pos + head_rot.to_matrix() @ ear_local
        parts.append(add_ellipsoid(f"ear_{'l' if side < 0 else 'r'}", ear_world, (0.012, 0.020, 0.028), (-10, 0, side * 12), skin_mat, 12, 8))

    # Subtle lips (facing -Y)
    lip_world = head_pos + head_rot.to_matrix() @ mathutils.Vector((0.0, -0.086, -0.048))
    parts.append(add_ellipsoid("lips", lip_world, (0.020, 0.008, 0.006), (-10, 0, 0), lip_mat, 12, 8))

    # Full natural Indonesian dark hair cap (covers top, sides, and back nape thoroughly!)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=18, radius=1.0, location=(0, 0, 0))
    hair = bpy.context.active_object
    hair.name = "human_hair"
    hme = hair.data
    for vert in hme.vertices:
        x, y, z = vert.co.x, vert.co.y, vert.co.z
        # Keep hair covering top (z > 0.15), back (y > -0.15), and sides down to ear level
        nx = x * 0.086
        ny = y * 0.104
        nz = z * 0.118
        if y < -0.25 and z < 0.25:
            # Pull front face vertices back into the forehead/hairline so face is uncovered
            ny = -0.035 + 0.015 * z
            nz = max(nz, 0.032)
            nx *= 0.92
        elif y > 0.15 and z < -0.15:
            # Natural tapered hair at the nape of the neck (+Y back)
            t = min(1.0, (-z - 0.15) / 0.85)
            nx *= (1.0 - 0.35 * t)
            ny *= (1.0 - 0.12 * t)
            nz = max(nz, -0.095)
        # Subtle organic hair volume ripple
        ripple = 0.004 * math.sin(x * 14.0 + z * 10.0)
        vert.co = mathutils.Vector((nx + ripple, ny + 0.005, nz + 0.008))
    hme.update()
    hair.location = head_pos
    hair.rotation_euler = head_rot
    hair.data.materials.append(hair_mat)
    parts.append(hair)

    # Front fringe / bangs tucked over forehead (facing -Y)
    fringe_w = head_pos + head_rot.to_matrix() @ mathutils.Vector((0.0, -0.072, 0.068))
    parts.append(add_ellipsoid("hair_fringe", fringe_w, (0.068, 0.036, 0.034), (-22, 0, 0), hair_mat, 14, 10))

    return parts, head_pos, head_rot


def build_headset(head_pos, head_rot, dark_plastic, foam_mat):
    """2009 warnet over-ear headset resting cleanly on the human head."""
    parts = []
    # Arch headband over top of head
    rings = []
    for i in range(11):
        t = i / 10.0
        ang = math.radians(-82 + t * 164)
        lx = math.sin(ang) * 0.095
        lz = math.cos(ang) * 0.125 + 0.005
        ly = 0.005
        w = head_pos + head_rot.to_matrix() @ mathutils.Vector((lx, ly, lz))
        rings.append((w.x, w.y, w.z, 0.009, 0.014, -10.0, -math.degrees(ang), 0.0))
    parts.append(loft_tube("headset_band", rings, dark_plastic, cap_ends=True, segs=10, subsurf=1))

    # Ear cups + foam cushions
    for side in (-1.0, 1.0):
        cup_w = head_pos + head_rot.to_matrix() @ mathutils.Vector((side * 0.093, 0.004, -0.006))
        parts.append(add_ellipsoid(f"headset_cup_{'l' if side < 0 else 'r'}", cup_w, (0.018, 0.034, 0.042), (-10, 0, 0), dark_plastic, 14, 10))
        pad_w = head_pos + head_rot.to_matrix() @ mathutils.Vector((side * 0.083, 0.004, -0.006))
        parts.append(add_ellipsoid(f"headset_pad_{'l' if side < 0 else 'r'}", pad_w, (0.011, 0.032, 0.039), (-10, 0, 0), foam_mat, 12, 8))

    # Boom mic curving from left earcup toward chin (-Y)
    mic_rings = []
    for lx, ly, lz in [(-0.092, -0.010, -0.025), (-0.086, -0.055, -0.045), (-0.055, -0.092, -0.052), (-0.025, -0.102, -0.052)]:
        w = head_pos + head_rot.to_matrix() @ mathutils.Vector((lx, ly, lz))
        mic_rings.append((w.x, w.y, w.z, 0.004, 0.004, 0, 0, 0))
    parts.append(loft_tube("headset_mic", mic_rings, dark_plastic, cap_ends=True, segs=8, subsurf=0))
    return parts


def build_npc():
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # Materials (2009 Indonesian warnet customer: dark charcoal/navy hoodie, dark jeans, natural skin)
    skin_mat = make_pbr_mat("skin", (0.74, 0.58, 0.48), "skin", 101, 0.60)
    lip_mat = make_pbr_mat("lip", (0.56, 0.36, 0.32), "skin", 102, 0.55)
    hair_mat = make_pbr_mat("hair", (0.10, 0.09, 0.09), "hair", 103, 0.52)
    eye_mat = make_pbr_mat("eye", (0.06, 0.05, 0.05), "plastic", 104, 0.15)
    hoodie_mat = make_pbr_mat("hoodie", (0.24, 0.28, 0.34), "hoodie", 205, 0.90)
    hoodie_trim = make_pbr_mat("hoodie_trim", (0.16, 0.19, 0.24), "hoodie", 206, 0.92)
    jeans_mat = make_pbr_mat("jeans", (0.20, 0.24, 0.30), "denim", 307, 0.88)
    shoe_mat = make_pbr_mat("shoe", (0.18, 0.18, 0.19), "plastic", 408, 0.78)
    sole_mat = make_pbr_mat("sole", (0.58, 0.55, 0.48), "plastic", 409, 0.85)
    headset_mat = make_pbr_mat("headset", (0.14, 0.14, 0.16), "plastic", 510, 0.42, 0.15)
    foam_mat = make_pbr_mat("foam", (0.10, 0.10, 0.11), "hoodie", 511, 0.95)

    parts = []

    # 1. Anatomical torso in a slightly slouched hoodie (sits on chair seat z ~= 0.46, leaning slightly toward -Y)
    torso_rings = [
        # cx, cy, cz, rx, ry, rxd, ryd, rzd
        (0.0,  0.03, 0.46, 0.175, 0.130, 0, 0, 0),    # hips resting on seat
        (0.0,  0.04, 0.56, 0.165, 0.125, 2, 0, 0),    # waist
        (0.0,  0.03, 0.72, 0.175, 0.130, 6, 0, 0),    # ribcage
        (0.0,  0.01, 0.88, 0.195, 0.128, 10, 0, 0),   # chest / upper back
        (0.0, -0.01, 0.99, 0.205, 0.112, 12, 0, 0),   # shoulders (natural sloped silhouette)
        (0.0, -0.02, 1.045, 0.125, 0.088, 10, 0, 0),  # trapezius / collar base
        (0.0, -0.025, 1.065, 0.068, 0.068, 8, 0, 0),  # collar opening
    ]
    parts.append(loft_tube("torso_hoodie", torso_rings, hoodie_mat, cap_ends=True, segs=20, subsurf=1))

    # Folded hood resting naturally on upper back (+Y) — great visual cue that this is the BACK of a person!
    hood_rings = [
        (0.0,  0.04, 1.055, 0.095, 0.065, 25, 0, 0),
        (0.0,  0.10, 1.010, 0.125, 0.060, 42, 0, 0),
        (0.0,  0.135, 0.945, 0.110, 0.045, 58, 0, 0),
        (0.0,  0.145, 0.895, 0.065, 0.026, 65, 0, 0),
    ]
    parts.append(loft_tube("hood_back", hood_rings, hoodie_trim, cap_ends=True, segs=16, subsurf=1))

    # Neck connecting torso collar to head
    neck_rings = [
        (0.0, -0.020, 1.040, 0.056, 0.058, 8, 0, 0),
        (0.0, -0.025, 1.115, 0.050, 0.052, 4, 0, 0),
    ]
    parts.append(loft_tube("neck", neck_rings, skin_mat, cap_ends=True, segs=14, subsurf=1))

    # 2. Head + Hair + Headset (facing -Y toward monitor)
    head_parts, head_pos, head_rot = build_human_head(skin_mat, hair_mat, eye_mat, lip_mat)
    parts.extend(head_parts)
    parts.extend(build_headset(head_pos, head_rot, headset_mat, foam_mat))

    # 3. Natural continuous arms reaching forward to keyboard (left) & mouse (right)
    for side in (-1.0, 1.0):
        tag = "l" if side < 0 else "r"
        # Left hand rests on WASD/keyboard (-0.12, -0.36, 0.77); right hand rests on mouse (+0.23, -0.36, 0.77)
        hand_x = -0.11 if side < 0 else 0.22
        hand_y = -0.35 if side < 0 else -0.34
        arm_rings = [
            (side * 0.185, -0.005, 0.965, 0.062, 0.066, 0, side * 78, 0),   # shoulder socket
            (side * 0.235, -0.020, 0.855, 0.052, 0.056, -12, side * 12, 0), # mid upper arm
            (side * 0.245, -0.055, 0.755, 0.048, 0.050, -48, side * 5, 0),  # elbow bent forward
            (side * 0.215 if side > 0 else -0.195, -0.185, 0.758, 0.043, 0.045, -88, 0, side * -12),  # mid forearm
            (hand_x * 1.15, -0.295, 0.765, 0.036, 0.038, -88, 0, side * -10),  # sleeve cuff
        ]
        parts.append(loft_tube(f"arm_{tag}", arm_rings, hoodie_mat, cap_ends=True, segs=14, subsurf=1))

        # Wrist + hand resting naturally on desk/keyboard/mouse
        parts.append(add_ellipsoid(f"hand_{tag}", (hand_x, hand_y, 0.764), (0.036, 0.048, 0.018), (6, 0, side * -8), skin_mat, 12, 8))

    # 4. Seated legs (jeans) + sneakers resting on floor (z = 0.0)
    for side in (-1.0, 1.0):
        tag = "l" if side < 0 else "r"
        leg_rings = [
            (side * 0.105,  0.00, 0.485, 0.082, 0.076, -85, 0, 0),  # hip / upper thigh
            (side * 0.115, -0.16, 0.485, 0.074, 0.070, -88, 0, 0),  # mid thigh
            (side * 0.120, -0.32, 0.465, 0.062, 0.062, -55, 0, 0),  # knee
            (side * 0.120, -0.34, 0.280, 0.056, 0.058, -4, 0, 0),   # calf
            (side * 0.120, -0.33, 0.090, 0.048, 0.052, 0, 0, 0),    # ankle cuff
        ]
        parts.append(loft_tube(f"leg_{tag}", leg_rings, jeans_mat, cap_ends=True, segs=14, subsurf=1))

        # Sneaker (upper + rubber sole flat at z = 0.0)
        parts.append(add_ellipsoid(f"shoe_{tag}", (side * 0.120, -0.375, 0.048), (0.048, 0.112, 0.040), (0, 0, side * -4), shoe_mat, 14, 10))
        parts.append(add_ellipsoid(f"sole_{tag}", (side * 0.120, -0.375, 0.014), (0.050, 0.115, 0.014), (0, 0, side * -4), sole_mat, 14, 8))

    # Smooth shading + cube-projected UVs on every mesh
    for ob in parts:
        for o in bpy.context.scene.objects:
            o.select_set(o is ob)
        bpy.context.view_layer.objects.active = ob
        size = float(np.clip(max(ob.dimensions), 0.12, 0.55))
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
    total_polys = sum(len(o.data.polygons) for o in parts)
    print(f"BUILT HUMAN NPC {OUT_PATH}: {len(parts)} parts, {total_polys} polys")


if __name__ == "__main__":
    build_npc()
