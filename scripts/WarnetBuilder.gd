class_name WarnetBuilder
extends Node3D

signal object_interacted(interaction_id: String)

var ceiling_lights: Array[OmniLight3D] = []
var flicker_light: OmniLight3D
var flicker_tube_mats: Array[StandardMaterial3D] = []
var pc13_light: OmniLight3D
var pc13_screen_mat: StandardMaterial3D
var pc13_screen_mesh: MeshInstance3D
var pc13_seal_group: Node3D
var pc_screen_mats: Dictionary = {}
var pc_screen_lights: Dictionary = {}
var customer_nodes: Dictionary = {}
var fan_blades: Node3D
var clock_minute_hand: Node3D
var _mem_roots: Dictionary = {}
var _anim_time: float = 0.0

var _flicker_timer: float = 0.0
var _rng := RandomNumberGenerator.new()

const SCENE_PATHS := {
	"booth": "res://models/warnet_booth.glb",
	"chair": "res://models/plastic_chair.glb",
	"npc": "res://models/customer_npc.glb",
	"operator": "res://models/operator_desk.glb",
	"pc13": "res://models/pc13_unit.glb",
	"router": "res://models/router_rack.glb",
	"breaker": "res://models/breaker_box.glb",
	"lamp": "res://models/ceiling_lamp.glb",
	"cctv": "res://models/cctv_cam.glb",
	"snack": "res://models/snack_rack.glb",
	"dispenser": "res://models/water_dispenser.glb",
	"fan": "res://models/desk_fan.glb",
	"clock": "res://models/wall_clock.glb",
}

var _packed_models: Dictionary = {}

func _ready() -> void:
	_rng.randomize()
	for k in SCENE_PATHS.keys():
		_packed_models[k] = load(SCENE_PATHS[k])

	_build_room_shell()
	_build_posters()
	_build_operator_counter()
	_build_booths()
	_build_pc13()
	_build_utility_props()
	_build_ceiling_and_cctv()
	_build_set_dressing()
	_build_memory_fragments()

func _process(delta: float) -> void:
	_anim_time += delta
	if fan_blades:
		fan_blades.rotate_object_local(Vector3(0, 0, 1), delta * TAU * 2.2)
	if clock_minute_hand:
		clock_minute_hand.rotate_object_local(Vector3(0, 0, 1), -delta * 0.08)
	for pc_num in customer_nodes.keys():
		var npc: Node3D = customer_nodes[pc_num]
		if npc.visible:
			npc.position.y = sin(_anim_time * 1.7 + float(pc_num)) * 0.005
	for fid in _mem_roots.keys():
		var marker: Node3D = _mem_roots[fid]
		if is_instance_valid(marker):
			marker.position.y = marker.get_meta("base_y", marker.position.y) + sin(_anim_time * 2.0) * 0.02

	if flicker_light == null or GameState.power_out:
		return
	_flicker_timer -= delta
	if _flicker_timer <= 0.0:
		var is_dim := _rng.randf() < 0.22
		var target_energy := 0.25 if is_dim else (0.35 if GameState.current_night >= 5 else 1.35)
		flicker_light.light_energy = target_energy
		for m in flicker_tube_mats:
			m.emission_energy_multiplier = 0.4 if is_dim else 2.2
		_flicker_timer = _rng.randf_range(0.06, 0.45 if is_dim else 1.8)

func _spawn_glb(key: String, parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0) -> Node3D:
	var ps: PackedScene = _packed_models.get(key)
	var inst: Node3D = ps.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	parent.add_child(inst)
	return inst

func _make_tile_texture() -> ImageTexture:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 2009
	noise.frequency = 0.06
	for y in range(256):
		for x in range(256):
			var gx := x % 64
			var gy := y % 64
			var is_grout := (gx < 3 or gy < 3)
			var n := noise.get_noise_2d(float(x), float(y)) * 0.04
			var checker := ((x / 64) + (y / 64)) % 2 == 0
			var base := 0.14 if checker else 0.17
			if is_grout:
				img.set_pixel(x, y, Color(0.06, 0.065, 0.075))
			else:
				img.set_pixel(x, y, Color(base + n, base + 0.01 + n, base + 0.02 + n))
	return ImageTexture.create_from_image(img)

