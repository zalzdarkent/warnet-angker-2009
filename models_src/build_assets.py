"""Parametric Stylized 3D Horror assets for Warnet Angker 2009 using Sand3D."""

import os
import sand3d as s3d


def _mat(ob, kind, color=None, roughness=None, metallic=None, emission=None):
    return s3d.material(
        ob,
        kind,
        color=color,
        roughness=roughness,
        metallic=metallic,
        emission=emission,
    )


def build_crt_monitor(name="crt", body_color="#b8b09c", screen_color="#0f2832"):
    """Retro 2009 beige/aged CRT monitor facing +Y (front bezel towards +Y)."""
    # Front bezel shell
    bezel = _mat(
        s3d.box(f"{name}_bezel", 440, 140, 380),
        "plastic",
        color=body_color,
        roughness=0.72,
    )
    s3d.at(bezel, y=20, z=90)

    # Recessed dark screen glass on +Y face (actually protrudes slightly in front of recess)
    glass = _mat(
        s3d.box(f"{name}_glass", 350, 22, 270),
        "glossy_plastic",
        color=screen_color,
        roughness=0.18,
    )
    s3d.at(glass, y=88, z=145)

    # Tapered CRT rear housing (wider at front near bezel, narrower toward -Y back)
    rear = _mat(
        s3d.loft(
            f"{name}_rear",
            s3d.station(0, 410, 350, x=0, y=0, n=4),
            s3d.station(210, 230, 210, x=0, y=0, n=3),
        ),
        "plastic",
        color=body_color,
        roughness=0.75,
    )
    # rx=90 maps +Z station axis to -Y (backward behind bezel)
    s3d.at(rear, rx=90, y=-48, z=280)

    # Stand neck & swivel base
    neck = _mat(
        s3d.cylinder(f"{name}_neck", 130, 65),
        "plastic",
        color="#8a8272",
        roughness=0.75,
    )
    s3d.at(neck, y=-20, z=30)

    base = _mat(
        s3d.extrude(f"{name}_base", s3d.rect(260, 240, r=24), 30),
        "plastic",
        color="#8a8272",
        roughness=0.75,
    )
    s3d.at(base, y=-20, z=0)

    # Power LED on bottom-right of bezel
    led = _mat(
        s3d.box(f"{name}_led", 16, 10, 10),
        "light",
        color="#38d973",
        emission=2.5,
    )
    s3d.at(led, x=155, y=90, z=110)

    return s3d.group(f"{name}_crt", bezel, glass, rear, neck, base, led)


def build_keyboard_mouse(name="periph"):
    """Retro keyboard, mouse, and worn mousepad on Z=0."""
    pad = _mat(
        s3d.extrude(f"{name}_pad", s3d.rect(220, 240, r=14), 6),
        "rubber",
        color="#1d242b",
        roughness=0.9,
    )
    s3d.at(pad, x=280, y=0, z=0)

    kb_body = _mat(
        s3d.extrude(f"{name}_kb", s3d.rect(430, 155, r=8), 22),
        "plastic",
        color="#c4bcab",
        roughness=0.75,
    )
    s3d.at(kb_body, x=-40, y=10, z=0)

    keys = _mat(
        s3d.box(f"{name}_keys", 395, 115, 10),
        "plastic",
        color="#8d8677",
        roughness=0.8,
    )
    s3d.at(keys, x=-40, y=10, z=20)

    mouse = _mat(
        s3d.dome(f"{name}_mouse", 65, 34),
        "plastic",
        color="#bfb7a6",
        roughness=0.65,
    )
    s3d.at(mouse, x=280, y=10, z=6)

    return s3d.group(f"{name}_km", pad, kb_body, keys, mouse)


def build_cpu_tower(name="cpu", case_color="#2a2d34"):
    """Mid-tower PC case with front bezel, optical drive, and power button."""
    case = _mat(
        s3d.box(f"{name}_case", 200, 440, 420),
        "painted_metal",
        color=case_color,
        roughness=0.6,
    )
    front = _mat(
        s3d.box(f"{name}_front", 196, 20, 412),
        "plastic",
        color="#1b1d22",
        roughness=0.75,
    )
    s3d.at(front, y=220, z=4)

    odd = _mat(
        s3d.box(f"{name}_odd", 155, 12, 42),
        "plastic",
        color="#3d414a",
        roughness=0.7,
    )
    s3d.at(odd, y=228, z=335)

    pwr = _mat(
        s3d.cylinder(f"{name}_pwr", 24, 14),
        "light",
        color="#42a5f5",
        emission=2.5,
    )
    s3d.at(pwr, rx=90, y=228, z=210)

    return s3d.group(f"{name}_tower", case, front, odd, pwr)


