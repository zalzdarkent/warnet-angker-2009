"""Parametric Stylized 3D Horror assets for Warnet Angker 2009 using Sand3D.

Coordinate conventions kept from the first pass (Godot maps Sand3D +Y to -Z):
- Monitors face +Y. The CRT glass front stays at local y ~= +99 mm so the
  emissive screen overlays in WarnetBuilder.gd keep lining up.
- Booth desk top = 740 mm, chair seat = 440 mm, NPC faces -Y.
"""

import os
import sand3d as s3d


def _mat(ob, kind, color=None, roughness=None, metallic=None, emission=None, opacity=None):
    return s3d.material(
        ob,
        kind,
        color=color,
        roughness=roughness,
        metallic=metallic,
        emission=emission,
        opacity=opacity,
    )


def _bolt(name, d=12, h=6):
    """Small cylinder screw head pointing +Z."""
    return _mat(s3d.cylinder(name, d, h), "steel", color="#8b919b", roughness=0.35, metallic=0.85)


def _led(name, color="#38d973", emission=2.5, d=12):
    return _mat(s3d.sphere(name, d), "light", color=color, emission=emission)


def _slats(prefix, count, w, gap, thickness=8):
    """A row of thin boxes (vent slats) centred in X, spaced along Z."""
    parts = []
    for i in range(count):
        slat = _mat(s3d.box(f"{prefix}_{i}", w, 6, thickness), "plastic", color="#15181d", roughness=0.8)
        s3d.at(slat, z=i * gap)
        parts.append(slat)
    return parts


# ---------------------------------------------------------------------------
# Core reusable props
# ---------------------------------------------------------------------------

def build_crt_monitor(name="crt", body_color="#c9c1ac", screen_color="#0f2832"):
    """Retro 2009 beige/aged CRT monitor facing +Y, glass front at y ~= 99."""
    # Front bezel shell, softened corners.
    bezel = _mat(s3d.box(f"{name}_bezel", 440, 140, 380), "plastic", color=body_color, roughness=0.72)
    s3d.soften(bezel, 16, angle=40)
    s3d.at(bezel, y=20, z=90)

    # Recessed screen cavity (explicit boolean tool keeps the LED band solid).
    recess = s3d.box(f"{name}_recess", 352, 60, 272)
    s3d.at(recess, y=60, z=143)
    s3d.cut(bezel, recess)
    glass = _mat(s3d.box(f"{name}_glass", 344, 16, 264), "glossy_plastic", color=screen_color, roughness=0.16)
    s3d.at(glass, y=91, z=143)

    # Tapered CRT rear housing.
    rear = _mat(
        s3d.loft(
            f"{name}_rear",
            s3d.station(0, 410, 350, x=0, y=0, n=4),
            s3d.station(110, 300, 260, x=0, y=0, n=3),
            s3d.station(190, 210, 190, x=0, y=0, n=2.5),
        ),
        "plastic",
        color=body_color,
        roughness=0.78,
    )
    s3d.at(rear, rx=90, y=-48, z=280)

    # Cooling vents on the rear housing top.
    vent_parts = []
    for i in range(6):
        v = _mat(s3d.box(f"{name}_vent_{i}", 150, 8, 7), "plastic", color="#1a1c20", roughness=0.85)
        s3d.at(v, y=-160 - i * 16, z=300)
        vent_parts.append(v)

    # Stand neck & swivel base with tilt hinge.
    neck = _mat(s3d.cylinder(f"{name}_neck", 130, 65), "plastic", color="#8a8272", roughness=0.75)
    s3d.at(neck, y=-20, z=30)
    hinge = _mat(s3d.cylinder(f"{name}_hinge", 60, 150), "plastic", color="#787060", roughness=0.7)
    s3d.at(hinge, rx=90, y=-20, z=70)
    base = _mat(s3d.extrude(f"{name}_base", s3d.rect(280, 250, r=30), 26), "plastic", color="#8a8272", roughness=0.75)
    s3d.at(base, y=-20, z=0)
    s3d.chamfer(base, 12, edges="top")

    # Front control strip: 4 buttons + power LED.
    btns = []
    for i in range(4):
        b = _mat(s3d.cylinder(f"{name}_btn_{i}", 16, 8), "plastic", color="#8d8677", roughness=0.6)
        s3d.at(b, rx=90, x=-66 + i * 34, y=95, z=112)
        btns.append(b)
    led = _led(f"{name}_led", "#38d973", 2.5, 14)
    s3d.at(led, x=155, y=90, z=110)

    # Tiny brand badge plate under the screen.
    badge = _mat(s3d.box(f"{name}_badge", 90, 4, 16), "plastic", color="#7a7262", roughness=0.5)
    s3d.at(badge, x=-120, y=91, z=112)

    return s3d.group(f"{name}_crt", bezel, glass, rear, *vent_parts, neck, hinge, base, *btns, led, badge)


def build_keyboard_mouse(name="periph"):
    """Retro keyboard with key rows, mouse and worn mousepad on Z=0."""
    pad = _mat(s3d.extrude(f"{name}_pad", s3d.rect(250, 250, r=16), 6), "rubber", color="#1d242b", roughness=0.9)
    s3d.at(pad, x=330, y=0, z=0)

    kb_body = _mat(s3d.extrude(f"{name}_kb", s3d.rect(440, 160, r=10), 20), "plastic", color="#c4bcab", roughness=0.75)
    s3d.at(kb_body, x=-40, y=10, z=0)
    s3d.chamfer(kb_body, 3, edges="top")

    # Key rows: 5 rows of caps + spacebar. One joined mesh.
    keycap = _mat(s3d.box(f"{name}_keycap", 21, 17, 9), "plastic", color="#8d8677", roughness=0.8)
    keys = s3d.at(keycap, on=s3d.grid(15, 5, 25, 22).move(x=-40, y=14, z=20))
    space = _mat(s3d.box(f"{name}_space", 150, 17, 9), "plastic", color="#8d8677", roughness=0.8)
    s3d.at(space, x=-40, y=78, z=20)
    kb = s3d.join(kb_body, keys, space)

    mouse = _mat(s3d.dome(f"{name}_mouse", 66, 30), "plastic", color="#bfb7a6", roughness=0.6)
    s3d.at(mouse, x=290, y=6, z=6)
    wheel = _mat(s3d.cylinder(f"{name}_wheel", 14, 8), "rubber", color="#2a2e35", roughness=0.8)
    s3d.at(wheel, rx=90, x=290, y=30, z=22)
    kb_cable = _mat(s3d.wire(f"{name}_usb", [(-40, -70, 8), (-120, -120, 8), (-240, -95, 8)], 5), "rubber", color="#111114", roughness=0.9)
    mouse_cable = _mat(s3d.wire(f"{name}_mouse_cable", [(290, -20, 8), (250, -95, 8), (120, -128, 8)], 4), "rubber", color="#111114", roughness=0.9)

    return s3d.group(f"{name}_km", pad, kb, mouse, wheel, kb_cable, mouse_cable)