func _make_plaster_texture() -> ImageTexture:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 1313
	noise.frequency = 0.045
	for y in range(256):
		for x in range(256):
			var n := noise.get_noise_2d(float(x), float(y)) * 0.055
			var grime := smoothstep(0.0, 0.45, float(y) / 256.0) * 0.05
			var v: float = clampf(0.18 + n - grime, 0.05, 0.35)
			img.set_pixel(x, y, Color(v * 0.92, v * 0.98, v * 1.05))
	return ImageTexture.create_from_image(img)

func _make_mat(col: Color, rough: float = 0.85, tex: Texture2D = null, uv_scale: Vector3 = Vector3(1, 1, 1)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if tex != null:
		m.albedo_texture = tex
		m.uv1_scale = uv_scale
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return m

func _add_wall_box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	add_child(body)

func _add_interact_box(parent: Node3D, pos: Vector3, size: Vector3, interact_id: String, prompt: String) -> Interactable:
	var inter := Interactable.new()
	inter.interaction_id = interact_id
	inter.prompt_text = prompt
	inter.position = pos
	inter.interacted.connect(_on_interacted)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	inter.add_child(cs)
	parent.add_child(inter)
	return inter

func _add_sign_plate(parent: Node3D, pos: Vector3, rot_y_deg: float, size: Vector2, bg_col: Color, txt: String, txt_col: Color, font_px: int = 28) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = rot_y_deg
	parent.add_child(holder)

	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.015)
	plate.mesh = bm
	plate.material_override = _make_mat(bg_col, 0.65)
	holder.add_child(plate)

	var lbl := Label3D.new()
	lbl.text = txt
	lbl.position = Vector3(0, 0, 0.012)
	lbl.modulate = txt_col
	lbl.font_size = font_px
	lbl.pixel_size = 0.0045
	lbl.double_sided = false
	lbl.no_depth_test = false
	holder.add_child(lbl)

func _build_room_shell() -> void:
	var tile_tex := _make_tile_texture()
	var wall_tex := _make_plaster_texture()

	var floor_mat := _make_mat(Color(1, 1, 1), 0.72, tile_tex, Vector3(5, 7, 1))
	var wall_mat := _make_mat(Color(1, 1, 1), 0.92, wall_tex, Vector3(4, 2, 1))
	var ceil_mat := _make_mat(Color(0.11, 0.12, 0.14), 0.95)

	# Room: 10m wide (x: -5..+5), 14.4m long (z: -7.2..+7.2), 3.4m tall
	_add_wall_box(Vector3(0, -0.1, 0), Vector3(10.2, 0.2, 14.6), floor_mat)
	_add_wall_box(Vector3(0, 3.5, 0), Vector3(10.2, 0.2, 14.6), ceil_mat)
	_add_wall_box(Vector3(0, 1.7, -7.3), Vector3(10.4, 3.6, 0.2), wall_mat)  # Back wall
	_add_wall_box(Vector3(0, 1.7, 7.3), Vector3(10.4, 3.6, 0.2), wall_mat)   # Front entrance wall
	_add_wall_box(Vector3(-5.1, 1.7, 0), Vector3(0.2, 3.6, 14.8), wall_mat)  # Left wall
	_add_wall_box(Vector3(5.1, 1.7, 0), Vector3(0.2, 3.6, 14.8), wall_mat)   # Right wall

	# Front glass entrance door
	var frame_mat := _make_mat(Color(0.12, 0.13, 0.15), 0.5)
	var glass_mat := _make_mat(Color(0.14, 0.28, 0.34, 0.55), 0.15)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_wall_box(Vector3(-2.6, 1.2, 7.18), Vector3(1.5, 2.4, 0.06), glass_mat)
	_add_wall_box(Vector3(-3.38, 1.2, 7.18), Vector3(0.08, 2.45, 0.1), frame_mat)
	_add_wall_box(Vector3(-1.82, 1.2, 7.18), Vector3(0.08, 2.45, 0.1), frame_mat)
	_add_sign_plate(self, Vector3(-2.6, 2.65, 7.15), 180.0, Vector2(1.4, 0.36), Color(0.07, 0.12, 0.18), "WARNET JAYA NET\nRp 3.000 / JAM", Color(0.35, 0.92, 0.85), 26)

