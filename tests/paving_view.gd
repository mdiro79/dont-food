extends SceneTree

func _initialize():
	change_scene_to_file("res://world/lane.tscn")
	await process_frame
	var c=Camera3D.new()
	root.add_child(c)
	c.current=true
	c.projection=Camera3D.PROJECTION_ORTHOGONAL
	c.size=1.2672
	c.position=Vector3(.32,2,9.4)
	c.rotation.x=-PI/2
	await process_frame
	c.make_current()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("PAVING_CAPTURE"))
	quit()