def build_cpu_tower(name="cpu", case_color="#2a2d34"):
    """Mid-tower PC case with front bezel, drive bays, buttons, vents and feet."""
    case = _mat(s3d.box(f"{name}_case", 200, 440, 420), "painted_metal", color=case_color, roughness=0.6)
    s3d.soften(case, 10, angle=50)

    front = _mat(s3d.box(f"{name}_front", 196, 20, 412), "plastic", color="#1b1d22", roughness=0.75)
    s3d.at(front, y=220, z=4)

    odd = _mat(s3d.box(f"{name}_odd", 155, 12, 42), "plastic", color="#3d414a", roughness=0.7)
    s3d.at(odd, y=228, z=335)
    odd_tray = _mat(s3d.box(f"{name}_odd_tray", 130, 6, 12), "painted_metal", color="#25282e", roughness=0.5)
    s3d.at(odd_tray, y=234, z=350)

    floppy = _mat(s3d.box(f"{name}_floppy", 110, 10, 26), "plastic", color="#33363d", roughness=0.7)
    s3d.at(floppy, y=228, z=290)

    pwr = _mat(s3d.cylinder(f"{name}_pwr", 26, 14), "light", color="#42a5f5", emission=2.5)
    s3d.at(pwr, rx=90, y=228, z=210)
    reset = _mat(s3d.cylinder(f"{name}_reset", 16, 10), "plastic", color="#5a5f68", roughness=0.6)
    s3d.at(reset, rx=90, y=228, z=180)
    usb = _mat(s3d.box(f"{name}_usb", 60, 8, 16), "plastic", color="#111318", roughness=0.8)
    s3d.at(usb, y=230, z=140)

    # Front intake vents.
    vents = []
    for i in range(4):
        v = _mat(s3d.box(f"{name}_fvent_{i}", 130, 6, 7), "plastic", color="#14161a", roughness=0.85)
        s3d.at(v, y=232, z=60 + i * 16)
        vents.append(v)

    # Side-panel sticker + feet.
    sticker = _mat(s3d.box(f"{name}_sticker", 90, 3, 60), "plastic", color="#d97706", roughness=0.7)
    s3d.at(sticker, x=30, y=-221, z=300)
    feet = []
    for sx in (-80, 80):
        for sy in (-190, 190):
            f = _mat(s3d.cylinder(f"{name}_foot_{sx}_{sy}", 26, 12), "rubber", color="#0b0c0e", roughness=0.95)
            s3d.at(f, x=sx, y=sy, z=-12)
            feet.append(f)

    return s3d.group(f"{name}_tower", case, front, odd, odd_tray, floppy, pwr, reset, usb, *vents, sticker, *feet)


# ---------------------------------------------------------------------------
# Scene assets
# ---------------------------------------------------------------------------

def build_warnet_booth():
    """Indonesian 2009 warnet cubicle: desk, dividers, CRT, peripherals, snacks."""
    s3d.empty_scene()
    s3d.units("mm")

    desk_w, desk_d, desk_h = 1150, 700, 740
    top_t = 32

    top = _mat(s3d.extrude("booth_top", s3d.rect(desk_w, desk_d, r=70), top_t), "walnut", color="#4a2e1d", roughness=0.78)
    s3d.at(top, z=desk_h - top_t)
    s3d.chamfer(top, 12, edges="top")
    # Cable grommet at the back of the desk.
    s3d.hole(top, 46, on=top.face("top").move(x=430, y=-250), depth=top_t)

    side_l = _mat(s3d.box("booth_side_l", 32, 740, 1220), "walnut", color="#3b2416", roughness=0.82)
    s3d.at(side_l, x=-desk_w / 2 - 16, y=20, z=0)
    s3d.soften(side_l, 12, angle=50)
    side_r = _mat(s3d.box("booth_side_r", 32, 740, 1220), "walnut", color="#3b2416", roughness=0.82)
    s3d.at(side_r, x=desk_w / 2 + 16, y=20, z=0)
    s3d.soften(side_r, 12, angle=50)

    back_p = _mat(s3d.box("booth_back", desk_w, 30, 1220), "walnut", color="#331e12", roughness=0.85)
    s3d.at(back_p, y=-340, z=0)
    s3d.soften(back_p, 12, angle=50)

    # Side divider trim caps.
    trims = []
    for sx in (-desk_w / 2 - 16, desk_w / 2 + 16):
        trim = _mat(s3d.box(f"booth_trim_{sx}", 40, 748, 18), "oak", color="#5a3a22", roughness=0.7)
        s3d.at(trim, x=sx, y=20, z=1220)
        trims.append(trim)

    shelf = _mat(s3d.box("booth_shelf", 320, 520, 24), "walnut", color="#3b2416", roughness=0.82)
    s3d.at(shelf, x=-380, y=-40, z=120)
    s3d.soften(shelf, 6, angle=50)

    cpu = build_cpu_tower("booth")
    s3d.at(cpu, x=-380, y=-30, z=138)

    crt = build_crt_monitor("booth")
    s3d.at(crt, x=20, y=-70, z=desk_h)

    periph = build_keyboard_mouse("booth")
    s3d.at(periph, x=20, y=160, z=desk_h)

    # Headset with ear cups resting on the desk.
    band = _mat(s3d.torus("headset_band", 150, 14), "plastic", color="#1e2228", roughness=0.6)
    s3d.at(band, x=410, y=120, z=desk_h + 15, rx=90)
    cup_l = _mat(s3d.cylinder("headset_cup_l", 62, 26), "plastic", color="#191c22", roughness=0.55)
    s3d.at(cup_l, rx=90, x=410 - 75, y=120, z=desk_h + 15)
    cup_r = _mat(s3d.cylinder("headset_cup_r", 62, 26), "plastic", color="#191c22", roughness=0.55)
    s3d.at(cup_r, rx=90, x=410 + 75, y=120, z=desk_h + 15)

    # Small warnet clutter: energy drink can + cup noodle + tissue box.
    can = _mat(s3d.cylinder("booth_can", 62, 130), "brushed_steel", color="#8a1c1c", roughness=0.35, metallic=0.6)
    s3d.at(can, x=-450, y=230, z=desk_h)
    can_top = _mat(s3d.cylinder("booth_can_top", 54, 10), "chrome", color="#c7ccd4", roughness=0.2, metallic=0.9)
    s3d.at(can_top, x=-450, y=230, z=desk_h + 130)
    cup = _mat(s3d.cylinder("booth_cup", 92, 90), "plastic", color="#e8e2d2", roughness=0.7)
    s3d.at(cup, x=250, y=222, z=desk_h + 1)
    cup_lid = _mat(s3d.cylinder("booth_cup_lid", 98, 12), "chrome", color="#c9ced6", roughness=0.25, metallic=0.8)
    s3d.at(cup_lid, x=250, y=222, z=desk_h + 91)
    tissue = _mat(s3d.box("booth_tissue", 130, 80, 60), "plastic", color="#b7d3e8", roughness=0.6)
    s3d.at(tissue, x=470, y=-220, z=desk_h + 2)
    tissue_paper = _mat(s3d.wedge("booth_tissue_paper", 60, 30, 34, top=18), "fabric", color="#f3f4f6", roughness=0.9)
    s3d.at(tissue_paper, x=470, y=-220, z=desk_h + 62)

    return s3d.assembly(
        "WarnetBooth", top, side_l, side_r, back_p, *trims, shelf, cpu, crt, periph,
        band, cup_l, cup_r, can, can_top, cup, cup_lid, tissue, tissue_paper,
    )


