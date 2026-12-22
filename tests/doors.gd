extends SceneTree
# Test every doorway with the actual player capsule, from the public street.
func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/"):
		quit(2)
		return
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	for i in 4:await physics_frame
	var city=current_scene.get_node("District")
	var actor=city.player
	for key in city.NAMES:
		var start=city.towns[key]
		actor.position=start+Vector3.UP*.1
		actor.velocity=Vector3.ZERO
		actor.get_node("Rig").rotation.y=0 if start.z< -55 else PI
		Input.action_press("forward")
		Input.action_press("sprint")
		for i in 89:await physics_frame
		Input.action_release("forward")
		Input.action_release("sprint")
		city.nearest()
		if city.station!=key or not actor.is_on_floor():
			print("FAIL ",key,actor.position)
			quit(1)
			return
	print("PASS: 12 doors from street to interaction range")
	quit()