def build_warnet_booth():
    """Indonesian 2009 warnet cubicle desk + CRT + keyboard + CPU + headphones."""
    s3d.empty_scene()
    s3d.units("mm")

    desk_w, desk_d, desk_h = 1150, 700, 740
    top_t = 32

    # Tabletop
    top = _mat(
        s3d.extrude("booth_top", s3d.rect(desk_w, desk_d, r=10), top_t),
        "walnut",
        color="#4a2e1d",
        roughness=0.78,
    )
    s3d.at(top, z=desk_h - top_t)

    # Back panel & two side divider walls (typical warnet bilik, compact height so monitor/NPC visible)
    side_l = _mat(
        s3d.box("booth_side_l", 32, 740, 1220),
        "walnut",
        color="#3b2416",
        roughness=0.82,
    )
    s3d.at(side_l, x=-desk_w / 2 - 16, y=20, z=0)

    side_r = _mat(
        s3d.box("booth_side_r", 32, 740, 1220),
        "walnut",
        color="#3b2416",
        roughness=0.82,
    )
    s3d.at(side_r, x=desk_w / 2 + 16, y=20, z=0)

    back_p = _mat(
        s3d.box("booth_back", desk_w, 30, 1220),
        "walnut",
        color="#331e12",
        roughness=0.85,
    )
    s3d.at(back_p, y=-desk_d / 2 + 15, z=0)

    # CPU lower shelf & CPU tower
    shelf = _mat(
        s3d.box("booth_shelf", 320, 520, 24),
        "walnut",
        color="#3b2416",
        roughness=0.82,
    )
    s3d.at(shelf, x=-380, y=-40, z=120)

    cpu = build_cpu_tower("booth")
    s3d.at(cpu, x=-380, y=-30, z=144)

    # Monitor & Peripherals on tabletop
    crt = build_crt_monitor("booth")
    s3d.at(crt, x=20, y=-130, z=desk_h)

    periph = build_keyboard_mouse("booth")
    s3d.at(periph, x=20, y=160, z=desk_h)

    # Retro gaming headset resting on desk right side
    band = _mat(
        s3d.torus("headset_band", 150, 16),
        "plastic",
        color="#1e2228",
        roughness=0.6,
    )
    s3d.at(band, x=410, y=120, z=desk_h + 12)

    return s3d.assembly("WarnetBooth", top, side_l, side_r, back_p, shelf, cpu, crt, periph, band)


def build_plastic_chair():
    """Classic 2009 Indonesian warnet steel-leg padded chair facing -Y (towards desk)."""
    s3d.empty_scene()
    s3d.units("mm")

    seat_h = 440
    parts = []
    # 4 steel legs
    for sx in (-175, 175):
        for sy in (-165, 165):
            leg = _mat(
                s3d.cylinder(f"leg_{sx}_{sy}", 28, seat_h),
                "steel",
                color="#262930",
                roughness=0.45,
                metallic=0.75,
            )
            s3d.at(leg, x=sx, y=sy, z=0)
            parts.append(leg)

    # Seat cushion
    seat = _mat(
        s3d.extrude("seat", s3d.rect(420, 400, r=42), 55),
        "leather",
        color="#1d222b",
        roughness=0.75,
    )
    s3d.at(seat, z=seat_h)
    parts.append(seat)

    # Backrest uprights
    for sx in (-140, 140):
        post = _mat(
            s3d.box(f"post_{sx}", 24, 24, 420),
            "steel",
            color="#262930",
            roughness=0.45,
            metallic=0.75,
        )
        s3d.at(post, x=sx, y=185, z=seat_h + 20)
        parts.append(post)

    # Curved backrest pad
    back = _mat(
        s3d.extrude("backrest", s3d.rect(390, 48, r=18), 260),
        "leather",
        color="#1d222b",
        roughness=0.75,
    )
    s3d.at(back, y=195, z=seat_h + 180)
    parts.append(back)

    return s3d.assembly("PlasticChair", *parts)