def build_plastic_chair():
    """Warnet office chair with a 5-star caster base, facing -Y (towards desk)."""
    s3d.empty_scene()
    s3d.units("mm")

    import math

    seat_h = 440
    parts = []

    # 5-star base arms + casters, fused into one hub so no part floats.
    hub = _mat(s3d.cylinder("base_hub", 190, 46), "plastic", color="#1b1e24", roughness=0.6)
    s3d.at(hub, z=18)
    base = hub
    for i in range(5):
        ang = i * 72.0
        rad = math.radians(ang)
        cx = math.cos(rad) * 130
        cy = math.sin(rad) * 130
        arm = _mat(s3d.box(f"base_arm_{i}", 62, 270, 34), "plastic", color="#1b1e24", roughness=0.6)
        s3d.at(arm, x=cx, y=cy, z=32, rz=ang)
        stem = _mat(s3d.cylinder(f"caster_stem_{i}", 26, 70), "steel", color="#5b616b", roughness=0.4, metallic=0.7)
        s3d.at(stem, x=cx * 1.85, y=cy * 1.85, z=0)
        caster = _mat(s3d.sphere(f"caster_{i}", 58), "rubber", color="#0d0e11", roughness=0.85)
        s3d.at(caster, x=cx * 1.85, y=cy * 1.85, z=16)
        base = s3d.join(base, s3d.join(arm, stem, caster))
    parts.append(base)

    # Gas lift + seat plate.
    lift = _mat(s3d.cylinder("lift", 56, 250), "chrome", color="#9aa1ab", roughness=0.25, metallic=0.9)
    s3d.at(lift, z=150)
    plate = _mat(s3d.box("seat_plate", 300, 280, 26), "painted_metal", color="#23262c", roughness=0.5)
    s3d.at(plate, z=seat_h - 50)
    parts += [lift, plate]

    # Cushioned seat.
    seat = _mat(s3d.extrude("seat", s3d.rect(430, 410, r=46), 62), "leather", color="#1d222b", roughness=0.75)
    s3d.at(seat, z=seat_h - 26)
    s3d.soften(seat, 8, angle=40)
    parts.append(seat)

    # Backrest frame + cushion, leaning back slightly.
    spine = _mat(s3d.box("spine", 44, 36, 380), "painted_metal", color="#23262c", roughness=0.5)
    s3d.at(spine, y=200, z=seat_h + 20)
    s3d.soften(spine, 2, angle=60)
    back = _mat(s3d.extrude("backrest", s3d.rect(400, 60, r=22), 300), "leather", color="#1d222b", roughness=0.75)
    s3d.at(back, y=205, z=seat_h + 120, rx=-8)
    s3d.soften(back, 8, angle=40)
    s3d.soften(back, 6, angle=40)
    parts += [spine, back]

    # Armrests.
    for sx in (-215, 215):
        post = _mat(s3d.box(f"arm_post_{sx}", 28, 28, 180), "painted_metal", color="#23262c", roughness=0.5)
        s3d.at(post, x=sx, y=40, z=seat_h - 10)
        s3d.soften(post, 2, angle=60)
        pad = _mat(s3d.box(f"arm_pad_{sx}", 52, 270, 26), "rubber", color="#15181d", roughness=0.8)
        s3d.at(pad, x=sx, y=30, z=seat_h + 170)
        s3d.soften(pad, 5, angle=40)
        parts += [post, pad]

    return s3d.assembly("PlasticChair", *parts)


