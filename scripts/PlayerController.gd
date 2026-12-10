class_name PlayerController
extends CharacterBody3D

@export var move_speed: float = 4.0
@export var mouse_sensitivity: float = 0.0028
@export var key_turn_speed: float = 2.2
@export var bob_freq: float = 9.0
@export var bob_amp: float = 0.035

var head: Node3D
var camera: Camera3D
var raycast: RayCast3D
var flashlight: SpotLight3D
var can_move: bool = true
var current_target: Interactable = null
var flashlight_on: bool = true
var _bob_time: float = 0.0
var _step_primed: bool = true
var _shake_time: float = 0.0
var _shake_dur: float = 0.0
var _shake_amp: float = 0.0
var _arms: Node3D
var _avatar: Node3D
var _flashlight_lens_mat: StandardMaterial3D
var _skin_mat: StandardMaterial3D
var _cloth_mat: StandardMaterial3D
var _pants_mat: StandardMaterial3D
var _base_cam_y: float = 0.0

signal target_changed(prompt: String)
signal flashlight_changed(is_on: bool)

func _ready() -> void:
	head = $Head
	camera = $Head/Camera3D
	raycast = $Head/Camera3D/RayCast3D
	flashlight = $Head/Camera3D/Flashlight
	_base_cam_y = camera.position.y
	if flashlight:
		flashlight.visible = flashlight_on
	camera.cull_mask = 9
	if flashlight:
		flashlight.light_cull_mask = 0xFFFFF & ~8  # hands stay lit by the room only
	_build_avatar()
	_build_first_person_arms()
	mouse_sensitivity = SettingsManager.mouse_sensitivity
	SettingsManager.settings_changed.connect(func():
		mouse_sensitivity = SettingsManager.mouse_sensitivity
	)

func _make_mats() -> void:
	if _skin_mat != null:
		return
	_skin_mat = StandardMaterial3D.new()
	_skin_mat.albedo_color = Color("#6c5e52")
	_skin_mat.roughness = 0.75
	_cloth_mat = StandardMaterial3D.new()
	_cloth_mat.albedo_color = Color("#15181a")
	_cloth_mat.roughness = 0.9
	_pants_mat = StandardMaterial3D.new()
	_pants_mat.albedo_color = Color("#1a1f29")
	_pants_mat.roughness = 0.92

func _add_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, layers: int, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.layers = layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _build_avatar() -> void:
	_make_mats()
	_avatar = Node3D.new()
	_avatar.name = "Avatar"
	add_child(_avatar)

	var leg := CapsuleMesh.new()
	leg.radius = 0.085
	leg.height = 0.82
	_add_part(_avatar, leg, _pants_mat, Vector3(-0.105, 0.42, 0.0), 2)
	_add_part(_avatar, leg, _pants_mat, Vector3(0.105, 0.42, 0.0), 2)

	var shoe := BoxMesh.new()
	shoe.size = Vector3(0.13, 0.09, 0.28)
	_add_part(_avatar, shoe, _pants_mat, Vector3(-0.105, 0.045, -0.04), 2)
	_add_part(_avatar, shoe, _pants_mat, Vector3(0.105, 0.045, -0.04), 2)

	var torso := CapsuleMesh.new()
	torso.radius = 0.185
	torso.height = 0.66
	_add_part(_avatar, torso, _cloth_mat, Vector3(0, 1.05, 0.0), 2)

	var arm := CapsuleMesh.new()
	arm.radius = 0.062
	arm.height = 0.56
	var arm_l := _add_part(_avatar, arm, _cloth_mat, Vector3(-0.245, 1.06, 0.0), 2)
	arm_l.rotation_degrees.z = 6.0
	var arm_r := _add_part(_avatar, arm, _cloth_mat, Vector3(0.245, 1.06, 0.0), 2)
	arm_r.rotation_degrees.z = -6.0

	var head := SphereMesh.new()
	head.radius = 0.115
	head.height = 0.23
	_add_part(_avatar, head, _skin_mat, Vector3(0, 1.52, 0.0), 2)

	var hair := SphereMesh.new()
	hair.radius = 0.12
	hair.height = 0.16
	_add_part(_avatar, hair, _cloth_mat, Vector3(0, 1.57, 0.01), 2)

