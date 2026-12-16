extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/yard.png")
	quit()