func _build_posters() -> void:
	_add_sign_plate(self, Vector3(-4.97, 1.85, 4.6), 90.0, Vector2(0.95, 0.65), Color(0.11, 0.19, 0.30), "PAKET MALAM\n22:00 - 06:00\nRp 10.000", Color(0.98, 0.88, 0.35), 24)
	_add_sign_plate(self, Vector3(4.97, 1.85, 3.2), -90.0, Vector2(0.85, 0.55), Color(0.25, 0.08, 0.08), "DILARANG MEROKOK\n& DOWNLOAD BERAT", Color(1.0, 0.82, 0.82), 22)
	_add_sign_plate(self, Vector3(0.8, 1.9, -7.17), 0.0, Vector2(1.2, 0.65), Color(0.16, 0.15, 0.12), "PERINGATAN:\nJANGAN NYALAKAN PC 13\nHUBUNGI OPERATOR", Color(0.96, 0.32, 0.28), 22)

func _build_operator_counter() -> void:
	# Placed at x=2.0, z=4.3 rotated 180° so monitor faces operator at z=5.4 looking toward -Z aisle
	var root := Node3D.new()
	root.position = Vector3(2.0, 0.0, 4.3)
	root.rotation_degrees.y = 180.0
	add_child(root)

	_spawn_glb("operator", root, Vector3.ZERO, 0.0)
	_spawn_glb("chair", root, Vector3(-0.1, 0.0, -0.78), 0.0)

	# Solid counter collider + interactable zone around the CRT
	var col_body := StaticBody3D.new()
	col_body.position = Vector3(0, 0.45, 0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.28, 0.9, 0.88)
	cs.shape = sh
	col_body.add_child(cs)
	root.add_child(col_body)

	_add_interact_box(
		root,
		Vector3(0.1, 1.15, 0.0),
		Vector3(0.9, 0.7, 0.7),
		"operator_pc",
		"[E] Buka PC Operator (Billing / mIRC / CCTV)"
	)

	# Glowing Operator CRT overlay screen (flush inside CRT bezel glass, facing -Z local -> +Z world)
	var op_scr := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.32, 0.24)
	op_scr.mesh = q
	op_scr.position = Vector3(-0.1, 1.178, 0.008)
	op_scr.rotation_degrees.y = 180.0
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.12, 0.52, 0.92)
	smat.emission_enabled = true
	smat.emission = Color(0.15, 0.62, 1.0)
	smat.emission_energy_multiplier = 1.6
	op_scr.material_override = smat
	root.add_child(op_scr)

	# Warm desk lamp point light
	var desk_light := OmniLight3D.new()
	desk_light.position = Vector3(-0.68, 1.25, 0.05)
	desk_light.light_color = Color(1.0, 0.76, 0.45)
	desk_light.light_energy = 1.35
	desk_light.omni_range = 3.8
	root.add_child(desk_light)

	# Clean small front plaque facing aisle (-Z world -> +Z local)
	_add_sign_plate(root, Vector3(0, 0.68, 0.46), 0.0, Vector2(0.75, 0.22), Color(0.08, 0.14, 0.22), "MEJA OPERATOR", Color(0.55, 0.92, 1.0), 26)

func _build_booths() -> void:
	# Left row: PC 1..4 facing aisle (+X)
	var left_z := [2.4, 0.5, -1.4, -3.3]
	for i in range(4):
		_create_booth(i + 1, Vector3(-4.15, 0.0, left_z[i]), -90.0)

	# Right row: PC 5..7 facing aisle (-X)
	var right_z := [1.4, -0.5, -2.4]
	for i in range(3):
		_create_booth(i + 5, Vector3(4.15, 0.0, right_z[i]), 90.0)