def build_customer_npc():
    """Stylized low-poly horror seated NPC facing -Y (towards CRT monitor)."""
    s3d.empty_scene()
    s3d.units("mm")

    hoodie = "#2d3b4e"
    pants = "#1a1f29"
    skin = "#b89680"
    hair = "#141214"

    # Shoes on floor
    shoe_l = _mat(s3d.box("shoe_l", 95, 220, 65), "rubber", color="#111114", roughness=0.8)
    s3d.at(shoe_l, x=-105, y=-230, z=0)
    shoe_r = _mat(s3d.box("shoe_r", 95, 220, 65), "rubber", color="#111114", roughness=0.8)
    s3d.at(shoe_r, x=105, y=-230, z=0)

    # Lower legs (calves)
    calf_l = _mat(s3d.cylinder("calf_l", 105, 410), "fabric", color=pants, roughness=0.9)
    s3d.at(calf_l, x=-105, y=-190, z=55)
    calf_r = _mat(s3d.cylinder("calf_r", 105, 410), "fabric", color=pants, roughness=0.9)
    s3d.at(calf_r, x=105, y=-190, z=55)

    # Thighs (seated at z=490)
    thigh_l = _mat(s3d.cylinder("thigh_l", 125, 360), "fabric", color=pants, roughness=0.9)
    s3d.at(thigh_l, rx=90, x=-105, y=120, z=510)
    thigh_r = _mat(s3d.cylinder("thigh_r", 125, 360), "fabric", color=pants, roughness=0.9)
    s3d.at(thigh_r, rx=90, x=105, y=120, z=510)

    # Pelvis & Hoodie torso
    pelvis = _mat(s3d.box("pelvis", 300, 220, 120), "fabric", color=pants, roughness=0.9)
    s3d.at(pelvis, y=60, z=480)

    torso = _mat(
        s3d.loft(
            "torso",
            s3d.station(0, 310, 220, n=3),
            s3d.station(460, 390, 240, n=3),
        ),
        "fabric",
        color=hoodie,
        roughness=0.88,
    )
    s3d.at(torso, y=70, z=580)

    # Hood collar around neck
    hood = _mat(s3d.torus("hood", 190, 52), "fabric", color=hoodie, roughness=0.88)
    s3d.at(hood, y=80, z=1040)

    # Neck & Stylized Head
    neck = _mat(s3d.cylinder("neck", 95, 90), "fabric", color=skin, roughness=0.7)
    s3d.at(neck, y=60, z=1020)

    head_p = s3d.superellipse(180, 200, n=2.4)
    head_solid = _mat(s3d.extrude("head", head_p, 210), "fabric", color=skin, roughness=0.7)
    s3d.fillet(head_solid, 40, edges="top bottom")
    s3d.at(head_solid, y=45, z=1090)

    # Hair cap covering top cleanly + subtle stylized horror eyes
    hair_cap = _mat(s3d.dome("hair", 225, 130), "fabric", color=hair, roughness=0.9)
    s3d.at(hair_cap, y=50, z=1205)

    eye_l = _mat(s3d.sphere("eye_l", 26), "glossy_plastic", color="#090a0d", roughness=0.2)
    s3d.at(eye_l, x=-42, y=-54, z=1205)
    eye_r = _mat(s3d.sphere("eye_r", 26), "glossy_plastic", color="#090a0d", roughness=0.2)
    s3d.at(eye_r, x=42, y=-54, z=1205)

    # Shoulders & arms reaching forward towards keyboard (-Y)
    sh_l = _mat(s3d.sphere("sh_l", 110), "fabric", color=hoodie, roughness=0.88)
    s3d.at(sh_l, x=-210, y=68, z=935)
    sh_r = _mat(s3d.sphere("sh_r", 110), "fabric", color=hoodie, roughness=0.88)
    s3d.at(sh_r, x=210, y=68, z=935)

    arm_l = _mat(s3d.cylinder("arm_l", 88, 240), "fabric", color=hoodie, roughness=0.88)
    s3d.at(arm_l, rx=-8, x=-210, y=58, z=710)
    elb_l = _mat(s3d.sphere("elb_l", 92), "fabric", color=hoodie, roughness=0.88)
    s3d.at(elb_l, x=-208, y=55, z=715)
    fore_l = _mat(s3d.cylinder("fore_l", 76, 265), "fabric", color=hoodie, roughness=0.88)
    s3d.at(fore_l, rx=88, x=-205, y=-45, z=725)

    arm_r = _mat(s3d.cylinder("arm_r", 88, 240), "fabric", color=hoodie, roughness=0.88)
    s3d.at(arm_r, rx=-8, x=210, y=58, z=710)
    elb_r = _mat(s3d.sphere("elb_r", 92), "fabric", color=hoodie, roughness=0.88)
    s3d.at(elb_r, x=208, y=55, z=715)
    fore_r = _mat(s3d.cylinder("fore_r", 76, 265), "fabric", color=hoodie, roughness=0.88)
    s3d.at(fore_r, rx=88, x=205, y=-45, z=725)

    return s3d.assembly(
        "CustomerNPC",
        shoe_l, shoe_r, calf_l, calf_r, thigh_l, thigh_r,
        pelvis, torso, hood, neck, head_solid, hair_cap, eye_l, eye_r,
        sh_l, sh_r, arm_l, elb_l, fore_l, arm_r, elb_r, fore_r,
    )


