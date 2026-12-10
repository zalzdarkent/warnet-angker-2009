class_name WarnetBuilder
extends Node3D

signal object_interacted(interaction_id: String)

var ceiling_lights: Array[OmniLight3D] = []
var flicker_light: OmniLight3D
var flicker_tube_mats: Array[StandardMaterial3D] = []
var backroom_light: OmniLight3D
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
var _blackout: float = 0.0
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
	"ac": "res://models/ac_unit.glb",
	"ghost": "res://models/ghost_entity.glb",
	"clock": "res://models/wall_clock.glb",
	"bin": "res://models/trash_bin.glb",
	"pipe": "res://models/wall_pipe.glb",
}

var _packed_models: Dictionary = {}

func _ready() -> void:
	_rng.randomize()
	for k in SCENE_PATHS.keys():
		_packed_models[k] = load(SCENE_PATHS[k])

	_build_room_shell()
	_build_back_room()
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

	if _blackout > 0.0:
		_blackout -= delta
		for l in ceiling_lights:
			l.light_energy = 0.02
		if pc13_light:
			pc13_light.light_energy = 0.0
		if backroom_light:
			backroom_light.light_energy = 0.02
		if _blackout <= 0.0:
			refresh_visuals()
		return
	for fid in _mem_roots.keys():
		var marker: Node3D = _mem_roots[fid]
		if is_instance_valid(marker):
			marker.position.y = marker.get_meta("base_y", marker.position.y) + sin(_anim_time * 2.0) * 0.02

	if flicker_light == null or GameState.power_out:
		return
	_flicker_timer -= delta
	if _flicker_timer <= 0.0:
		var is_dim := _rng.randf() < 0.22
		var target_energy := 0.25 if is_dim else (0.35 if GameState.current_night >= 5 else 1.7)
		flicker_light.light_energy = target_energy
		for m in flicker_tube_mats:
			m.emission_energy_multiplier = 0.4 if is_dim else 2.2
		_flicker_timer = _rng.randf_range(0.06, 0.45 if is_dim else 1.8)

func _spawn_glb(key: String, parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0) -> Node3D:
	var ps: PackedScene = _packed_models.get(key)
	var inst: Node3D = ps.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	_apply_detail(inst, key)
	parent.add_child(inst)
	return inst

# ---------------------------------------------------------------------------
# Procedural PBR materials (cached for the session)
# ---------------------------------------------------------------------------

static var _mat_cache: Dictionary = {}

func _noise(seed_val: int, freq: float, octaves: int = 3) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.frequency = freq
	n.fractal_octaves = octaves
	return n

func _tex(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)

func _normal_from_height(heights: PackedFloat32Array, size: int, strength: float) -> ImageTexture:
	var ns := maxi(32, size / 2)
	var out := Image.create(ns, ns, false, Image.FORMAT_RGBA8)
	var step := float(size) / float(ns)
	for y in range(ns):
		for x in range(ns):
			var sx := mini(size - 1, int(x * step))
			var sy := mini(size - 1, int(y * step))
			var l := heights[sy * size + maxi(0, sx - 1)]
			var r := heights[sy * size + mini(size - 1, sx + 1)]
			var u := heights[maxi(0, sy - 1) * size + sx]
			var d := heights[mini(size - 1, sy + 1) * size + sx]
			var v := Vector3((l - r) * strength, (u - d) * strength, 1.0).normalized()
			out.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	return _tex(out)

