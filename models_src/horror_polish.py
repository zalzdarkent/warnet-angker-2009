"""Indie-horror material/texture polish for the Sand3D GLBs (headless Blender).

Runs AFTER clean_glb.py. For every mesh it:
  * ages + desaturates the base colour properly in sRGB->linear space
    (weathered 2009 Indonesian warnet look: yellowed CRT plastic, worn laminate
    wood, scratched/rusted steel, dusty cloth, pale eerie NPC skin),
  * rebuilds UVs as a cube projection (uniform texel density, tileable grime),
  * bevels hard edges so lamps / flashlight catch realistic rim highlights,
  * generates 512x512 tileable PBR maps (albedo grime/grain, normal, ORM) and
    packs them cleanly via temp PNG so glTF 2.0 (.glb) embeds real textures,
  * keeps emissive parts (screens, LEDs, tubes) with controlled bloom,
  * exports glTF 2.0 binary (.glb).

Usage:
  blender -b --factory-startup -P models_src/horror_polish.py -- models/*.glb
Idempotent: files whose materials already start with "hp_" are skipped.
"""
import colorsys
import os
import sys
import tempfile

import bpy
import numpy as np

TEX = 512


# --------------------------------------------------------------------------
# Color-space helpers (Blender Principled BSDF Base Color is linear)
# --------------------------------------------------------------------------

def lin_to_srgb(c):
    return tuple(
        12.92 * x if x <= 0.0031308 else 1.055 * (max(x, 0.0) ** (1.0 / 2.4)) - 0.055
        for x in c
    )


def srgb_to_lin(c):
    return tuple(
        x / 12.92 if x <= 0.04045 else ((max(x, 0.0) + 0.055) / 1.055) ** 2.4
        for x in c
    )


# --------------------------------------------------------------------------
# Procedural, tileable texture synthesis (numpy)
# --------------------------------------------------------------------------

def fbm(size, seed, beta=2.0):
    """Tileable 1/f^beta noise in 0..1 (FFT synthesis is periodic by construction)."""
    rng = np.random.default_rng(seed)
    f = np.fft.fftfreq(size)
    fx, fy = np.meshgrid(f, f)
    r = np.sqrt(fx * fx + fy * fy)
    r[0, 0] = 1.0
    amp = np.power(r, -beta)
    amp[0, 0] = 0.0
    phase = rng.random((size, size)) * 2 * np.pi
    n = np.real(np.fft.ifft2(amp * np.exp(1j * phase)))
    n = (n - n.min()) / (n.max() - n.min() + 1e-9)
    return n