def build_operator_desk():
    """Operator billing counter facing -Y towards the warnet aisle."""
    s3d.empty_scene()
    s3d.units("mm")

    base = _mat(s3d.box("op_base", 2200, 820, 860), "walnut", color="#3a2316", roughness=0.78)
    top = _mat(s3d.extrude("op_top", s3d.rect(2280, 900, r=14), 38), "oak", color="#523320", roughness=0.7)
    s3d.at(top, z=860)

    # Raised customer glass counter front lip
    riser = _mat(s3d.box("op_riser", 2200, 140, 160), "walnut", color="#2d1b10", roughness=0.8)
    s3d.at(riser, y=-340, z=898)

    crt = build_crt_monitor("op", body_color="#b4ac98", screen_color="#124a7a")
    # Screen faces +Y (toward operator behind desk)
    s3d.at(crt, x=-100, y=-110, z=898)

    periph = build_keyboard_mouse("op")
    s3d.at(periph, x=-100, y=160, z=898)

    # Thermal receipt printer + cash drawer
    cash = _mat(s3d.box("cash_box", 420, 400, 110), "painted_metal", color="#20232a", roughness=0.55)
    s3d.at(cash, x=560, y=40, z=898)

    printer = _mat(s3d.box("printer", 150, 200, 130), "plastic", color="#2c3038", roughness=0.65)
    s3d.at(printer, x=560, y=20, z=1008)

    # Warm desk lamp on left
    lamp_base = _mat(s3d.cylinder("lamp_b", 150, 24), "painted_metal", color="#1c2228", roughness=0.5)
    s3d.at(lamp_base, x=-680, y=-60, z=898)
    lamp_arm = _mat(s3d.cylinder("lamp_a", 24, 340), "steel", color="#3a404a", roughness=0.4, metallic=0.8)
    s3d.at(lamp_arm, x=-680, y=-60, z=922)
    lamp_head = _mat(s3d.cone("lamp_h", 170, 110, d2=65), "painted_metal", color="#1c2228", roughness=0.5)
    s3d.at(lamp_head, x=-680, y=-20, z=1210, rx=30)

    return s3d.assembly("OperatorDesk", base, top, riser, crt, periph, cash, printer, lamp_base, lamp_arm, lamp_head)


def build_pc13_unit():
    """Cursed PC 13 workstation in dark weathered metal + crossed hazard strips."""
    s3d.empty_scene()
    s3d.units("mm")

    desk = _mat(s3d.box("pc13_desk", 1100, 680, 740), "painted_metal", color="#1b1e23", roughness=0.75)
    top = _mat(s3d.box("pc13_top", 1140, 720, 30), "walnut", color="#281d18", roughness=0.85)
    s3d.at(top, z=740)

    crt = build_crt_monitor("pc13", body_color="#6e6859", screen_color="#051317")
    s3d.at(crt, x=0, y=-90, z=770)

    cpu = build_cpu_tower("pc13", case_color="#181a1f")
    s3d.at(cpu, x=-390, y=-40, z=770)

    # Coiled dark cable mess on desk
    cable = _mat(
        s3d.wire("pc13_cable", [(-320, 80, 780), (-160, 180, 780), (-60, 100, 780), (40, 210, 780)], 18),
        "rubber",
        color="#111114",
        roughness=0.85,
    )

    return s3d.assembly("PC13Unit", desk, top, crt, cpu, cable)


