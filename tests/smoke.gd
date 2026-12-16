extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://main.tscn")
	if not scene:
		quit(1)
		return
	var main = scene.instantiate()
	root.add_child(main)
	await process_frame
	for path in ["World","Session","UI","World/Player","World/Player/Rig/Arm/Camera3D"]:
		if not main.has_node(path):
			push_error(path)
			quit(1)
			return
	print("Scene OK")
	quit()
