extends SceneTree

func _initialize():
	await process_frame
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	print("Player bounds ",game.get_bounds(game.imported))
	for n in game.imported.find_children("*","MeshInstance3D",true,false):
		if "CarPaint" in n.name or "HeadLights" in n.name:
			print(n.name,game.car.global_transform.affine_inverse()*n.global_transform*n.get_aabb())
	for i in range(4):
		game.toggle("WEATHER")
		game.toggle("CAMERA")
		game.toggle("CAR")
		await process_frame
	game.controls.gas=true
	for i in range(60): game._physics_process(1.0/60)
	assert(game.speed>4 and game.car.position.z<10)
	game.controls.gas=false
	game.controls.brake=true
	for i in range(50): game._physics_process(1.0/60)
	assert(game.speed<=0)
	game.toggle("RESET")
	await create_timer(.4).timeout
	print("Smoke passed")
	quit()