func _pbr(albedo: ImageTexture, normal: ImageTexture, rough: float, metallic: float = 0.0, uv_scale: Vector3 = Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = albedo
	m.albedo_color = Color.WHITE
	m.roughness = rough
	m.metallic = metallic
	m.uv1_scale = uv_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if normal:
		m.normal_enabled = true
		m.normal_texture = normal
		m.normal_scale = 0.9
	return m

func _make_floor_material() -> StandardMaterial3D:
	if _mat_cache.has("floor"):
		return _mat_cache["floor"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var h := PackedFloat32Array()
	h.resize(size * size)
	var noise := _noise(2009, 0.11, 4)
	var stain := _noise(97, 0.015, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var tile := 32
	for y in range(size):
		for x in range(size):
			var gx := x % tile
			var gy := y % tile
			var is_grout := gx < 3 or gy < 3
			var tid := (x / tile) * 31 + (y / tile) * 17
			var tint := 0.30 + float(tid % 7) * 0.012
			var n := noise.get_noise_2d(float(x), float(y)) * 0.035
			var dirt := maxf(0.0, stain.get_noise_2d(float(x), float(y)) - 0.18) * 0.32
			var c := Color(tint + n - dirt, tint + 0.012 + n - dirt, tint + 0.02 + n - dirt)
			var hh := 0.75
			if is_grout:
				c = Color(0.085, 0.095, 0.105)
				hh = 0.0
			elif rng.randf() < 0.014:
				c = c.darkened(0.35)
			img.set_pixel(x, y, c)
			h[y * size + x] = hh
	var mat := _pbr(_tex(img), _normal_from_height(h, size, 2.6), 0.58, 0.0, Vector3(5, 7, 1))
	_mat_cache["floor"] = mat
	return mat

func _make_wall_material() -> StandardMaterial3D:
	if _mat_cache.has("wall"):
		return _mat_cache["wall"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var h := PackedFloat32Array()
	h.resize(size * size)
	var noise := _noise(1313, 0.05, 4)
	var streak := _noise(55, 0.02, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for y in range(size):
		for x in range(size):
			var n := noise.get_noise_2d(float(x), float(y)) * 0.045
			var st := streak.get_noise_2d(float(x) * 0.6, float(y) * 0.03) * 0.03
			var low := smoothstep(0.55, 1.0, float(y) / float(size)) * 0.09
			var v := clampf(0.33 + n + st - low, 0.12, 0.5)
			img.set_pixel(x, y, Color(v * 1.02, v, v * 0.94))
			h[y * size + x] = 0.5 + n * 2.0
	for i in range(7):
		var cx := rng.randi_range(12, size - 12)
		var cy := rng.randi_range(12, size - 12)
		var steps := rng.randi_range(14, 46)
		for s in range(steps):
			cx = clampi(cx + rng.randi_range(-2, 2), 0, size - 1)
			cy = clampi(cy + rng.randi_range(-1, 2), 0, size - 1)
			img.set_pixel(cx, cy, Color(0.14, 0.135, 0.13))
			h[cy * size + cx] = 0.1
	var mat := _pbr(_tex(img), _normal_from_height(h, size, 1.2), 0.86, 0.0, Vector3(4, 2, 1))
	_mat_cache["wall"] = mat
	return mat

func _make_ceiling_material() -> StandardMaterial3D:
	if _mat_cache.has("ceiling"):
		return _mat_cache["ceiling"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var h := PackedFloat32Array()
	h.resize(size * size)
	var noise := _noise(808, 0.08, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var panel := 64
	for y in range(size):
		for x in range(size):
			var px := x % panel
			var py := y % panel
			var border := px < 2 or py < 2
			var n := noise.get_noise_2d(float(x), float(y)) * 0.02
			var c := Color(0.33 + n, 0.32 + n, 0.30 + n)
			var hh := 0.6
			if border:
				c = Color(0.24, 0.235, 0.225)
				hh = 0.2
			elif rng.randf() < 0.06:
				c = c.darkened(0.18)
			img.set_pixel(x, y, c)
			h[y * size + x] = hh
	# water stain in one corner
	for y in range(size):
		for x in range(size):
			var dx := (float(x) - size * 0.85) / size
			var dy := (float(y) - size * 0.15) / size
			var d := sqrt(dx * dx + dy * dy)
			if d < 0.28:
				var c := img.get_pixel(x, y)
				var f := (1.0 - d / 0.28) * 0.22
				img.set_pixel(x, y, c.lerp(Color(0.30, 0.24, 0.16), f))
	var mat := _pbr(_tex(img), _normal_from_height(h, size, 1.0), 0.92, 0.0, Vector3(8, 8, 1))
	_mat_cache["ceiling"] = mat
	return mat

func _make_wood_material() -> StandardMaterial3D:
	if _mat_cache.has("wood"):
		return _mat_cache["wood"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var h := PackedFloat32Array()
	h.resize(size * size)
	var noise := _noise(2009, 0.06, 4)
	var warp := _noise(31, 0.012, 3)
	for y in range(size):
		for x in range(size):
			var w := warp.get_noise_2d(float(x), float(y)) * 26.0
			var ring := sin((float(y) + w) * 0.20)
			var n := noise.get_noise_2d(float(x) * 0.4, float(y) * 0.12)
			var v := 0.28 + ring * 0.045 + n * 0.035
			var c := Color(clampf(v * 1.55, 0.0, 1.0), clampf(v * 1.02, 0.0, 1.0), clampf(v * 0.66, 0.0, 1.0))
			img.set_pixel(x, y, c)
			h[y * size + x] = 0.5 + ring * 0.25
	var mat := _pbr(_tex(img), _normal_from_height(h, size, 0.7), 0.62, 0.0, Vector3(2, 2, 1))
	_mat_cache["wood"] = mat
	return mat

func _make_metal_material() -> StandardMaterial3D:
	if _mat_cache.has("metal"):
		return _mat_cache["metal"]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var h := PackedFloat32Array()
	h.resize(size * size)
	var brush := _noise(77, 0.02, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in range(size):
		for x in range(size):
			var n := brush.get_noise_2d(float(x) * 0.2, float(y) * 3.5) * 0.05
			var v := clampf(0.21 + n, 0.1, 0.4)
			img.set_pixel(x, y, Color(v * 0.92, v * 0.97, v * 1.06))
			h[y * size + x] = 0.5 + n
	for i in range(24):
		var sy := rng.randi_range(0, size - 1)
		var sx := rng.randi_range(0, size - 20)
		var ln := mini(rng.randi_range(8, 40), size - 1 - sx)
		for k in range(ln):
			var c := img.get_pixel(sx + k, sy)
			img.set_pixel(sx + k, sy, c.lightened(0.12))
	var mat := _pbr(_tex(img), _normal_from_height(h, size, 0.5), 0.42, 0.55, Vector3(1.6, 1.6, 1))
	_mat_cache["metal"] = mat
	return mat

func _detail_material(kind: String) -> StandardMaterial3D:
	var key := "detail_" + kind
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat: StandardMaterial3D = null
	if kind == "wood":
		mat = _make_wood_material()
	elif kind == "metal":
		mat = _make_metal_material()
	_mat_cache[key] = mat
	return mat

func _part_kind(n: String) -> String:
	var s := n.to_lower()
	if s.contains("screen") or s.contains("tube") or s.contains("led") or s.contains("bulb") or s.contains("glass") 			or s.contains("label") or s.contains("sign") or s.contains("badge") or s.contains("photo") 			or s.contains("receipt") or s.contains("disp") or s.contains("sticker") or s.contains("light"):
		return ""
	if s.contains("case") or s.contains("front") or s.contains("odd") or s.contains("rack") or s.contains("switch") 			or s.contains("tray") or s.contains("panel") or s.contains("mcb") or s.contains("hinge") 			or s.contains("drawer") or s.contains("cash_box") or s.contains("bin_") or s.contains("pipe_") 			or s.contains("mount") or s.contains("lens_ring") or s.contains("spoke") or s.contains("cage"):
		return "metal"
	if s.ends_with("_top") or s.contains("desk") or s.contains("shelf") or s.contains("riser") 			or s.contains("trim") or s.contains("side_l") or s.contains("side_r") or s.contains("_back") 			or s.contains("frame"):
		return "wood"
	return ""

func _apply_detail(root: Node, key: String) -> void:
	# Materials/textures now ship inside the glTF (models_src/horror_polish.py);
	# no runtime override needed any more.
	return
	if key == "npc":
		return
	for child in root.get_children():
		if child is MeshInstance3D:
			var kind := _part_kind(child.name)
			if kind != "":
				var mat := _detail_material(kind)
				if mat:
					(child as MeshInstance3D).material_override = mat
		_apply_detail(child, key)

func _make_mat(col: Color, rough: float = 0.85, tex: Texture2D = null, uv_scale: Vector3 = Vector3(1, 1, 1)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if tex != null:
		m.albedo_texture = tex
		m.uv1_scale = uv_scale
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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

func _add_sign_plate(parent: Node3D, pos: Vector3, rot_y_deg: float, _size: Vector2, _bg_col: Color, txt: String, txt_col: Color, font_px: int = 28) -> void:
	# Painted lettering: no backing plate, shaded so it reads as part of the surface.
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = rot_y_deg
	parent.add_child(holder)

	var lbl := Label3D.new()
	lbl.text = txt
	lbl.position = Vector3(0, 0, -0.008)
	lbl.modulate = txt_col
	lbl.font_size = font_px
	lbl.pixel_size = 0.0038
	lbl.shaded = true
	lbl.double_sided = false
	lbl.no_depth_test = false
	lbl.outline_size = 0
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	holder.add_child(lbl)

func _build_room_shell() -> void:
	var floor_mat := _make_floor_material()
	var wall_mat := _make_wall_material()
	var ceil_mat := _make_ceiling_material()

	# Room: 10m wide (x: -5..+5), 14.4m long (z: -7.2..+7.2), 3.4m tall
	_add_wall_box(Vector3(0, -0.1, 0), Vector3(10.2, 0.2, 14.6), floor_mat)
	_add_wall_box(Vector3(0, 3.5, 0), Vector3(10.2, 0.2, 14.6), ceil_mat)
	# Back wall with a doorway into the storage room
	_add_wall_box(Vector3(-3.0, 1.7, -7.3), Vector3(4.4, 3.6, 0.2), wall_mat)
	_add_wall_box(Vector3(3.0, 1.7, -7.3), Vector3(4.4, 3.6, 0.2), wall_mat)
	_add_wall_box(Vector3(0, 3.15, -7.3), Vector3(1.6, 0.7, 0.2), wall_mat)
	_add_wall_box(Vector3(0, 1.7, 7.3), Vector3(10.4, 3.6, 0.2), wall_mat)   # Front entrance wall
	_add_wall_box(Vector3(-5.1, 1.7, 0), Vector3(0.2, 3.6, 14.8), wall_mat)  # Left wall
	_add_wall_box(Vector3(5.1, 1.7, 0), Vector3(0.2, 3.6, 14.8), wall_mat)   # Right wall

	# Baseboards (listplank) along the walls
	var base_mat := _make_mat(Color(0.16, 0.15, 0.14), 0.6)
	_add_wall_box(Vector3(-3.0, 0.08, -7.16), Vector3(4.2, 0.16, 0.08), base_mat)
	_add_wall_box(Vector3(3.0, 0.08, -7.16), Vector3(4.2, 0.16, 0.08), base_mat)
	_add_wall_box(Vector3(-4.98, 0.08, 0), Vector3(0.08, 0.16, 14.6), base_mat)
	_add_wall_box(Vector3(4.98, 0.08, 0), Vector3(0.08, 0.16, 14.6), base_mat)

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
	_add_sign_plate(self, Vector3(4.97, 1.85, 3.2), -90.0, Vector2(0.85, 0.55), Color(0.25, 0.08, 0.08), "DILARANG MEROKOK\n& DOWNLOAD BERAT", Color(0.55, 0.10, 0.10), 22)
	_add_sign_plate(self, Vector3(2.7, 1.9, -7.17), 0.0, Vector2(1.2, 0.65), Color(0.16, 0.15, 0.12), "PERINGATAN:\nJANGAN NYALAKAN PC 13\nHUBUNGI OPERATOR", Color(0.96, 0.32, 0.28), 22)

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
	var op_tex := _make_crt_screen_texture(0)
	smat.albedo_color = Color(0.45, 0.48, 0.52)
	smat.albedo_texture = op_tex
	smat.roughness = 0.22
	smat.emission_enabled = true
	smat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	smat.emission = Color(0.92, 0.97, 1.0)
	smat.emission_texture = op_tex
	smat.emission_energy_multiplier = 0.85
	op_scr.material_override = smat
	root.add_child(op_scr)

	# Warm desk lamp point light
	var desk_light := OmniLight3D.new()
	desk_light.position = Vector3(-0.68, 1.25, 0.05)
	desk_light.light_color = Color(1.0, 0.76, 0.45)
	desk_light.light_energy = 0.7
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

	# Glowing CRT screen quad flush in front of booth monitor glass (facing -Z toward seated customer)
	var scr := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.328, 0.246)
	scr.mesh = q
	scr.position = Vector3(0.02, 1.015, -0.032)
	scr.rotation_degrees.y = 180.0
	var scr_mat := StandardMaterial3D.new()
	scr_mat.albedo_color = Color(0.025, 0.032, 0.035)
	scr_mat.roughness = 0.14
	scr_mat.emission_enabled = true
	scr_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	scr_mat.emission = Color(0.92, 0.97, 1.0)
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

func _build_back_room() -> void:
	var wall_mat := _make_wall_material()
	var floor_mat := _make_floor_material()
	var ceil_mat := _make_ceiling_material()
	var wood := _make_wood_material()
	var frame_mat := _make_mat(Color(0.12, 0.11, 0.10), 0.7)

	# Floor, ceiling and walls of the 6 x 4.7 m storage room
	_add_wall_box(Vector3(0, -0.1, -9.65), Vector3(6.4, 0.2, 4.9), floor_mat)
	_add_wall_box(Vector3(0, 3.5, -9.65), Vector3(6.4, 0.2, 4.9), ceil_mat)
	_add_wall_box(Vector3(-3.1, 1.7, -9.65), Vector3(0.2, 3.6, 4.9), wall_mat)
	_add_wall_box(Vector3(3.1, 1.7, -9.65), Vector3(0.2, 3.6, 4.9), wall_mat)
	_add_wall_box(Vector3(0, 1.7, -12.05), Vector3(6.4, 3.6, 0.2), wall_mat)

	# Door frame
	_add_wall_box(Vector3(-0.82, 1.4, -7.3), Vector3(0.12, 2.8, 0.26), frame_mat)
	_add_wall_box(Vector3(0.82, 1.4, -7.3), Vector3(0.12, 2.8, 0.26), frame_mat)
	_add_wall_box(Vector3(0, 2.86, -7.3), Vector3(1.76, 0.12, 0.26), frame_mat)

	# Crates and shelves
	_add_wall_box(Vector3(-2.2, 0.36, -10.7), Vector3(0.72, 0.72, 0.72), wood)
	_add_wall_box(Vector3(-2.15, 0.55, -9.9), Vector3(0.6, 0.5, 0.6), wood)
	_add_wall_box(Vector3(-2.2, 1.0, -10.72), Vector3(0.56, 0.56, 0.56), wood)
	_add_wall_box(Vector3(2.3, 0.5, -11.2), Vector3(0.9, 1.0, 0.8), wood)
	# Shelving unit: two uprights and three boards
	for sx in [-2.98, -2.72]:
		_add_wall_box(Vector3(sx, 1.2, -8.6), Vector3(0.08, 2.4, 1.6), wood)
	for sz in [-9.35, -8.6, -7.85]:
		_add_wall_box(Vector3(-2.85, 0.35, sz), Vector3(0.5, 0.06, 1.5), wood)
	_add_wall_box(Vector3(-2.85, 1.1, -9.3), Vector3(0.4, 0.34, 0.5), wood)

	# Hanging bulb
	var cable := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.01
	cyl.bottom_radius = 0.01
	cyl.height = 0.9
	cable.mesh = cyl
	cable.position = Vector3(0, 2.95, -9.3)
	var wire_mat := _make_mat(Color(0.08, 0.08, 0.08), 0.9)
	cable.material_override = wire_mat
	add_child(cable)
	var bulb := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.055
	sph.height = 0.11
	bulb.mesh = sph
	bulb.position = Vector3(0, 2.48, -9.3)
	var bulb_mat := _make_mat(Color(1.0, 0.85, 0.6), 0.4)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.78, 0.45)
	bulb_mat.emission_energy_multiplier = 2.2
	bulb.material_override = bulb_mat
	add_child(bulb)
	backroom_light = OmniLight3D.new()
	backroom_light.position = Vector3(0, 2.42, -9.3)
	backroom_light.light_color = Color(1.0, 0.82, 0.55)
	backroom_light.light_energy = 0.85
	backroom_light.omni_range = 5.4
	add_child(backroom_light)

	_add_sign_plate(self, Vector3(0, 3.08, -7.19), 0.0, Vector2(0.8, 0.22), Color(0.08, 0.1, 0.12), "GUDANG / SERVER", Color(0.75, 0.85, 0.95), 20)
	_spawn_glb("ac", self, Vector3(-0.9, 2.75, -11.94), 0.0)
	_spawn_glb("bin", self, Vector3(2.45, 0.0, -7.85), 0.0)
	_spawn_glb("pipe", self, Vector3(2.99, -3.4, 0.0), 180.0)

func flicker(duration: float = 0.5) -> void:
	_blackout = maxf(_blackout, duration)

func spawn_scare_figure(pos: Vector3, look_pos: Vector3) -> Node3D:
	var ps: PackedScene = _packed_models.get("ghost", _packed_models.get("npc"))
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	inst.scale = Vector3(1.06, 1.08, 1.06)
	add_child(inst)
	# Align ghost eye height (1.65m * 1.08 ~= 1.78m) dead-level with camera eye level
	inst.global_position = Vector3(pos.x, look_pos.y - 1.76, pos.z)
	var look := Vector3(look_pos.x, inst.global_position.y, look_pos.z)
	if look.distance_to(inst.global_position) > 0.05:
		inst.look_at(look, Vector3.UP)

	# Dramatic under-lit horror light so hollow eyes & screaming teeth pop without blowing out
	var face_light := OmniLight3D.new()
	face_light.position = Vector3(0.0, 1.44, -0.58)
	face_light.light_color = Color(0.85, 0.92, 0.88)
	face_light.light_energy = 0.65
	face_light.omni_range = 2.6
	inst.add_child(face_light)
	return inst

func _blacken(node: Node, mat: Material) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_override = mat
		_blacken(child, mat)

func _build_utility_props() -> void:
	# Router rack in the storage room, right wall facing -X
	var r_root := Node3D.new()
	r_root.position = Vector3(2.86, 1.1, -8.4)
	r_root.rotation_degrees.y = -90.0
	add_child(r_root)
	_spawn_glb("router", r_root, Vector3.ZERO, 0.0)
	_add_interact_box(r_root, Vector3(0, 0.26, -0.05), Vector3(0.55, 0.65, 0.45), "router", "[E] Restart Router Server (ruang belakang)")
	_add_sign_plate(r_root, Vector3(0, 0.66, -0.05), 180.0, Vector2(0.55, 0.16), Color(0.06, 0.12, 0.08), "ROUTER SERVER", Color(0.45, 0.95, 0.55), 22)

	# Breaker panel on the storage back wall, facing +Z
	var b_root := Node3D.new()
	b_root.position = Vector3(0.9, 1.15, -11.92)
	b_root.rotation_degrees.y = 180.0
	add_child(b_root)
	_spawn_glb("breaker", b_root, Vector3.ZERO, 0.0)
	_add_interact_box(b_root, Vector3(0, 0.28, -0.05), Vector3(0.55, 0.68, 0.35), "breaker", "[E] Panel MCB (ruang belakang)")
	_add_sign_plate(b_root, Vector3(0, 0.68, -0.04), 180.0, Vector2(0.56, 0.16), Color(0.18, 0.14, 0.05), "PANEL MCB", Color(1.0, 0.85, 0.3), 22)

func _build_ceiling_and_cctv() -> void:
	var lamp_z := [3.8, 0.0, -3.8]
	for i in range(lamp_z.size()):
		var l_inst := _spawn_glb("lamp", self, Vector3(0.0, 3.32, lamp_z[i]), 90.0)
		var l := OmniLight3D.new()
		l.position = Vector3(0.0, 3.05, lamp_z[i])
		l.light_color = Color(0.74, 0.95, 0.8)
		l.light_energy = 1.7
		l.omni_range = 8.5
		add_child(l)
		ceiling_lights.append(l)
		if i == 2:
			flicker_light = l
			l.shadow_enabled = true
			_collect_emissive_mats(l_inst, flicker_tube_mats)

	# Security cameras: spawn all 3 physical CCTVs matching OperatorOS.CCTV_CAMS and orient each lens to its exact look target
	var mount_mat := _make_mat(Color(0.14, 0.15, 0.17), 0.55)
	for i in range(OperatorOS.CCTV_CAMS.size()):
		var cam_cfg: Dictionary = OperatorOS.CCTV_CAMS[i]
		var cam_pos: Vector3 = cam_cfg["pos"]
		var cam_look: Vector3 = cam_cfg["look"]
		var cctv_node := _spawn_glb("cctv", self, cam_pos, 0.0)
		if cctv_node:
			cctv_node.look_at(cam_look, Vector3.UP, true)
		if i == 2:
			# Ceiling drop-mount pole for CAM 03 (above aisle near PC 13)
			var pole_h := maxf(0.05, 3.4 - cam_pos.y)
			_add_wall_box(Vector3(cam_pos.x, cam_pos.y + pole_h * 0.5, cam_pos.z), Vector3(0.05, pole_h, 0.05), mount_mat)

func _build_set_dressing() -> void:
	# 2009 warnet dressing: snack rack, water dispenser, wall clock frozen at 23:45,
	# and 4 wall-mounted split AC units along the left and right walls.
	_spawn_glb("snack", self, Vector3(-4.55, 0.0, 6.2), -90.0)
	_spawn_glb("dispenser", self, Vector3(4.55, 0.0, 6.3), 180.0)
	# 4 wall-mounted AC units in the main warnet hall (2 left wall, 2 right wall)
	_spawn_glb("ac", self, Vector3(-4.99, 2.75, 2.1), 90.0)
	_spawn_glb("ac", self, Vector3(-4.99, 2.75, -2.5), 90.0)
	_spawn_glb("ac", self, Vector3(4.99, 2.75, 1.4), -90.0)
	_spawn_glb("ac", self, Vector3(4.99, 2.75, -2.6), -90.0)
	var clock: Node3D = _spawn_glb("clock", self, Vector3(1.6, 2.58, 7.11), 180.0)
	clock_minute_hand = clock.find_child("ClockMinuteHand", true, false) as Node3D
	_build_operator_photo_frame()
	_spawn_glb("bin", self, Vector3(4.35, 0.0, 5.15), 0.0)
	_spawn_glb("pipe", self, Vector3(-4.96, -2.6, 0.0), 0.0)

func _build_operator_photo_frame() -> void:
	# Framed vintage operator photo on the wall directly behind the operator desk (z=7.20)
	var frame_root := Node3D.new()
	frame_root.position = Vector3(2.15, 1.72, 7.17)
	frame_root.rotation_degrees.y = 180.0
	add_child(frame_root)

	var wood_mat := _make_mat(Color(0.18, 0.11, 0.07), 0.65)
	var matte_mat := _make_mat(Color(0.76, 0.72, 0.63), 0.85)

	# Outer wooden frame (4 bars) + backing
	var fw := 0.56
	var fh := 0.68
	var bar := 0.045
	_add_frame_box(frame_root, Vector3(0, 0, -0.01), Vector3(fw, fh, 0.02), wood_mat)
	_add_frame_box(frame_root, Vector3(0, fh * 0.5 - bar * 0.5, 0.015), Vector3(fw, bar, 0.03), wood_mat)
	_add_frame_box(frame_root, Vector3(0, -fh * 0.5 + bar * 0.5, 0.015), Vector3(fw, bar, 0.03), wood_mat)
	_add_frame_box(frame_root, Vector3(-fw * 0.5 + bar * 0.5, 0, 0.015), Vector3(bar, fh, 0.03), wood_mat)
	_add_frame_box(frame_root, Vector3(fw * 0.5 - bar * 0.5, 0, 0.015), Vector3(bar, fh, 0.03), wood_mat)

	# Cream passe-partout matte
	var matte_mesh := QuadMesh.new()
	matte_mesh.size = Vector2(fw - bar * 2.0, fh - bar * 2.0)
	var matte_inst := MeshInstance3D.new()
	matte_inst.mesh = matte_mesh
	matte_inst.position = Vector3(0, 0, 0.005)
	matte_inst.material_override = matte_mat
	frame_root.add_child(matte_inst)

	# Procedural vintage sepia portrait photo
	var pw := 96
	var ph := 120
	var img := Image.create(pw, ph, false, Image.FORMAT_RGBA8)
	for y in range(ph):
		for x in range(pw):
			var nx := (float(x) / float(pw)) - 0.5
			var ny := (float(y) / float(ph)) - 0.5
			var vig := clampf(1.0 - (nx * nx + ny * ny) * 1.9, 0.18, 1.0)
			var grain := randf_range(-0.04, 0.04)
			# Sepia wall & dark suit silhouette
			var r := 0.42 * vig + grain
			var g := 0.34 * vig + grain * 0.8
			var b := 0.24 * vig + grain * 0.6
			# Head & shoulders silhouette
			var head_d := Vector2((nx - 0.0) * 1.15, (ny + 0.12) * 0.95).length()
			var body_d := Vector2(nx * 0.72, (ny - 0.32) * 0.55).length()
			if head_d < 0.14:
				r *= 0.48
				g *= 0.44
				b *= 0.40
			elif body_d < 0.24 and ny > 0.02:
				r *= 0.25
				g *= 0.23
				b *= 0.22
			img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	var photo_mat := StandardMaterial3D.new()
	photo_mat.albedo_texture = tex
	photo_mat.roughness = 0.28

	var photo_mesh := QuadMesh.new()
	photo_mesh.size = Vector2(0.38, 0.48)
	var photo_inst := MeshInstance3D.new()
	photo_inst.mesh = photo_mesh
	photo_inst.position = Vector3(0, 0.02, 0.01)
	photo_inst.material_override = photo_mat
	frame_root.add_child(photo_inst)

func _add_frame_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)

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

func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	for y in range(maxi(0, y0), mini(ih, y0 + h)):
		for x in range(maxi(0, x0), mini(iw, x0 + w)):
			img.set_pixel(x, y, col)

func _make_crt_screen_texture(style: int) -> ImageTexture:
	var key := "crt_screen_%d" % style
	if _mat_cache.has(key):
		return _mat_cache[key]
	var w := 192
	var h := 144
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var kind := style % 5
	if kind == 0:
		# Classic 2009 Windows XP + mIRC / Billing window
		_fill_rect(img, 0, 0, w, h, Color("#1b4c7a"))
		_fill_rect(img, 0, h - 14, w, 14, Color("#1c58b8"))
		_fill_rect(img, 0, h - 14, 34, 14, Color("#3a8f34"))
		_fill_rect(img, 14, 10, w - 28, h - 32, Color("#d4d0c8"))
		_fill_rect(img, 14, 10, w - 28, 12, Color("#0a246a"))
		_fill_rect(img, 18, 25, w - 70, h - 52, Color("#ffffff"))
		_fill_rect(img, w - 48, 25, 30, h - 52, Color("#f2f2f2"))
		for row in range(9):
			var lw := 52 + ((row * 37) % 58)
			var lc := Color("#1a2b4c") if row % 3 != 0 else Color("#8f1d1d")
			_fill_rect(img, 22, 30 + row * 8, lw, 3, lc)
	elif kind == 1:
		# 2009 Warnet FPS Game (Point Blank / CS 1.6 vibe)
		_fill_rect(img, 0, 0, w, 62, Color("#2a3538"))
		_fill_rect(img, 0, 62, w, h - 62, Color("#3b352c"))
		# Warehouse crate & corridor silhouette
		_fill_rect(img, 24, 34, 48, 56, Color("#564632"))
		_fill_rect(img, 124, 42, 42, 48, Color("#493d2e"))
		_fill_rect(img, 86, 48, 20, 34, Color("#1d2326"))
		# Gun barrel lower-right
		_fill_rect(img, 118, 92, 62, 36, Color("#1b1d20"))
		_fill_rect(img, 126, 86, 18, 12, Color("#2c3035"))
		# Green crosshair + classic HUD
		_fill_rect(img, w / 2 - 6, h / 2, 13, 1, Color("#38ff5a"))
		_fill_rect(img, w / 2, h / 2 - 6, 1, 13, Color("#38ff5a"))
		_fill_rect(img, 8, h - 18, 42, 10, Color("#121814"))
		_fill_rect(img, 12, h - 15, 30, 4, Color("#e8a828"))
		_fill_rect(img, w - 46, h - 18, 38, 10, Color("#121814"))
		_fill_rect(img, w - 42, h - 15, 24, 4, Color("#f0c848"))
		_fill_rect(img, w - 58, 8, 50, 5, Color("#d44234"))
	elif kind == 2:
		# 2009 Web Browser (Friendster / Kaskus / Forum)
		_fill_rect(img, 0, 0, w, h, Color("#e8eaee"))
		_fill_rect(img, 0, 0, w, 12, Color("#1f4e99"))
		_fill_rect(img, 0, 12, w, 12, Color("#d4d0c8"))
		_fill_rect(img, 10, 15, w - 34, 6, Color("#ffffff"))
		_fill_rect(img, 12, 30, w - 24, 18, Color("#2a6bb3"))
		_fill_rect(img, 12, 54, 42, 68, Color("#cfd8e6"))
		_fill_rect(img, 60, 54, w - 72, 68, Color("#ffffff"))
		for row in range(6):
			_fill_rect(img, 66, 60 + row * 10, 62 + ((row * 29) % 44), 4, Color("#3a4454"))
		_fill_rect(img, 0, h - 12, w, 12, Color("#1c58b8"))
	elif kind == 3:
		# 2009 MMORPG (Ragnarok / Seal style)
		_fill_rect(img, 0, 0, w, h, Color("#4e6a3c"))
		_fill_rect(img, 0, 0, w, 34, Color("#3b522e"))
		_fill_rect(img, 76, 54, 40, 42, Color("#6b824f"))
		# Top-left status window
		_fill_rect(img, 6, 6, 64, 24, Color("#202632"))
		_fill_rect(img, 10, 12, 52, 5, Color("#d84339"))
		_fill_rect(img, 10, 20, 44, 5, Color("#3a7bd5"))
		# Bottom skill hotbar & chat
		_fill_rect(img, 24, h - 20, w - 48, 14, Color("#1f232c"))
		for s in range(7):
			_fill_rect(img, 30 + s * 19, h - 17, 14, 8, Color("#c89b3c") if s % 2 == 0 else Color("#4a8fd4"))
	else:
		# Windows XP Desktop + Winamp + Notepad
		_fill_rect(img, 0, 0, w, 78, Color("#3e82d8"))
		_fill_rect(img, 0, 78, w, h - 78, Color("#499439"))
		for ic in range(4):
			_fill_rect(img, 10, 12 + ic * 22, 12, 12, Color("#f2d16b"))
		# Notepad window
		_fill_rect(img, 38, 16, 86, 88, Color("#ffffff"))
		_fill_rect(img, 38, 16, 86, 10, Color("#0a246a"))
		for row in range(6):
			_fill_rect(img, 44, 32 + row * 10, 46 + ((row * 19) % 28), 3, Color("#242830"))
		# Winamp dark player
		_fill_rect(img, 128, 28, 54, 42, Color("#1a1e26"))
		_fill_rect(img, 132, 34, 46, 12, Color("#081408"))
		_fill_rect(img, 136, 38, 26, 4, Color("#38e858"))
		_fill_rect(img, 0, h - 14, w, 14, Color("#1c58b8"))
		_fill_rect(img, 0, h - 14, 32, 14, Color("#3a8f34"))

	# Subtle CRT scanlines
	for y in range(0, h, 2):
		for x in range(w):
			img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.14))
	var tex := ImageTexture.create_from_image(img)
	_mat_cache[key] = tex
	return tex

func refresh_visuals() -> void:
	for i in range(ceiling_lights.size()):
		var l := ceiling_lights[i]
		if GameState.power_out:
			l.light_energy = 0.04
		elif GameState.current_night >= 5:
			l.light_energy = 0.22
		else:
			l.light_energy = 1.7

	for pc_num in customer_nodes.keys():
		var cust_node: Node3D = customer_nodes[pc_num]
		var scr_mat: StandardMaterial3D = pc_screen_mats[pc_num]
		var scr_light: OmniLight3D = pc_screen_lights[pc_num]
		var c: Dictionary = GameState.get_customer_by_pc(pc_num)
		var is_active := false
		if not c.is_empty() and not GameState.power_out:
			var prog: Dictionary = GameState.customer_progress.get(c["id"], {})
			is_active = not prog.get("billed", false)

		cust_node.visible = is_active
		if is_active:
			var tex := _make_crt_screen_texture(pc_num + GameState.current_night)
			scr_mat.albedo_color = Color(0.55, 0.58, 0.60)
			scr_mat.albedo_texture = tex
			scr_mat.emission_texture = tex
			scr_mat.emission_energy_multiplier = 0.85
			scr_light.light_energy = 0.65
		else:
			scr_mat.albedo_color = Color(0.025, 0.032, 0.035)
			scr_mat.albedo_texture = null
			scr_mat.emission_texture = null
			scr_mat.emission_energy_multiplier = 0.0
			scr_light.light_energy = 0.0

	if backroom_light:
		if GameState.power_out:
			backroom_light.light_energy = 0.03
		elif GameState.current_night >= 5:
			backroom_light.light_energy = 0.3
		else:
			backroom_light.light_energy = 0.85

	if GameState.current_night >= 5:
		pc13_seal_group.visible = false
		pc13_screen_mat.emission_energy_multiplier = 1.5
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