def build_customer_npc():
    """Stylized seated warnet customer in a hoodie with headphones, facing -Y."""
    s3d.empty_scene()
    s3d.units("mm")

    hoodie = "#2d3b4e"
    hoodie_dark = "#24303f"
    pants = "#1a1f29"
    skin = "#b89680"
    hair = "#141214"
    shoe = "#111114"

    # Shoes flat on the floor.
    shoe_l = _mat(s3d.box("shoe_l", 105, 230, 70), "rubber", color=shoe, roughness=0.8)
    s3d.at(shoe_l, x=-105, y=-230, z=0)
    s3d.soften(shoe_l, 10)
    shoe_r = _mat(s3d.box("shoe_r", 105, 230, 70), "rubber", color=shoe, roughness=0.8)
    s3d.at(shoe_r, x=105, y=-230, z=0)
    s3d.soften(shoe_r, 10)

    # Lower legs + knees.
    calf_l = _mat(s3d.cylinder("calf_l", 105, 410), "fabric", color=pants, roughness=0.9)
    s3d.at(calf_l, x=-105, y=-190, z=60)
    calf_r = _mat(s3d.cylinder("calf_r", 105, 410), "fabric", color=pants, roughness=0.9)
    s3d.at(calf_r, x=105, y=-190, z=60)
    knee_l = _mat(s3d.sphere("knee_l", 112), "fabric", color=pants, roughness=0.9)
    s3d.at(knee_l, x=-105, y=110, z=470)
    knee_r = _mat(s3d.sphere("knee_r", 112), "fabric", color=pants, roughness=0.9)
    s3d.at(knee_r, x=105, y=110, z=470)

    # Thighs forward towards the desk.
    thigh_l = _mat(s3d.cylinder("thigh_l", 128, 360), "fabric", color=pants, roughness=0.9)
    s3d.at(thigh_l, rx=90, x=-105, y=110, z=520)
    thigh_r = _mat(s3d.cylinder("thigh_r", 128, 360), "fabric", color=pants, roughness=0.9)
    s3d.at(thigh_r, rx=90, x=105, y=110, z=520)

    pelvis = _mat(s3d.box("pelvis", 320, 240, 130), "fabric", color=pants, roughness=0.9)
    s3d.at(pelvis, y=50, z=500)
    s3d.soften(pelvis, 14)

    # Hoodie torso, tapered.
    torso = _mat(
        s3d.loft(
            "torso",
            s3d.station(0, 330, 230, n=3),
            s3d.station(260, 360, 240, n=3),
            s3d.station(470, 400, 250, n=3),
        ),
        "fabric",
        color=hoodie,
        roughness=0.88,
    )
    s3d.at(torso, y=60, z=580)

    # Kangaroo pocket, drawstrings, zipper line.
    pocket = _mat(s3d.box("hoodie_pocket", 230, 26, 110), "fabric", color=hoodie_dark, roughness=0.9)
    s3d.at(pocket, y=-72, z=680)
    for sx in (-42, 42):
        string = _mat(s3d.wire(f"drawstring_{sx}", [(sx, 15, 990), (sx + 6, -40, 940), (sx - 4, -48, 900)], 5), "fabric", color="#d8d2c4", roughness=0.9)
        s3d.at(string, z=0)
    zip_line = _mat(s3d.box("zipper", 8, 12, 360), "brushed_steel", color="#3a3f47", roughness=0.4, metallic=0.6)
    s3d.at(zip_line, y=60, z=640)

    # Hood collar folded behind the neck.
    hood = _mat(s3d.torus("hood", 200, 56), "fabric", color=hoodie, roughness=0.88)
    s3d.at(hood, y=70, z=1020, rx=18)

    neck = _mat(s3d.cylinder("neck", 95, 100), "fabric", color=skin, roughness=0.7)
    s3d.at(neck, y=55, z=1020)

    # Head: rounded superellipse, jaw slightly narrower via loft.
    head = _mat(
        s3d.loft(
            "head",
            s3d.station(0, 170, 190, n=2.6),
            s3d.station(90, 190, 205, n=2.5),
            s3d.station(190, 180, 195, n=2.4),
        ),
        "fabric",
        color=skin,
        roughness=0.7,
    )
    s3d.at(head, y=40, z=1080)
    s3d.soften(head, 12, angle=35)

    # Hair cap + side fringe.
    hair_cap = _mat(s3d.dome("hair", 230, 140), "fabric", color=hair, roughness=0.9)
    s3d.at(hair_cap, y=42, z=1195)
    fringe = _mat(s3d.box("fringe", 200, 30, 52), "fabric", color=hair, roughness=0.9)
    s3d.at(fringe, y=138, z=1200)

    # Ears, eyes, brows, nose, mouth.
    face_parts = []
    for sx in (-96, 96):
        ear = _mat(s3d.sphere(f"ear_{sx}", 42), "fabric", color=skin, roughness=0.7)
        s3d.at(ear, x=sx, y=40, z=1145)
        face_parts.append(ear)
    eye_l = _mat(s3d.sphere("eye_l", 24), "glossy_plastic", color="#090a0d", roughness=0.2)
    s3d.at(eye_l, x=-44, y=142, z=1160)
    eye_r = _mat(s3d.sphere("eye_r", 24), "glossy_plastic", color="#090a0d", roughness=0.2)
    s3d.at(eye_r, x=44, y=142, z=1160)
    face_parts += [eye_l, eye_r]
    for sx in (-48, 48):
        brow = _mat(s3d.box(f"brow_{sx}", 52, 10, 9), "fabric", color=hair, roughness=0.9)
        s3d.at(brow, x=sx, y=146, z=1198)
        face_parts.append(brow)
    nose = _mat(s3d.wedge("nose", 30, 40, 34, top=14), "fabric", color=skin, roughness=0.7)
    s3d.at(nose, y=150, z=1145, rx=-90)
    mouth = _mat(s3d.box("mouth", 50, 8, 6), "fabric", color="#5d3b36", roughness=0.8)
    s3d.at(mouth, y=142, z=1095)

    # Headphones: band over the head + ear cups.
    hp_band = _mat(s3d.torus("hp_band", 250, 16), "plastic", color="#171a20", roughness=0.5)
    s3d.at(hp_band, y=40, z=1240, rx=90)
    hp_l = _mat(s3d.cylinder("hp_l", 72, 34), "plastic", color="#171a20", roughness=0.5)
    s3d.at(hp_l, rx=90, x=-108, y=40, z=1155)
    hp_r = _mat(s3d.cylinder("hp_r", 72, 34), "plastic", color="#171a20", roughness=0.5)
    s3d.at(hp_r, rx=90, x=108, y=40, z=1155)

    # Arms: shoulder, upper arm down-forward, forearm to keyboard, hands.
    arm_parts = []
    for side in (-1, 1):
        sh = _mat(s3d.sphere(f"sh_{side}", 115), "fabric", color=hoodie, roughness=0.88)
        s3d.at(sh, x=side * 215, y=55, z=930)
        upper = _mat(s3d.cylinder(f"upper_{side}", 92, 250), "fabric", color=hoodie, roughness=0.88)
        s3d.at(upper, rx=-10, x=side * 215, y=52, z=700)
        elbow = _mat(s3d.sphere(f"elbow_{side}", 96), "fabric", color=hoodie, roughness=0.88)
        s3d.at(elbow, x=side * 212, y=46, z=700)
        fore = _mat(s3d.cylinder(f"fore_{side}", 80, 270), "fabric", color=hoodie, roughness=0.88)
        s3d.at(fore, rx=88, x=side * 208, y=-60, z=710)
        hand = _mat(s3d.sphere(f"hand_{side}", 88), "fabric", color=skin, roughness=0.7)
        s3d.at(hand, x=side * 204, y=-170, z=702)
        arm_parts += [sh, upper, elbow, fore, hand]

    return s3d.assembly(
        "CustomerNPC",
        shoe_l, shoe_r, calf_l, calf_r, knee_l, knee_r, thigh_l, thigh_r,
        pelvis, torso, pocket, zip_line, hood, neck, head,
        hair_cap, fringe, *face_parts, nose, mouth, hp_band, hp_l, hp_r,
        *arm_parts,
    )


