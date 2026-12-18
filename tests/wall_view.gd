extends SceneTree

func _initialize():
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	for i in 8: await physics_frame
	await capture("Street")
	current_scene.get_node("Player").visible=false
	var camera=Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	camera.position=Vector3(3.2,3.8,7.7)
	camera.look_at(Vector3(-4.84,3.85,7.2))
	await capture("House")
	camera.position=Vector3(-.2,1.9,3.9)
	camera.look_at(Vector3(-4.84,1.96,2.1))
	await capture("Stone")

	quit()

func capture(label):
	await process_frame
	await RenderingServer.frame_post_draw
	var filename=OS.get_environment("WALL_CAPTURE").path_join(label+".png")
	if root.get_texture().get_image().save_png(filename)!=OK:
		quit(1)