func _create_booth(pc_num: int, pos: Vector3, rot_y_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	add_child(root)

	_spawn_glb("booth", root, Vector3.ZERO, 0.0)
	_spawn_glb("chair", root, Vector3(0.0, 0.0, -0.62), 0.0)

	# Desk collision box (non-rendered)
	var desk_col := StaticBody3D.new()
	desk_col.position = Vector3(0, 0.6, 0.0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.22, 1.2, 0.74)
	cs.shape = sh
	desk_col.add_child(cs)
	root.add_child(desk_col)

	# Interactable zone covering monitor & seated NPC
	_add_interact_box(
		root,
		Vector3(0.0, 0.95, -0.25),
		Vector3(0.95, 1.1, 1.0),
		"pc_%d" % pc_num,
		"[E] Periksa PC %02d / Bicara dengan Pelanggan" % pc_num
	)

	# Glowing CRT screen quad flush inside booth monitor bezel
	var scr := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.32, 0.24)
	scr.mesh = q
	scr.position = Vector3(0.02, 1.02, 0.028)
	scr.rotation_degrees.y = 180.0
	var scr_mat := StandardMaterial3D.new()
	scr_mat.albedo_color = Color(0.08, 0.16, 0.22)
	scr_mat.emission_enabled = true
	scr_mat.emission = Color(0.22, 0.62, 0.85)
	scr_mat.emission_energy_multiplier = 0.0
	scr.material_override = scr_mat
	root.add_child(scr)
	pc_screen_mats[pc_num] = scr_mat

	var scr_light := OmniLight3D.new()
	scr_light.position = Vector3(0.02, 1.02, -0.42)
	scr_light.light_color = Color(0.35, 0.75, 1.0)
	scr_light.light_energy = 0.0
	scr_light.omni_range = 2.2
	root.add_child(scr_light)
	pc_screen_lights[pc_num] = scr_light

	# Small crisp booth number sign on the aisle-facing edge of side divider
	_add_sign_plate(root, Vector3(0.60, 1.12, -0.36), 0.0, Vector2(0.24, 0.14), Color(0.08, 0.1, 0.14), "PC %02d" % pc_num, Color(0.96, 0.85, 0.4), 24)

	# Stylized Seated Customer NPC
	var npc := _spawn_glb("npc", root, Vector3(0.0, 0.0, -0.58), 0.0)
	npc.visible = false
	customer_nodes[pc_num] = npc

func _build_pc13() -> void:
	# Back-right corner facing aisle (-X, +Z) -> rot_y = 145°
	var root := Node3D.new()
	root.position = Vector3(3.4, 0.0, -5.6)
	root.rotation_degrees.y = 145.0
	add_child(root)

	_spawn_glb("pc13", root, Vector3.ZERO, 0.0)
	_spawn_glb("chair", root, Vector3(0.0, 0.0, -0.62), 18.0)

	var desk_col := StaticBody3D.new()
	desk_col.position = Vector3(0, 0.5, 0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.16, 1.0, 0.74)
	cs.shape = sh
	desk_col.add_child(cs)
	root.add_child(desk_col)

	_add_interact_box(
		root,
		Vector3(0, 0.95, -0.1),
		Vector3(1.1, 1.1, 0.9),
		"pc_13",
		"[E] Periksa PC 13"
	)

	pc13_screen_mesh = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.32, 0.24)
	pc13_screen_mesh.mesh = q
	pc13_screen_mesh.position = Vector3(0.0, 1.05, -0.012)
	pc13_screen_mesh.rotation_degrees.y = 180.0
	pc13_screen_mat = StandardMaterial3D.new()
	pc13_screen_mat.albedo_color = Color(0.04, 0.05, 0.06)
	pc13_screen_mat.emission_enabled = true
	pc13_screen_mat.emission = Color(0.25, 0.9, 1.0)
	pc13_screen_mat.emission_energy_multiplier = 0.0
	pc13_screen_mesh.material_override = pc13_screen_mat
	root.add_child(pc13_screen_mesh)

	# Crossed yellow hazard tape strips flush over CRT screen
	pc13_seal_group = Node3D.new()
	pc13_seal_group.position = Vector3(0.0, 1.05, -0.022)
	root.add_child(pc13_seal_group)
	var tape_mat := _make_mat(Color(0.95, 0.72, 0.08), 0.5)
	for ang in [-24.0, 24.0]:
		var tape := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.055, 0.01)
		tape.mesh = bm
		tape.rotation_degrees.z = ang
		tape.material_override = tape_mat
		pc13_seal_group.add_child(tape)

	_add_sign_plate(root, Vector3(0, 1.48, -0.12), 180.0, Vector2(0.68, 0.22), Color(0.25, 0.05, 0.05), "PC 13 — RUSAK", Color(1.0, 0.35, 0.35), 24)

	pc13_light = OmniLight3D.new()
	pc13_light.position = Vector3(0, 1.15, -0.65)
	pc13_light.light_color = Color(0.25, 0.9, 1.0)
	pc13_light.light_energy = 0.0
	pc13_light.omni_range = 4.8
	root.add_child(pc13_light)