def build_operator_desk():
    """Operator billing counter with CRT, cash register, printer, phone and lamp."""
    s3d.empty_scene()
    s3d.units("mm")

    base = _mat(s3d.box("op_base", 2200, 820, 860), "walnut", color="#3a2316", roughness=0.78)
    s3d.soften(base, 26, angle=45)
    top = _mat(s3d.extrude("op_top", s3d.rect(2280, 900, r=80), 38), "oak", color="#523320", roughness=0.7)
    s3d.at(top, z=860)
    s3d.chamfer(top, 14, edges="top")

    riser = _mat(s3d.box("op_riser", 2200, 140, 160), "walnut", color="#2d1b10", roughness=0.8)
    s3d.at(riser, y=-340, z=898)
    s3d.soften(riser, 14, angle=45)

    crt = build_crt_monitor("op", body_color="#c2baa6", screen_color="#124a7a")
    s3d.at(crt, x=-100, y=-110, z=898)

    periph = build_keyboard_mouse("op")
    s3d.at(periph, x=-100, y=160, z=898)

    # Cash register with keypad (left of the CRT, clear of the riser and keyboard).
    cash = _mat(s3d.box("cash_box", 420, 400, 110), "painted_metal", color="#20232a", roughness=0.55)
    s3d.at(cash, x=-620, y=40, z=899)
    cash_key = _mat(s3d.box("cash_key", 34, 30, 12), "plastic", color="#d6d3c8", roughness=0.6)
    pad_keys = s3d.at(cash_key, on=s3d.grid(4, 3, 44, 38).move(x=-620, y=40, z=1009))
    cash_disp = _mat(s3d.box("cash_disp", 150, 60, 46), "light", color="#4ade80", emission=1.6)
    s3d.at(cash_disp, x=-620, y=-120, z=1020, rx=-18)

    # Receipt printer + paper.
    printer = _mat(s3d.box("printer", 160, 210, 130), "plastic", color="#2c3038", roughness=0.65)
    s3d.at(printer, x=740, y=20, z=1008)
    paper = _mat(s3d.box("receipt_paper", 90, 120, 4), "fabric", color="#f2efe6", roughness=0.9)
    s3d.at(paper, x=740, y=-60, z=1138, rx=-24)

    # Telephone with coiled cord.
    phone_base = _mat(s3d.box("phone_base", 210, 240, 60), "plastic", color="#1c1f25", roughness=0.6)
    s3d.at(phone_base, x=980, y=60, z=898)
    handset = _mat(s3d.box("handset", 260, 70, 50), "plastic", color="#24272e", roughness=0.55)
    s3d.at(handset, x=980, y=-20, z=958)
    phone_key = _mat(s3d.box("phone_key", 26, 22, 8), "plastic", color="#c9ccd2", roughness=0.6)
    phone_keys = s3d.at(phone_key, on=s3d.grid(3, 4, 40, 30).move(x=980, y=110, z=958))
    cord = _mat(s3d.wire("phone_cord", s3d.helix(34, 18, 260), 6), "rubber", color="#111216", roughness=0.9)
    s3d.at(cord, x=900, y=20, z=900)

    # Papers, pen cup.
    papers = _mat(s3d.box("papers", 220, 300, 18), "fabric", color="#e9e4d6", roughness=0.9)
    s3d.at(papers, x=-1020, y=180, z=897, rz=8)
    pen_cup = _mat(s3d.cylinder("pen_cup", 90, 120), "plastic", color="#2b2e35", roughness=0.6)
    s3d.at(pen_cup, x=-880, y=190, z=899)
    for i in range(3):
        pen = _mat(s3d.cylinder(f"pen_{i}", 12, 150), "plastic", color=["#ef4444", "#3b82f6", "#111827"][i], roughness=0.5)
        s3d.at(pen, x=-900 + i * 20, y=190 + i * 8, z=961, rx=8)

    # Desk lamp.
    lamp_base = _mat(s3d.cylinder("lamp_b", 150, 24), "painted_metal", color="#1c2228", roughness=0.5)
    s3d.at(lamp_base, x=-700, y=-60, z=897)
    lamp_arm = _mat(s3d.cylinder("lamp_a", 24, 340), "steel", color="#3a404a", roughness=0.4, metallic=0.8)
    s3d.at(lamp_arm, x=-700, y=-60, z=921)
    lamp_head = _mat(s3d.cone("lamp_h", 170, 110, d2=65), "painted_metal", color="#1c2228", roughness=0.5)
    s3d.at(lamp_head, x=-700, y=-20, z=1209, rx=30)
    lamp_bulb = _mat(s3d.sphere("lamp_bulb", 46), "light", color="#ffd9a0", emission=2.0)
    s3d.at(lamp_bulb, x=-700, y=-12, z=1214)

    # Front panel grooves to break up the slab
    for gz in (250, 620):
        gr = _mat(s3d.box(f"op_groove_h_{gz}", 2260, 8, 12), "plastic", color="#241408", roughness=0.85)
        s3d.at(gr, y=411, z=gz)
    for gx in (-700, 0, 700):
        gr = _mat(s3d.box(f"op_groove_v_{gx}", 10, 8, 690), "plastic", color="#241408", roughness=0.85)
        s3d.at(gr, x=gx, y=411, z=470)

    return s3d.assembly(
        "OperatorDesk", base, top, riser, crt, periph, cash, pad_keys, cash_disp,
        printer, paper, phone_base, handset, phone_keys, cord,
        papers, pen_cup, lamp_base, lamp_arm, lamp_head, lamp_bulb,
    )


def build_pc13_unit():
    """Cursed PC 13 workstation: dark metal, hazard tape, cables, old photo."""
    s3d.empty_scene()
    s3d.units("mm")

    desk = _mat(s3d.box("pc13_desk", 1100, 680, 740), "painted_metal", color="#1b1e23", roughness=0.75)
    s3d.soften(desk, 18, angle=45)
    top = _mat(s3d.box("pc13_top", 1140, 720, 30), "walnut", color="#281d18", roughness=0.85)
    s3d.at(top, z=740)
    s3d.soften(top, 12, angle=45)

    crt = build_crt_monitor("pc13", body_color="#6e6859", screen_color="#051317")
    s3d.at(crt, x=0, y=-80, z=770)

    cpu = build_cpu_tower("pc13", case_color="#181a1f")
    s3d.at(cpu, x=-390, y=-40, z=762)

    # Crossed hazard tape on the screen (front plane ~ y=+9 here).
    tape_parts = []
    for i, ang in enumerate((-24.0, 24.0)):
        tape = _mat(s3d.box(f"pc13_tape_{i}", 430, 8, 58), "plastic", color="#eab308", roughness=0.6)
        s3d.at(tape, x=0, y=9, z=925, rz=ang)
        tape_parts.append(tape)

    cable = _mat(
        s3d.wire("pc13_cable", [(-320, 80, 780), (-160, 180, 780), (-60, 100, 780), (40, 210, 780)], 18),
        "rubber", color="#111114", roughness=0.85,
    )
    cable2 = _mat(
        s3d.wire("pc13_cable2", [(300, 120, 790), (240, 260, 790), (180, 160, 790), (120, 300, 790)], 12),
        "rubber", color="#101114", roughness=0.85,
    )

    # Old dusty photo frame leaning on the desk.
    frame = _mat(s3d.box("pc13_frame", 120, 18, 150), "walnut", color="#3a2a1e", roughness=0.8)
    s3d.at(frame, x=350, y=40, z=770, rx=-10)
    photo = _mat(s3d.box("pc13_photo", 96, 4, 120), "fabric", color="#8a8f96", roughness=0.9)
    s3d.at(photo, x=350, y=51.5, z=785, rx=-10)

    rec_led = _led("pc13_rec", "#ef4444", 3.0, 16)
    s3d.at(rec_led, x=150, y=0, z=880)

    return s3d.assembly("PC13Unit", desk, top, crt, cpu, *tape_parts, cable, cable2, frame, photo, rec_led)


