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

	# 1. Clean gameplay HUD + corridor view
	for i in 35:
		p.global_position = Vector3(0.0, 0.0, 3.0)
		p.rotation.y = deg_to_rad(0.0)
		h.rotation.x = deg_to_rad(-6.0)
		await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
	get_viewport().get_texture().get_image().save_png("qa/art/r7/hud_clean.png")

	# 2. CCTV close-up mounted on back wall above PC 13
	for i in 25:
		p.global_position = Vector3(2.9, 0.0, -4.9)
		p.rotation.y = deg_to_rad(-28.0)
		h.rotation.x = deg_to_rad(28.0)
		await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
	get_viewport().get_texture().get_image().save_png("qa/art/r7/cctv_closeup.png")

	# 3. Tabbed SettingsModal (Kontrol tab)
	inst.settings_modal.open()
	inst.settings_modal._select_tab(3)
	for i in 20:
		await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
	get_viewport().get_texture().get_image().save_png("qa/art/r7/settings_kontrol.png")
	get_tree().quit()
