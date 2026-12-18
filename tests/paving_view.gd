extends SceneTree

func _initialize():
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	var c=Camera3D.new()
	root.add_child(c)
	c.projection=Camera3D.PROJECTION_ORTHOGONAL
	var origin=current_scene.ROAD_CENTER
	c.size=current_scene.ROAD_REPEAT.y
	c.position=Vector3(origin.x,2,origin.y)
	c.rotation.x=-PI/2
	current_scene.get_node("Player").visible=false
	if OS.has_environment("CHECK_ALBEDO"):
		var paving=current_scene.get_node("Paving").get_child(0)
		paving.mesh.material.set_shader_parameter("lighting",0.0)
		root.world_3d.environment.fog_enabled=false
	await process_frame
	c.make_current()
	await process_frame
	await RenderingServer.frame_post_draw
	var result=root.get_texture().get_image().save_png(OS.get_environment("PAVING_CAPTURE"))
	quit(0 if result==OK else 1)