def build_router_rack():
    """Wall-mounted router/switch rack with ports, patch cables, antennas, LEDs."""
    s3d.empty_scene()
    s3d.units("mm")

    body = _mat(s3d.box("rack_body", 460, 220, 520), "painted_metal", color="#1b2028", roughness=0.5)
    s3d.soften(body, 4)
    s3d.soften(body, 12, angle=45)
    switch = _mat(s3d.box("switch", 380, 180, 75), "painted_metal", color="#2b3340", roughness=0.45)
    s3d.at(switch, y=35, z=300)
    s3d.soften(switch, 8, angle=50)

    # Port block: two rows of RJ45 ports.
    port = _mat(s3d.box("port", 22, 14, 20), "plastic", color="#0d0f12", roughness=0.8)
    ports = s3d.at(port, on=s3d.grid(8, 2, 34, 26).move(y=120, z=325))

    # Patch cables looping out of the ports.
    for i in range(4):
        c = _mat(
            s3d.wire(f"patch_{i}", [(i * 34 - 119, 126, 335), (i * 34 - 119, 220, 300), (i * 34 - 100, 240, 250)], 5),
            "rubber", color=["#3b82f6", "#ef4444", "#eab308", "#22c55e"][i], roughness=0.85,
        )

    ant_l = _mat(s3d.cylinder("ant_l", 18, 170), "rubber", color="#14161a", roughness=0.8)
    s3d.at(ant_l, x=-130, y=50, z=375)
    ant_r = _mat(s3d.cylinder("ant_r", 18, 170), "rubber", color="#14161a", roughness=0.8)
    s3d.at(ant_r, x=130, y=50, z=375)

    led_ok = _led("led_ok", "#22c55e", 2.5, 14)
    s3d.at(led_ok, x=-80, y=126, z=335)
    led_warn = _led("led_warn", "#f59e0b", 2.5, 14)
    s3d.at(led_warn, x=-40, y=126, z=335)
    led_pwr = _led("led_pwr", "#38bdf8", 2.5, 14)
    s3d.at(led_pwr, x=0, y=126, z=335)

    label = _mat(s3d.box("rack_label", 180, 6, 40), "plastic", color="#d6d3c8", roughness=0.7)
    s3d.at(label, y=112, z=430)

    return s3d.assembly("RouterRack", body, switch, ports, ant_l, ant_r, led_ok, led_warn, led_pwr, label)


def build_breaker_box():
    """Wall-mounted MCB panel with levers, hinge, stripe and warning label."""
    s3d.empty_scene()
    s3d.units("mm")

    casing = _mat(s3d.box("mcb_case", 420, 140, 560), "painted_metal", color="#484e57", roughness=0.55)
    s3d.soften(casing, 5)
    s3d.soften(casing, 14, angle=45)
    door = _mat(s3d.box("mcb_door", 360, 20, 480), "painted_metal", color="#5a616c", roughness=0.5)
    s3d.at(door, y=72, z=40)
    hinge = _mat(s3d.cylinder("mcb_hinge", 18, 420), "steel", color="#8b919b", roughness=0.35, metallic=0.8)
    s3d.at(hinge, x=-185, y=82, z=60)

    stripe = _mat(s3d.box("mcb_stripe", 260, 8, 55), "plastic", color="#eab308", roughness=0.6)
    s3d.at(stripe, y=82, z=460)
    label = _mat(s3d.box("mcb_label", 150, 6, 70), "plastic", color="#e5e2d8", roughness=0.7)
    s3d.at(label, y=84, z=380)

    # Row of breaker levers.
    levers = []
    for i in range(5):
        lever = _mat(s3d.box(f"mcb_lever_{i}", 30, 26, 90), "plastic", color="#18181b", roughness=0.6)
        s3d.at(lever, x=-120 + i * 60, y=88, z=200)
        toggle = _mat(s3d.box(f"mcb_toggle_{i}", 18, 10, 40), "plastic", color="#d1d5db", roughness=0.5)
        s3d.at(toggle, x=-120 + i * 60, y=100, z=255)
        levers += [lever, toggle]

    handle = _mat(s3d.box("mcb_handle", 26, 30, 95), "plastic", color="#18181b", roughness=0.6)
    s3d.at(handle, x=170, y=88, z=250)

    return s3d.assembly("BreakerBox", casing, door, hinge, stripe, label, *levers, handle)


def build_ceiling_lamp():
    """Twin-tube fluorescent fixture with reflector, end caps and hanging chains."""
    s3d.empty_scene()
    s3d.units("mm")

    hood = _mat(s3d.wedge("lamp_hood", 1320, 260, 75), "painted_metal", color="#b8bec7", roughness=0.55)
    s3d.at(hood, z=55, rx=180)
    tube_a = _mat(s3d.cylinder("tube_a", 34, 1220), "light", color="#d9f2ff", emission=3.0)
    s3d.at(tube_a, ry=90, x=-610, y=-45, z=18)
    tube_b = _mat(s3d.cylinder("tube_b", 34, 1220), "light", color="#d9f2ff", emission=3.0)
    s3d.at(tube_b, ry=90, x=-610, y=45, z=18)

    caps = []
    for sx in (-640, 610):
        for sy in (-45, 45):
            cap = _mat(s3d.cylinder(f"cap_{sx}_{sy}", 48, 40), "plastic", color="#d8dde4", roughness=0.5)
            s3d.at(cap, ry=90, x=sx, y=sy, z=8)
            caps.append(cap)

    chains = []
    for sx in (-500, 500):
        chain = _mat(s3d.wire(f"chain_{sx}", s3d.helix(26, 26, 240), 7), "steel", color="#5b616b", roughness=0.4, metallic=0.8)
        s3d.at(chain, x=sx, z=70)
        chains.append(chain)

    return s3d.assembly("CeilingLamp", hood, tube_a, tube_b, *caps, *chains)


