extends SceneTree

func _initialize():
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	for i in 6:
		await physics_frame
	var p=current_scene.get_node("Player")
	p.get_node("Rig").rotation.y=0
	# Walk from the west doorstep to the centreline before sprinting through the arch.
	Input.action_press("right")
	for i in 145:await physics_frame
	Input.action_release("right")
	assert(abs(p.position.x)<.45)
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in 600:
		await physics_frame
	print("North gate crossing ",p.position)
	quit(0 if p.is_on_floor() and p.position.z< -30 else 1)
