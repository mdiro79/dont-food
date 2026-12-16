extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var source = OS.get_environment("TEST_COPY")
	var service = preload("res://updater.gd").new(OS.get_environment("GH_BIN"),OS.get_executable_path(),source+"-updated")
	if service.allowed("../a") or service.allowed("docs/a") or service.allowed("file.cmd"):
		quit(1)
		return
	var result = service.install(source)
	print(result)
	if not result is Array:
		quit(2)
		return
	var prepared = service.prepare(result[0])
	print(prepared)
	if not prepared is Array:
		quit(3)
		return
	print(service.install(result[0]))
	quit()