def smooth(a, e0, e1):
    t = np.clip((a - e0) / (e1 - e0 + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)


def scratches(size, seed, count=90, strength=1.0):
    rng = np.random.default_rng(seed)
    s = np.zeros((size, size))
    for _ in range(count):
        x, y = rng.integers(0, size, 2)
        ang = rng.uniform(0, np.pi)
        ln = int(rng.integers(12, size // 3))
        dx, dy = np.cos(ang), np.sin(ang)
        w = rng.uniform(0.35, 0.9)
        for k in range(ln):
            s[int(y + dy * k) % size, int(x + dx * k) % size] += w
    return np.clip(s, 0, 1) * strength


def normal_from_height(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    nz = np.ones_like(h)
    ln = np.sqrt(gx * gx + gy * gy + nz * nz)
    return np.stack([-gx / ln * 0.5 + 0.5, -gy / ln * 0.5 + 0.5, nz / ln * 0.5 + 0.5], -1)


def make_maps(kind, seed):
    """Return (albedo_rgb, normal_rgb, orm_rgb) float arrays (TEX, TEX, 3) in 0..1."""
    n1 = fbm(TEX, seed, 2.2)
    n2 = fbm(TEX, seed + 7, 1.3)
    fine = fbm(TEX, seed + 13, 0.65)
    dirt = smooth(n1, 0.48, 0.88)
    ones = np.ones((TEX, TEX))
    uu = np.tile(np.linspace(0, 1, TEX, endpoint=False), (TEX, 1))
    vv = uu.T

    if kind == "wood":
        warp = (n2 - 0.5) * 0.30
        grain = 0.5 + 0.5 * np.sin((vv + warp) * 2 * np.pi * 20 + n1 * 5.0)
        sc = scratches(TEX, seed + 3, 45, 0.5)
        alb = (0.76 + 0.20 * grain - 0.28 * dirt - 0.08 * fine + 0.08 * sc)[..., None] * np.array([1.0, 0.94, 0.85])
        height = grain * 0.45 + fine * 0.25 + sc * 0.4
        rough = 0.60 + 0.24 * dirt + 0.10 * fine
        metal = 0.0 * ones
        ns = 2.6
    elif kind == "metal":
        rust = smooth(n2 * 0.6 + n1 * 0.4, 0.58, 0.82)
        sc = scratches(TEX, seed + 5, 130, 0.65)
        base = (0.86 - 0.24 * dirt - 0.10 * fine + 0.16 * sc)[..., None] * np.array([1.0, 1.0, 1.0])
        rust_c = (0.52 + 0.30 * fine)[..., None] * np.array([0.85, 0.42, 0.20])
        alb = base * (1.0 - rust[..., None]) + rust_c * rust[..., None]
        height = fine * 0.35 + rust * 0.55 + sc * 0.35
        rough = 0.44 + 0.28 * dirt + 0.32 * rust - 0.14 * sc
        metal = np.clip(0.55 - rust * 0.5, 0.0, 0.55)
        ns = 2.4
    elif kind == "cloth":
        weave = 0.5 + 0.25 * np.sin(uu * 2 * np.pi * 88) * np.sin(vv * 2 * np.pi * 88)
        alb = (0.76 + 0.18 * weave + 0.12 * fine - 0.26 * dirt)[..., None] * np.array([1.0, 0.98, 0.95])
        height = weave * 0.6 + fine * 0.35
        rough = 0.88 + 0.08 * dirt
        metal = 0.0 * ones
        ns = 1.8
    elif kind == "skin":
        alb = (0.84 + 0.12 * n2 - 0.18 * dirt)[..., None] * np.array([1.0, 0.96, 0.95])
        height = fine * 0.3
        rough = 0.58 + 0.14 * fine
        metal = 0.0 * ones
        ns = 0.7
    elif kind == "rubber":
        alb = (0.76 + 0.16 * fine - 0.24 * dirt)[..., None] * np.ones(3)
        height = fine * 0.5
        rough = 0.80 + 0.12 * dirt
        metal = 0.0 * ones
        ns = 1.5
    else:  # plastic (aged 2009 CRT beige / scuffed casing)
        sc = scratches(TEX, seed + 9, 80, 0.5)
        yellow = smooth(n2, 0.35, 0.82)
        tint = np.array([1.0, 1.0, 1.0]) * (1 - yellow[..., None]) + np.array([1.0, 0.92, 0.74]) * yellow[..., None]
        alb = (0.90 - 0.34 * dirt - 0.06 * fine + 0.10 * sc)[..., None] * tint
        height = fine * 0.30 + sc * 0.45
        rough = 0.48 + 0.32 * dirt + 0.10 * fine - 0.16 * sc
        metal = 0.0 * ones
        ns = 1.9

    alb = np.clip(alb, 0.05, 1.0)
    nrm = normal_from_height(height, ns)
    orm = np.stack([1.0 - 0.35 * dirt, np.clip(rough, 0.08, 0.98), np.clip(metal, 0.0, 1.0)], -1)
    return alb, nrm, orm


def to_image(name, arr, srgb):
    h, w, _ = arr.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = arr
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


# --------------------------------------------------------------------------
# Part classification
# --------------------------------------------------------------------------

NPC_SKIN = ("head", "neck", "hand", "ear", "nose")
EMISSIVE = ("screen", "tube", "led", "bulb", "rec_", "ir_", "cash_disp", "photo")


def classify(name, is_npc):
    s = name.lower().split(".")[0]
    if is_npc:
        if s.startswith("eye"):
            return "eye"
        if s.startswith(("hair", "fringe", "brow", "mouth")):
            return "hair"
        if s.startswith("shoe"):
            return "rubber"
        if s.startswith(NPC_SKIN):
            return "skin"
        if s.startswith("zipper"):
            return "metal"
        return "cloth"
    if any(k in s for k in EMISSIVE):
        return "emissive"
    if "glass" in s or s == "lens" or s == "cam_lens":
        return "glass"
    if any(k in s for k in ("wheel", "cable", "cord", "pad", "bag", "mouse_cable", "foot", "tissue")) and "paper" not in s:
        return "rubber"
    if any(k in s for k in ("case", "front", "odd", "rack_body", "switch", "tray", "mcb", "hinge", "drawer",
                             "cash_box", "bin_", "pipe", "mount", "lens_ring", "spoke", "cage", "fan_", "guard",
                             "post", "lift", "spine", "base_hub", "arm", "chain", "cap_", "lamp_h", "lamp_a",
                             "lamp_b", "rim", "wd_", "port", "ant_", "stem", "valve", "printer")):
        return "metal"
    if s.endswith("_top") or any(k in s for k in ("desk", "shelf", "riser", "trim", "side_l", "side_r", "_back", "frame")):
        return "wood"
    if any(k in s for k in ("seat", "backrest", "arm_pad")):
        return "cloth"
    return "plastic"


def age_color_linear(lin_rgb, kind, is_npc):
    """Adjust base color in sRGB space so dark horror tones stay legible, then return linear."""
    sr, sg, sb = lin_to_srgb(lin_rgb)
    h, s, v = colorsys.rgb_to_hsv(sr, sg, sb)

    if kind == "skin":
        return srgb_to_lin((0.72, 0.64, 0.58))  # pale, eerie indoor skin
    if kind == "eye":
        return srgb_to_lin((0.05, 0.05, 0.06))
    if kind == "hair":
        return srgb_to_lin((0.09, 0.08, 0.08))

    s *= 0.72
    if kind == "wood":
        # Aged warm dark teak / worn warnet booth laminate
        h = 0.072
        s = min(max(s, 0.32), 0.52)
        v = min(max(v * 0.85, 0.34), 0.58)
    elif kind == "metal":
        v = min(max(v * 0.88, 0.32), 0.68)
    elif kind == "cloth":
        v = min(max(v * 0.82, 0.24 if is_npc else 0.28), 0.58)
    elif kind == "rubber":
        v = min(max(v * 0.85, 0.20), 0.42)
    else:  # plastic (nicotine-yellowed 2009 CRT/keyboard/cup)
        if v > 0.45:
            h = h * 0.55 + 0.11 * 0.45
            s = max(s, 0.14)
        v = min(max(v * 0.90, 0.26), 0.82)

    sr, sg, sb = colorsys.hsv_to_rgb(h, s, v)
    return srgb_to_lin((sr, sg, sb))


# --------------------------------------------------------------------------
# Per-file processing
# --------------------------------------------------------------------------

def principled(mat):
    if mat is None or mat.node_tree is None:
        return None
    return mat.node_tree.nodes.get("Principled BSDF")


def build_pbr_material(name, lin_color, maps):
    alb_img, nrm_img, orm_img = maps
    mat = bpy.data.materials.new(name)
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
    mix.inputs[7].default_value = (*lin_color, 1.0)
    nt.links.new(tex.outputs["Color"], mix.inputs[6])
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])

    orm = nt.nodes.new("ShaderNodeTexImage")
    orm.image = orm_img
    orm.extension = "REPEAT"
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(orm.outputs["Color"], sep.inputs[0])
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


def tune_special(ob, kind):
    """Emissive and glass keep a simple, controlled material."""
    mat = ob.active_material
    b = principled(mat)
    if b is None:
        return
    if kind == "emissive":
        strength = b.inputs["Emission Strength"].default_value
        b.inputs["Emission Strength"].default_value = min(strength, 1.1)
    elif kind == "glass":
        b.inputs["Base Color"].default_value = (0.03, 0.05, 0.055, 1.0)
        b.inputs["Roughness"].default_value = 0.08
        b.inputs["Metallic"].default_value = 0.0
    mat.name = "hp_" + kind + "_" + mat.name.split(".")[0]


def bevel(ob):
    if len(ob.data.polygons) > 6000:
        return
    dims = ob.dimensions
    if max(dims) < 0.02:
        return
    min_dim = min(d for d in dims if d > 1e-4)
    m = ob.modifiers.new("hp_bevel", "BEVEL")
    m.width = min(0.0025, min_dim * 0.2)
    m.segments = 2
    m.limit_method = "ANGLE"
    m.angle_limit = 0.6
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
        bpy.ops.object.modifier_apply(modifier=m.name)


def process(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if any((o.active_material and o.active_material.name.startswith("hp_")) for o in meshes):
        print("SKIP (already polished)", os.path.basename(path))
        return
    is_npc = "customer_npc" in path
    stem = os.path.splitext(os.path.basename(path))[0]
    seed_base = sum(map(ord, stem)) * 31

    kind_maps = {}
    mat_cache = {}

    def maps_for(kind):
        if kind not in kind_maps:
            alb, nrm, orm = make_maps(kind, seed_base + len(kind_maps) * 101)
            kind_maps[kind] = (
                to_image(f"hp_{stem}_{kind}_albedo", alb, True),
                to_image(f"hp_{stem}_{kind}_normal", nrm, False),
                to_image(f"hp_{stem}_{kind}_orm", orm, False),
            )
        return kind_maps[kind]

    for ob in meshes:
        kind = classify(ob.name, is_npc)
        if kind in ("emissive", "glass"):
            tune_special(ob, kind)
            continue
        old = ob.active_material
        base = (0.35, 0.35, 0.35)
        b = principled(old)
        if b is not None:
            base = tuple(b.inputs["Base Color"].default_value[:3])
        col = age_color_linear(base, kind, is_npc)
        key = (kind, tuple(round(c, 3) for c in col))
        if key not in mat_cache:
            mat_cache[key] = build_pbr_material(f"hp_{kind}_{len(mat_cache)}", col, maps_for(kind))
        if not is_npc:
            bevel(ob)
        ob.data.materials.clear()
        ob.data.materials.append(mat_cache[key])

        for o in bpy.context.scene.objects:
            o.select_set(o is ob)
        bpy.context.view_layer.objects.active = ob
        size = float(np.clip(max(ob.dimensions), 0.12, 0.65))
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.cube_project(cube_size=size, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        bpy.ops.object.shade_smooth(keep_sharp_edges=True)

    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_image_format="JPEG",
        export_jpeg_quality=88,
        use_selection=False,
    )
    print(f"POLISHED {os.path.basename(path)}: {len(meshes)} meshes, {len(mat_cache)} materials")


paths = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for p in paths:
    if os.path.isfile(p):
        process(p)