def build_cctv_cam():
    """Security camera pointing +Y with bracket, IR ring and red REC LED."""
    s3d.empty_scene()
    s3d.units("mm")

    mount = _mat(s3d.box("mount", 110, 28, 110), "painted_metal", color="#2a2d34", roughness=0.55)
    s3d.at(mount, y=-140, z=40)
    arm = _mat(s3d.cylinder("arm", 32, 160), "steel", color="#3a3f48", roughness=0.45, metallic=0.8)
    s3d.at(arm, rx=90, y=-120, z=95)
    body = _mat(s3d.box("cam_body", 115, 220, 95), "plastic", color="#d2d5dc", roughness=0.55)
    s3d.at(body, y=40, z=30)
    s3d.soften(body, 6)
    lens_ring = _mat(s3d.cylinder("lens_ring", 86, 26), "plastic", color="#1a1d22", roughness=0.5)
    s3d.at(lens_ring, rx=-90, y=150, z=76)
    lens = _mat(s3d.cylinder("cam_lens", 60, 30), "glossy_plastic", color="#0c0f14", roughness=0.2)
    s3d.at(lens, rx=-90, y=160, z=76)
    led = _led("rec_led", "#ef4444", 3.0, 18)
    s3d.at(led, x=38, y=155, z=105)
    ir_ring = []
    for i in range(6):
        import math as _m
        a = _m.radians(i * 60)
        ir = _led(f"ir_{i}", "#cfd8ff", 0.6, 9)
        s3d.at(ir, x=_m.cos(a) * 52, y=152, z=76 + _m.sin(a) * 52)
        ir_ring.append(ir)
    cable = _mat(s3d.wire("cam_cable", [(0, -120, 100), (0, -170, 150), (30, -190, 220)], 7), "rubber", color="#111216", roughness=0.9)

    return s3d.assembly("CCTVCam", mount, arm, body, lens_ring, lens, led, *ir_ring, cable)


# ---------------------------------------------------------------------------
# New set-dressing props
# ---------------------------------------------------------------------------

def build_snack_rack():
    """Wire snack rack with chips bags, cup noodles and bottles."""
    s3d.empty_scene()
    s3d.units("mm")

    parts = []
    frame_mat = ("painted_metal", "#2a2d33", 0.5)
    for sx in (-260, 260):
        for sy in (-160, 160):
            post = _mat(s3d.box(f"post_{sx}_{sy}", 18, 18, 1500), "painted_metal", color="#2a2d33", roughness=0.5)
            s3d.at(post, x=sx, y=sy, z=0)
            parts.append(post)
    for level in range(4):
        shelf = _mat(s3d.box(f"shelf_{level}", 540, 340, 14), "painted_metal", color="#34383f", roughness=0.55)
        s3d.at(shelf, z=380 + level * 340)
        parts.append(shelf)

    snack_colors = ["#ef4444", "#f59e0b", "#22c55e", "#3b82f6", "#eab308", "#a855f7"]
    idx = 0
    for level in range(3):
        for i in range(5):
            bag = _mat(
                s3d.box(f"snack_{level}_{i}", 78, 60, 130),
                "plastic",
                color=snack_colors[idx % len(snack_colors)],
                roughness=0.65,
            )
            s3d.at(bag, x=-200 + i * 100, y=80, z=394 + level * 340)
            parts.append(bag)
            idx += 1
        for i in range(3):
            cup = _mat(s3d.cylinder(f"cup_{level}_{i}", 70, 95), "plastic", color="#e8e2d2", roughness=0.7)
            s3d.at(cup, x=-190 + i * 90, y=-90, z=394 + level * 340)
            parts.append(cup)

    sign = _mat(s3d.box("rack_sign", 520, 20, 80), "plastic", color="#b91c1c", roughness=0.6)
    s3d.at(sign, y=170, z=1560)
    parts.append(sign)

    return s3d.assembly("SnackRack", *parts)


def build_water_dispenser():
    """Gallon water dispenser with hot/cold taps and drip tray."""
    s3d.empty_scene()
    s3d.units("mm")

    body = _mat(s3d.box("wd_body", 340, 360, 980), "plastic", color="#e5e7eb", roughness=0.55)
    s3d.soften(body, 10)
    top = _mat(s3d.box("wd_top", 300, 320, 80), "plastic", color="#d1d5db", roughness=0.5)
    s3d.at(top, z=980)
    bottle = _mat(s3d.cylinder("wd_bottle", 260, 420), "glass", color="#7dd3fc", roughness=0.15, opacity=0.7)
    s3d.at(bottle, z=1040)
    bottle_neck = _mat(s3d.cylinder("wd_neck", 100, 90), "glass", color="#7dd3fc", roughness=0.15, opacity=0.7)
    s3d.at(bottle_neck, z=1460)

    tray = _mat(s3d.box("wd_tray", 220, 120, 26), "plastic", color="#9ca3af", roughness=0.6)
    s3d.at(tray, y=-190, z=420)
    taps = []
    for i, col in enumerate(("#ef4444", "#3b82f6")):
        tap = _mat(s3d.cylinder(f"wd_tap_{i}", 40, 70), "plastic", color=col, roughness=0.5)
        s3d.at(tap, rx=90, x=-70 + i * 140, y=-190, z=520)
        taps.append(tap)

    return s3d.assembly("WaterDispenser", body, top, bottle, bottle_neck, tray, *taps)


def build_desk_fan():
    """Small desk fan; the FanBlades node is a separate pivot Godot can spin."""
    s3d.empty_scene()
    s3d.units("mm")
    import math

    base = _mat(s3d.cylinder("fan_base", 260, 40), "plastic", color="#1f242b", roughness=0.55)
    pole = _mat(s3d.cylinder("fan_pole", 34, 320), "painted_metal", color="#2b3038", roughness=0.45)
    s3d.at(pole, z=40)
    motor = _mat(s3d.cylinder("fan_motor", 150, 130), "plastic", color="#252a32", roughness=0.5)
    s3d.at(motor, rx=-90, z=360)

    # Rotor centred on its own axis, then turned to face -Y.
    hub = _mat(s3d.cylinder("fan_hub", 74, 60), "chrome", color="#c7ccd4", roughness=0.2, metallic=0.9)
    s3d.at(hub, z=-30)
    blades = []
    for i in range(3):
        a = math.radians(i * 120)
        blade = _mat(s3d.box(f"blade_{i}", 68, 150, 7), "plastic", color="#aeb6c2", roughness=0.35)
        s3d.at(blade, x=math.cos(a) * 78, y=math.sin(a) * 78, z=-3, rz=math.degrees(a) - 90)
        blades.append(blade)
    rotor = s3d.group("FanBlades", s3d.join(hub, *blades))
    s3d.at(rotor, rx=90, y=-40, z=360)

    # Guard: outer band from the motor to the front ring + joined front grille.
    band = _mat(s3d.tube("fan_band", 400, 386, 210), "painted_metal", color="#6b7280", roughness=0.4, metallic=0.6)
    s3d.at(band, rx=90, y=10, z=360)
    ring = _mat(s3d.torus("guard_ring", 380, 7), "steel", color="#7b828c", roughness=0.35, metallic=0.8)
    s3d.at(ring, rx=90, y=-196, z=360)
    spokes = []
    for i in range(8):
        a = math.radians(i * 45)
        sp = _mat(s3d.box(f"spoke_{i}", 6, 5, 170), "steel", color="#7b828c", roughness=0.35, metallic=0.8)
        s3d.at(sp, x=math.cos(a) * 20, y=-198.5, z=360 + math.sin(a) * 20, ry=90 - math.degrees(a))
        spokes.append(sp)
    badge = _mat(s3d.cylinder("fan_badge", 64, 14), "chrome", color="#d0d5dc", roughness=0.2, metallic=0.9)
    s3d.at(badge, rx=90, y=-184, z=360)
    guard = s3d.join(ring, *spokes, badge)

    return s3d.assembly("DeskFan", base, pole, motor, rotor, band, guard)


