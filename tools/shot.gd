extends Node
# Usage: godot --path . res://tools/Shot.tscn -- <scene> <out.png> [frames] [yaw_deg] [slide_index]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var scene: String = a[0]
	var out: String = a[1]
	var frames: int = int(a[2]) if a.size() > 2 else 40
	var yaw: float = float(a[3]) if a.size() > 3 else 9999.0
	var slide: int = int(a[4]) if a.size() > 4 else 0
	get_window().size = Vector2i(1280, 720)
	if scene.ends_with("WarnetMain.tscn"):
		GameState.start_new_game()
	var inst: Node = load(scene).instantiate()
	get_tree().root.add_child.call_deferred(inst)
	await get_tree().process_frame
	await get_tree().process_frame
	for i in slide:
		inst._on_next_pressed()
		for k in 60: await get_tree().process_frame
	var p := inst.get_node_or_null("Player")
	for i in frames:
		if p and yaw < 9000.0:
			p.rotation.y = deg_to_rad(yaw)
			p.get_node("Head").rotation.x = deg_to_rad(float(a[5]) if a.size() > 5 else -4.0)
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
