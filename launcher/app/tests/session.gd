extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var ui = load("res://main.tscn").instantiate()
	root.add_child(ui)
	while ui.auth_check.is_started():
		await process_frame
	print(ui.connection)
	if ui.connection != OS.get_environment("EXPECTED") or ui.buttons[0].disabled:
		quit(1)
		return
	if ui.connection=="connected":
		ui.login()
		if ui.login_pid>0 or not ui.buttons[2].disabled:
			quit(2)
			return
	quit()