def build_wall_clock():
    """Round wall clock frozen at 23:45, hands as separate nodes."""
    s3d.empty_scene()
    s3d.units("mm")

    rim = _mat(s3d.torus("clock_rim", 420, 36), "plastic", color="#1c1f24", roughness=0.5)
    s3d.at(rim, z=0)
    face = _mat(s3d.cylinder("clock_face", 380, 18), "ceramic", color="#efece2", roughness=0.6)
    s3d.at(face, z=6)
    ticks = _mat(s3d.box("tick", 10, 34, 6), "plastic", color="#1c1f24", roughness=0.5)
    ticks = s3d.at(ticks, on=s3d.ring(12, 165).move(z=22))
    hand_h = _mat(s3d.box("ClockHourHand", 22, 110, 6), "plastic", color="#14161a", roughness=0.4)
    s3d.at(hand_h, y=35, z=26, rz=-112.5)
    hand_m = _mat(s3d.box("ClockMinuteHand", 14, 160, 6), "plastic", color="#14161a", roughness=0.4)
    s3d.at(hand_m, y=45, z=30, rz=-270)
    pin = _mat(s3d.cylinder("clock_pin", 26, 22), "chrome", color="#c7ccd4", roughness=0.2, metallic=0.9)
    s3d.at(pin, z=30)

    return s3d.assembly("WallClock", rim, face, ticks, hand_h, hand_m, pin)



def build_trash_bin():
    """Open steel bin with a black liner bag and crumpled paper."""
    s3d.empty_scene()
    s3d.units("mm")

    body = _mat(s3d.tube("bin_body", 340, 300, 560), "painted_metal", color="#3c4a46", roughness=0.55)
    base = _mat(s3d.cylinder("bin_base", 316, 26), "rubber", color="#14181a", roughness=0.9)
    s3d.at(base, z=-8)
    rim = _mat(s3d.torus("bin_rim", 342, 26), "painted_metal", color="#4a5a55", roughness=0.5)
    s3d.at(rim, z=548)
    bag = _mat(s3d.cylinder("bin_bag", 304, 90), "plastic", color="#0e1012", roughness=0.85)
    s3d.at(bag, z=462)

    papers = []
    for i, (px, py, pz, d) in enumerate([(-58, 38, 566, 104), (48, -34, 580, 90), (12, 66, 596, 76)]):
        crumple = _mat(s3d.sphere(f"bin_paper_{i}", d), "fabric", color="#d8d2c2", roughness=0.95)
        s3d.at(crumple, x=px, y=py, z=pz)
        papers.append(crumple)

    return s3d.assembly("TrashBin", body, base, rim, bag, *papers)


def build_wall_pipe():
    """Wall conduit run with brackets and a valve wheel."""
    s3d.empty_scene()
    s3d.units("mm")

    path = [(0, 0, 60), (0, 0, 1180), (0, 0, 1300), (0, 300, 1300), (0, 300, 1430)]
    pipe = _mat(s3d.wire("pipe", path, 64, fillet=90), "painted_metal", color="#6d5b45", roughness=0.45, metallic=0.35)

    parts = [pipe]
    for z in (380, 900):
        plate = _mat(s3d.box(f"pipe_plate_{z}", 120, 28, 92), "steel", color="#4a4038", roughness=0.55, metallic=0.5)
        s3d.at(plate, x=-42, z=z)
        ring = _mat(s3d.torus(f"pipe_ring_{z}", 96, 16), "steel", color="#4a4038", roughness=0.5, metallic=0.6)
        s3d.at(ring, z=z)
        parts += [plate, ring]

    valve = _mat(s3d.box("pipe_valve", 130, 130, 120), "painted_metal", color="#5b4a37", roughness=0.5, metallic=0.3)
    s3d.at(valve, z=700)
    wheel = _mat(s3d.torus("pipe_wheel", 200, 20), "steel", color="#7a6a55", roughness=0.4, metallic=0.6)
    s3d.at(wheel, z=770)
    stem = _mat(s3d.cylinder("pipe_stem", 26, 70), "steel", color="#7a6a55", roughness=0.4, metallic=0.6)
    s3d.at(stem, z=705)
    parts += [valve, wheel, stem]

    return s3d.assembly("WallPipe", *parts)


# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------

def main():
    out_dir = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "models")
    os.makedirs(out_dir, exist_ok=True)

    builders = {
        "warnet_booth.glb": build_warnet_booth,
        "plastic_chair.glb": build_plastic_chair,
        "customer_npc.glb": build_customer_npc,
        "operator_desk.glb": build_operator_desk,
        "pc13_unit.glb": build_pc13_unit,
        "router_rack.glb": build_router_rack,
        "breaker_box.glb": build_breaker_box,
        "ceiling_lamp.glb": build_ceiling_lamp,
        "cctv_cam.glb": build_cctv_cam,
        "snack_rack.glb": build_snack_rack,
        "water_dispenser.glb": build_water_dispenser,
        "desk_fan.glb": build_desk_fan,
        "wall_clock.glb": build_wall_clock,
        "trash_bin.glb": build_trash_bin,
        "wall_pipe.glb": build_wall_pipe,
    }

    for fname, fn in builders.items():
        asm = fn()
        out_path = os.path.join(out_dir, fname)
        s3d.export(asm, out_path)
        size_kb = os.path.getsize(out_path) / 1024.0
        print(f"EXPORTED {fname}: {size_kb:.1f} KB")


if __name__ == "__main__":
    main()
