extends SceneTree
func _init() -> void:
	var inst = load("res://main.tscn").instantiate()
	get_root().add_child(inst)
	await process_frame
	await process_frame
	inst.start_run("campaign", 3)
	for i in 30:
		await process_frame
	for k in 8:
		if inst.enemies.is_empty():
			inst.spawn_enemy(false)
		inst.hit_enemy(0, 9999.0)
		for i in 20:
			await process_frame
		print("kill ", k, " ok enemies=", inst.enemies.size())
	for i in 120:
		await process_frame
	print("SURVIVED")
	quit()