def build_router_rack():
    """Wall-mounted network router & switch rack with dual antennas and LEDs."""
    s3d.empty_scene()
    s3d.units("mm")

    box_body = _mat(s3d.box("rack_box", 460, 220, 520), "painted_metal", color="#1b2028", roughness=0.5)
    switch = _mat(s3d.box("switch", 380, 180, 75), "painted_metal", color="#2b3340", roughness=0.45)
    s3d.at(switch, y=35, z=300)

    ant_l = _mat(s3d.cylinder("ant_l", 18, 170), "rubber", color="#14161a", roughness=0.8)
    s3d.at(ant_l, x=-130, y=50, z=375)
    ant_r = _mat(s3d.cylinder("ant_r", 18, 170), "rubber", color="#14161a", roughness=0.8)
    s3d.at(ant_r, x=130, y=50, z=375)

    led_ok = _mat(s3d.box("led_ok", 18, 12, 12), "light", color="#22c55e", emission=2.5)
    s3d.at(led_ok, x=-80, y=126, z=335)
    led_warn = _mat(s3d.box("led_warn", 18, 12, 12), "light", color="#f59e0b", emission=2.5)
    s3d.at(led_warn, x=-40, y=126, z=335)

    return s3d.assembly("RouterRack", box_body, switch, ant_l, ant_r, led_ok, led_warn)


def build_breaker_box():
    """Wall-mounted electrical MCB panel with recessed levers."""
    s3d.empty_scene()
    s3d.units("mm")

    casing = _mat(s3d.box("mcb_case", 420, 140, 560), "painted_metal", color="#484e57", roughness=0.55)
    door = _mat(s3d.box("mcb_door", 360, 20, 480), "painted_metal", color="#5a616c", roughness=0.5)
    s3d.at(door, y=72, z=40)

    stripe = _mat(s3d.box("mcb_stripe", 260, 8, 55), "plastic", color="#eab308", roughness=0.6)
    s3d.at(stripe, y=82, z=430)

    handle = _mat(s3d.box("mcb_handle", 26, 30, 95), "plastic", color="#18181b", roughness=0.6)
    s3d.at(handle, x=135, y=88, z=250)

    return s3d.assembly("BreakerBox", casing, door, stripe, handle)


def build_ceiling_lamp():
    """Twin-tube fluorescent ceiling light fixture (kap lampu neon)."""
    s3d.empty_scene()
    s3d.units("mm")

    hood = _mat(s3d.wedge("lamp_hood", 1320, 260, 75, top=160), "painted_metal", color="#b8bec7", roughness=0.55)
    s3d.at(hood, z=55, rx=180)
    tube_a = _mat(s3d.cylinder("tube_a", 34, 1220), "light", color="#d9f2ff", emission=3.0)
    s3d.at(tube_a, ry=90, x=-610, y=-45, z=18)
    tube_b = _mat(s3d.cylinder("tube_b", 34, 1220), "light", color="#d9f2ff", emission=3.0)
    s3d.at(tube_b, ry=90, x=-610, y=45, z=18)

    return s3d.assembly("CeilingLamp", hood, tube_a, tube_b)


def build_cctv_cam():
    """Security camera pointing +Y with wall bracket and red rec LED."""
    s3d.empty_scene()
    s3d.units("mm")

    mount = _mat(s3d.box("mount", 110, 28, 110), "painted_metal", color="#2a2d34", roughness=0.55)
    s3d.at(mount, y=-140, z=40)
    arm = _mat(s3d.cylinder("arm", 32, 160), "steel", color="#3a3f48", roughness=0.45, metallic=0.8)
    s3d.at(arm, rx=90, y=-120, z=95)
    body = _mat(s3d.box("cam_body", 115, 220, 95), "plastic", color="#d2d5dc", roughness=0.55)
    s3d.at(body, y=40, z=30)
    lens = _mat(s3d.cylinder("cam_lens", 64, 45), "glossy_plastic", color="#0c0f14", roughness=0.2)
    s3d.at(lens, rx=-90, y=150, z=76)
    led = _mat(s3d.sphere("rec_led", 18), "light", color="#ef4444", emission=3.0)
    s3d.at(led, x=38, y=155, z=105)

    return s3d.assembly("CCTVCam", mount, arm, body, lens, led)


def main():
    out_dir = "/home/mis-inoac/Projects/warnet-angker-2009/models"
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
    }

    for fname, fn in builders.items():
        asm = fn()
        out_path = os.path.join(out_dir, fname)
        s3d.export(asm, out_path)
        size_kb = os.path.getsize(out_path) / 1024.0
        print(f"EXPORTED {fname}: {size_kb:.1f} KB")


if __name__ == "__main__":
    main()
