extends SceneTree

# Use the same camera transforms, animation ticks and viewport for each revision.
const VIEWS = [
	["approach", 0.0, 9.0, 0.0, -0.345],
	["shelter", -10.0, -8.5, PI + 0.22, -0.09],
	["trees", 4.0, 2.8, -0.57, -0.07],
	["river", -2.0, -20.0, -0.61, -0.23],
]

func _initialize():
	var output = OS.get_environment("VALLEY_CAPTURES")
	if not output.is_absolute_path() or DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Set VALLEY_CAPTURES to an absolute output directory")
		quit(1)
		return
	if change_scene_to_file("res://wilderness/valley.tscn") != OK:
		quit(1)
		return
	await scene_changed
	var level = current_scene
	if not level.get("player"):
		push_error("The valley did not initialize")
		quit(1)
		return
	var player = level.player
	for view in VIEWS:
		player.position = level.terrain.point(Vector2(view[1],view[2])) + Vector3.UP*0.07
		player.velocity = Vector3.ZERO
		player.get_node("Rig").rotation.y = view[3]
		player.get_node("Body").rotation.y = view[3]
		level.arm.rotation.x = view[4]
		for frame in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		if level.arm.get_hit_length() < 2.5:
			push_error("Blocked comparison camera at " + view[0])
			quit(1)
			return
		var capture = root.get_texture().get_image()
		if capture.save_png(output.path_join(view[0] + ".png")) != OK:
			quit(1)
			return
		print(view[0], "  ", capture.get_size(), "  boom ", level.arm.get_hit_length())
	quit()
