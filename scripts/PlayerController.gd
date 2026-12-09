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
var _shake_time: float = 0.0
var _shake_dur: float = 0.0
var _shake_amp: float = 0.0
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
	mouse_sensitivity = SettingsManager.mouse_sensitivity
	SettingsManager.settings_changed.connect(func():
		mouse_sensitivity = SettingsManager.mouse_sensitivity
	)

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
		camera.position.y = _base_cam_y + sin(_bob_time) * bob_amp
		camera.position.x = cos(_bob_time * 0.5) * (bob_amp * 0.45)
	else:
		camera.position.y = move_toward(camera.position.y, _base_cam_y, delta * 0.25)
		camera.position.x = move_toward(camera.position.x, 0.0, delta * 0.25)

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
