extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var screen = load("res://main.tscn").instantiate()
	root.add_child(screen)
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/launcher.png")
	quit()
