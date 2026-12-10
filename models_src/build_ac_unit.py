"""Build a wall-mounted split AC unit in Blender matching the user's reference.

Coordinate convention (Blender Z-up -> Godot glTF maps (x, y, z) to (x, z, -y)):
  - Back mounting face sits FLUSH at y = 0.0 (Godot z = 0.0).
  - Front of the AC extends toward -Y in Blender (Godot +Z, out into the room).
  - Centered in X and Z (width 0.96 m, height 0.30 m, depth 0.23 m).

Exports directly to models/ac_unit.glb with embedded 512x512 PBR textures
and material names prefixed with "hp_" so horror_polish.py preserves them.
"""
import math
import os
import sys
import tempfile

import bpy
import numpy as np

OUT_PATH = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "models/ac_unit.glb"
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


def make_pbr_mat(name, base_srgb, seed, rough_base=0.38, metallic=0.04):
    n1 = fbm(TEX, seed, 2.2)
    fine = fbm(TEX, seed + 13, 0.7)
    dirt = np.clip((n1 - 0.52) * 1.9, 0.0, 1.0)
    alb = np.clip((0.94 - 0.16 * dirt - 0.04 * fine)[..., None] * np.ones(3), 0.12, 1.0)
    nrm = normal_from_height(n1 * 0.4 + fine * 0.6, 1.1)
    rough = np.clip(rough_base + 0.22 * dirt + 0.06 * fine, 0.14, 0.94)
    orm = np.stack([1.0 - 0.25 * dirt, rough, np.full_like(rough, metallic)], -1)

    alb_img = to_image(f"hp_ac_{name}_alb", alb, True)
    nrm_img = to_image(f"hp_ac_{name}_nrm", nrm, False)
    orm_img = to_image(f"hp_ac_{name}_orm", orm, False)

    mat = bpy.data.materials.new(f"hp_ac_{name}")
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
    nt.links.new(sep.outputs[2], bsdf.inputs[2] if False else bsdf.inputs["Metallic"])

    nimg = nt.nodes.new("ShaderNodeTexImage")
    nimg.image = nrm_img
    nimg.extension = "REPEAT"
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.inputs["Strength"].default_value = 0.65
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
    bsdf.inputs["Roughness"].default_value = 0.25
    return mat


def add_box(name, size, loc, rot_deg, mat, bevel_w=0.008, segs=3):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = size
    ob.rotation_euler = tuple(math.radians(a) for a in rot_deg)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if bevel_w > 0:
        m = ob.modifiers.new("bev", "BEVEL")
        m.width = bevel_w
        m.segments = segs
        with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
            bpy.ops.object.modifier_apply(modifier=m.name)
    ob.data.materials.append(mat)
    return ob


def build_ac():
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # 2009 off-white/aged-cream AC plastic body, charcoal louver & dark cavity
    body_mat = make_pbr_mat("body", (0.84, 0.83, 0.78), 701, 0.34, 0.02)
    louver_mat = make_pbr_mat("louver", (0.24, 0.25, 0.26), 702, 0.56, 0.08)
    cavity_mat = make_pbr_mat("cavity", (0.05, 0.05, 0.06), 703, 0.85, 0.02)
    slit_mat = make_pbr_mat("slit", (0.14, 0.14, 0.15), 704, 0.45, 0.05)
    led_mat = make_emissive_mat("ac_power_led", (0.22, 0.92, 0.42), 1.4)

    parts = []

    # 1. Rear mounting backplate & main upper/rear rounded shell (flush at y = 0.0, front at y = -0.23)
    # Upper front main housing (0.96 W x 0.195 H x 0.23 D)
    parts.append(add_box("ac_upper_body", (0.96, 0.23, 0.195), (0.0, -0.115, 0.052), (0, 0, 0), body_mat, 0.024, 4))

    # Rear lower backing block (behind the louver cavity, flush against wall y = 0.0)
    parts.append(add_box("ac_lower_back", (0.94, 0.10, 0.135), (0.0, -0.050, -0.082), (0, 0, 0), body_mat, 0.014, 3))

    # Left & right rounded lower side cheeks framing the louver opening (matching reference!)
    for side in (-1.0, 1.0):
        tag = "l" if side < 0 else "r"
        parts.append(add_box(f"ac_cheek_{tag}", (0.085, 0.215, 0.145), (side * 0.437, -0.108, -0.078), (0, 0, 0), body_mat, 0.020, 4))

    # 2. Dark recessed outlet cavity behind the louver blades
    parts.append(add_box("ac_cavity", (0.81, 0.11, 0.105), (0.0, -0.138, -0.086), (0, 0, 0), cavity_mat, 0.004, 2))

    # 3. Multi-slat angled dark louver vanes (5 stepped blades angled downward out of the cavity)
    for i in range(5):
        z_off = -0.052 - i * 0.019
        y_off = -0.186 - (4 - i) * 0.005
        parts.append(add_box(f"ac_louver_{i}", (0.79, 0.072, 0.010), (0.0, y_off, z_off), (-24.0, 0, 0), louver_mat, 0.002, 2))

    # 4. Upper horizontal dark accent/intake slit (matching reference image!)
    parts.append(add_box("ac_top_slit", (0.76, 0.012, 0.012), (0.0, -0.228, 0.088), (0, 0, 0), slit_mat, 0.002, 2))

    # 5. Center-bottom small dark display / IR receiver strip + tiny green power LED
    parts.append(add_box("ac_display_strip", (0.17, 0.012, 0.013), (0.08, -0.228, 0.006), (0, 0, 0), slit_mat, 0.002, 2))
    parts.append(add_box("ac_power_led", (0.014, 0.014, 0.006), (0.145, -0.229, 0.006), (0, 0, 0), led_mat, 0.001, 1))

    # Smooth shading + cube-projected UVs
    for ob in parts:
        for o in bpy.context.scene.objects:
            o.select_set(o is ob)
        bpy.context.view_layer.objects.active = ob
        size = float(np.clip(max(ob.dimensions), 0.12, 0.65))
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
    print(f"BUILT AC UNIT {OUT_PATH}: {len(parts)} parts, {sum(len(o.data.polygons) for o in parts)} polys")


if __name__ == "__main__":
    build_ac()