func _build_first_person_arms() -> void:
	_make_mats()
	_arms = Node3D.new()
	_arms.name = "FirstPersonArms"
	camera.add_child(_arms)

	# Right hand holding a vintage metal flashlight, tucked cleanly at lower-right
	var arm_root := Node3D.new()
	arm_root.position = Vector3(0.24, -0.23, -0.26)
	arm_root.rotation_degrees = Vector3(4.0, -7.0, 5.0)
	_arms.add_child(arm_root)

	var sleeve := CapsuleMesh.new()
	sleeve.radius = 0.036
	sleeve.height = 0.34
	var fore := _add_part(arm_root, sleeve, _cloth_mat, Vector3(0.02, -0.04, 0.02), 8, false)
	fore.rotation_degrees = Vector3(84.0, -10.0, 0.0)

	var cuff := CylinderMesh.new()
	cuff.top_radius = 0.039
	cuff.bottom_radius = 0.039
	cuff.height = 0.028
	var c := _add_part(arm_root, cuff, _cloth_mat, Vector3(0.0, -0.02, -0.11), 8, false)
	c.rotation_degrees.x = 84.0

	# Curled hand gripping the flashlight barrel
	var palm := BoxMesh.new()
	palm.size = Vector3(0.056, 0.048, 0.072)
	_add_part(arm_root, palm, _skin_mat, Vector3(-0.004, -0.008, -0.165), 8, false)
	var thumb := CapsuleMesh.new()
	thumb.radius = 0.009
	thumb.height = 0.048
	var th := _add_part(arm_root, thumb, _skin_mat, Vector3(-0.028, 0.015, -0.175), 8, false)
	th.rotation_degrees = Vector3(72.0, 12.0, 20.0)

	# 3D metal flashlight prop
	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color("#1e2022")
	metal_mat.metallic = 0.45
	metal_mat.roughness = 0.48
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#3a342c")
	trim_mat.metallic = 0.55
	trim_mat.roughness = 0.40
	_flashlight_lens_mat = StandardMaterial3D.new()
	_flashlight_lens_mat.albedo_color = Color("#fff2cc")
	_flashlight_lens_mat.emission_enabled = true
	_flashlight_lens_mat.emission = Color(1.0, 0.88, 0.62)
	_flashlight_lens_mat.emission_energy_multiplier = 1.4 if flashlight_on else 0.0

	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.018
	barrel.bottom_radius = 0.019
	barrel.height = 0.19
	var b_mi := _add_part(arm_root, barrel, metal_mat, Vector3(-0.005, 0.006, -0.185), 8, false)
	b_mi.rotation_degrees.x = 90.0

	var head_cone := CylinderMesh.new()
	head_cone.top_radius = 0.030
	head_cone.bottom_radius = 0.019
	head_cone.height = 0.046
	var h_mi := _add_part(arm_root, head_cone, trim_mat, Vector3(-0.005, 0.006, -0.295), 8, false)
	h_mi.rotation_degrees.x = 90.0

	var lens := CylinderMesh.new()
	lens.top_radius = 0.026
	lens.bottom_radius = 0.026
	lens.height = 0.008
	var l_mi := _add_part(arm_root, lens, _flashlight_lens_mat, Vector3(-0.005, 0.006, -0.319), 8, false)
	l_mi.rotation_degrees.x = 90.0

func shake(amount: float = 0.05, duration: float = 0.35) -> void:
	_shake_amp = amount
	_shake_time = duration
	_shake_dur = maxf(duration, 0.001)

func set_active(active: bool) -> void:
	can_move = active
	if active:
		call_deferred("_capture_mouse")
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		current_target = null
		emit_signal("target_changed", "")

func _capture_mouse() -> void:
	if can_move:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event: InputEvent) -> void:
	if not can_move:
		return
	if event is InputEventMouseMotion:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			rotate_y(-event.relative.x * mouse_sensitivity)
			head.rotate_x(-event.relative.y * mouse_sensitivity)
			head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80.0), deg_to_rad(80.0))
	elif event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif event.is_action_pressed("interact") and current_target != null:
		AudioManager.play_sfx("click")
		current_target.trigger_interact()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F:
		flashlight_on = not flashlight_on
		if flashlight:
			flashlight.visible = flashlight_on
		if _flashlight_lens_mat:
			_flashlight_lens_mat.emission_energy_multiplier = 1.4 if flashlight_on else 0.0
		AudioManager.play_sfx("click", -4.0)
		emit_signal("flashlight_changed", flashlight_on)

func _physics_process(delta: float) -> void:
	if not can_move:
		return

	# Fallback camera rotation with Arrow Keys (360 degrees)
	var turn_x := 0.0
	var turn_y := 0.0
	if Input.is_action_pressed("ui_left"):
		turn_x += 1.0
	if Input.is_action_pressed("ui_right"):
		turn_x -= 1.0
	if Input.is_action_pressed("ui_up"):
		turn_y += 1.0
	if Input.is_action_pressed("ui_down"):
		turn_y -= 1.0
	if turn_x != 0.0:
		rotate_y(turn_x * key_turn_speed * delta)
	if turn_y != 0.0:
		head.rotate_x(turn_y * key_turn_speed * delta)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80.0), deg_to_rad(80.0))

	if not is_on_floor():
		velocity.y -= 9.8 * delta

	var input_dir := Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		input_dir.y -= 1.0
	if Input.is_action_pressed("move_backward"):
		input_dir.y += 1.0
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1.0
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1.0
	input_dir = input_dir.normalized()

	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if direction != Vector3.ZERO:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 8.0 * delta)

	move_and_slide()

	# Subtle POV head-bob while walking
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.3 and is_on_floor():
		_bob_time += delta * bob_freq
		var bob_sin := sin(_bob_time)
		camera.position.y = _base_cam_y + bob_sin * bob_amp
		camera.position.x = cos(_bob_time * 0.5) * (bob_amp * 0.45)
		if bob_sin < -0.82 and _step_primed:
			_step_primed = false
			AudioManager.play_footstep()
		elif bob_sin > 0.0:
			_step_primed = true
	else:
		_step_primed = true
		camera.position.y = move_toward(camera.position.y, _base_cam_y, delta * 0.25)
		camera.position.x = move_toward(camera.position.x, 0.0, delta * 0.25)

	if _arms:
		_arms.position.x = cos(_bob_time * 0.5) * 0.008
		_arms.position.y = sin(_bob_time * 1.0) * 0.006
		_arms.rotation.z = sin(_bob_time * 0.5) * 0.012

	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var k := _shake_time / _shake_dur
		camera.position += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake_amp * k

	_update_raycast()

func _update_raycast() -> void:
	var hit: Object = raycast.get_collider() if raycast.is_colliding() else null
	var next_target: Interactable = hit as Interactable
	if next_target != current_target:
		current_target = next_target
		if current_target != null:
			emit_signal("target_changed", current_target.get_prompt())
		else:
			emit_signal("target_changed", "")
