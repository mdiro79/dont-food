extends SceneTree

func _initialize():
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	for i in 6:
		await physics_frame
	var p=current_scene.get_node("Player")
	p.get_node("Rig").rotation.y=0
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in 600:
		await physics_frame
	print("Gate stop ",p.position)
	quit(0 if p.is_on_floor() and abs(p.position.z+27.43)<.1 else 1)