func _build_utility_props() -> void:
	# Router Rack on left wall near back corner (x=-4.88, z=-5.4), facing +X
	var r_root := Node3D.new()
	r_root.position = Vector3(-4.88, 1.1, -5.4)
	r_root.rotation_degrees.y = -90.0
	add_child(r_root)
	_spawn_glb("router", r_root, Vector3.ZERO, 0.0)
	_add_interact_box(r_root, Vector3(0, 0.26, -0.05), Vector3(0.55, 0.65, 0.45), "router", "[E] Periksa / Restart Router Server")
	_add_sign_plate(r_root, Vector3(0, 0.66, -0.05), 180.0, Vector2(0.55, 0.16), Color(0.06, 0.12, 0.08), "ROUTER SERVER", Color(0.45, 0.95, 0.55), 22)

	# Electrical Breaker Panel on back wall (x=-1.4, z=-7.12), facing +Z
	var b_root := Node3D.new()
	b_root.position = Vector3(-1.4, 1.15, -7.12)
	b_root.rotation_degrees.y = 180.0
	add_child(b_root)
	_spawn_glb("breaker", b_root, Vector3.ZERO, 0.0)
	_add_interact_box(b_root, Vector3(0, 0.28, -0.05), Vector3(0.55, 0.68, 0.35), "breaker", "[E] Panel MCB Listrik")
	_add_sign_plate(b_root, Vector3(0, 0.68, -0.04), 180.0, Vector2(0.56, 0.16), Color(0.18, 0.14, 0.05), "PANEL MCB", Color(1.0, 0.85, 0.3), 22)

func _build_ceiling_and_cctv() -> void:
	var lamp_z := [3.8, 0.0, -3.8]
	for i in range(lamp_z.size()):
		var l_inst := _spawn_glb("lamp", self, Vector3(0.0, 3.32, lamp_z[i]), 90.0)
		var l := OmniLight3D.new()
		l.position = Vector3(0.0, 3.05, lamp_z[i])
		l.light_color = Color(0.74, 0.88, 1.0)
		l.light_energy = 1.35
		l.omni_range = 8.5
		add_child(l)
		ceiling_lights.append(l)
		if i == 2:
			flicker_light = l
			l.shadow_enabled = true
			_collect_emissive_mats(l_inst, flicker_tube_mats)

	# Security cameras in corners
	_spawn_glb("cctv", self, Vector3(-4.65, 2.9, 6.75), -135.0)
	_spawn_glb("cctv", self, Vector3(4.65, 2.9, -6.75), 35.0)

