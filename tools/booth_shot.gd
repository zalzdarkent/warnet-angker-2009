extends Node
func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	GameState.start_new_game()
	var inst: Node = load("res://scenes/WarnetMain.tscn").instantiate()
	get_tree().root.add_child.call_deferred(inst)
	await get_tree().process_frame
	await get_tree().process_frame
	var p := inst.get_node("Player")
	var h := p.get_node("Head")
	# Shot 1: Aisle facing left-row booths (PC 1 occupied + PC 2 empty)
	for i in 45:
		p.global_position = Vector3(-1.45, 0.0, 1.45)
		p.rotation.y = deg_to_rad(90.0)
		h.rotation.x = deg_to_rad(-14.0)
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png("qa/art/r6/booth_back.png")

	get_tree().quit()