func _build_set_dressing() -> void:
	# 2009 warnet dressing: snack rack and water dispenser near the entrance,
	# a desk fan on the counter and a wall clock frozen at 23:45.
	_spawn_glb("snack", self, Vector3(-4.55, 0.0, 6.2), -90.0)
	_spawn_glb("dispenser", self, Vector3(4.55, 0.0, 6.3), 180.0)
	var fan: Node3D = _spawn_glb("fan", self, Vector3(1.9, 0.9, 3.88), 12.0)
	fan_blades = fan.find_child("FanBlades", true, false) as Node3D
	var clock: Node3D = _spawn_glb("clock", self, Vector3(1.6, 2.6, 7.17), 180.0)
	clock_minute_hand = clock.find_child("ClockMinuteHand", true, false) as Node3D

func _build_memory_fragments() -> void:
	# One optional exploration clue per night, placed where the story hints at it.
	var cfg: Dictionary = NightData.get_night_config(GameState.current_night)
	var frag: Dictionary = cfg.get("memory_fragment", {})
	if frag.is_empty():
		return
	var fid := str(frag.get("id", ""))
	if fid == "" or GameState.has_fragment(fid):
		return

	var root := Node3D.new()
	root.position = frag.get("pos", Vector3.ZERO)
	root.set_meta("base_y", root.position.y)
	add_child(root)
	_mem_roots[fid] = root

	_add_interact_box(root, Vector3.ZERO, Vector3(0.5, 0.5, 0.5), "mem_" + fid,
		str(frag.get("prompt", "[E] Periksa")))

	var accent := Color.from_string(str(frag.get("color", "#22D3EE")), Color("#22D3EE"))
	var card := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.012, 0.22)
	card.mesh = bm
	card.position = Vector3(0, 0.02, 0)
	card.rotation_degrees = Vector3(-16, 24, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(accent, 0.92)
	mat.emission_enabled = true
	mat.emission = accent
	mat.emission_energy_multiplier = 1.6
	card.material_override = mat
	root.add_child(card)

	var glow := OmniLight3D.new()
	glow.light_color = accent
	glow.light_energy = 0.55
	glow.omni_range = 1.4
	root.add_child(glow)

func _collect_emissive_mats(node: Node, out: Array[StandardMaterial3D]) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D and (mat as StandardMaterial3D).emission_enabled:
					var dup := mat.duplicate() as StandardMaterial3D
					mi.set_surface_override_material(s, dup)
					out.append(dup)
	for ch in node.get_children():
		_collect_emissive_mats(ch, out)

func _on_interacted(interaction_id: String) -> void:
	emit_signal("object_interacted", interaction_id)

func refresh_visuals() -> void:
	for i in range(ceiling_lights.size()):
		var l := ceiling_lights[i]
		if GameState.power_out:
			l.light_energy = 0.04
		elif GameState.current_night >= 5:
			l.light_energy = 0.22
		else:
			l.light_energy = 1.35

	for pc_num in customer_nodes.keys():
		var cust_node: Node3D = customer_nodes[pc_num]
		var scr_mat: StandardMaterial3D = pc_screen_mats[pc_num]
		var scr_light: OmniLight3D = pc_screen_lights[pc_num]
		var c: Dictionary = GameState.get_customer_by_pc(pc_num)
		if c.is_empty() or GameState.power_out:
			cust_node.visible = false
			scr_mat.emission_energy_multiplier = 0.0
			scr_light.light_energy = 0.0
		else:
			var prog: Dictionary = GameState.customer_progress.get(c["id"], {})
			var is_done: bool = prog.get("billed", false)
			cust_node.visible = not is_done
			scr_mat.emission_energy_multiplier = 0.0 if is_done else 1.5
			scr_light.light_energy = 0.0 if is_done else 0.75

	if GameState.current_night >= 5:
		pc13_seal_group.visible = false
		pc13_screen_mat.emission_energy_multiplier = 2.6
		pc13_light.light_energy = 2.4
	else:
		pc13_seal_group.visible = true
		pc13_screen_mat.emission_energy_multiplier = 0.0
		pc13_light.light_energy = 0.0

	# Memory markers disappear once collected.
	for fid in _mem_roots.keys():
		if GameState.has_fragment(fid):
			var marker: Node3D = _mem_roots[fid]
			if is_instance_valid(marker):
				marker.queue_free()
			_mem_roots.erase(fid)
