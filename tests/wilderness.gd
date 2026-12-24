extends SceneTree

const Terrain = preload("res://wilderness/terrain.gd")
var level
var player

func _initialize():
	if change_scene_to_file("res://wilderness/valley.tscn") != OK:
		quit(1)
		return
	await scene_changed
	level = current_scene
	if not level.get("player"):
		push_error("The valley did not initialize")
		quit(1)
		return
	player = level.player
	for i in 12:
		await physics_frame
	if not player.is_on_floor():
		push_error("Missing ground under the arrival slope")
		quit(1)
		return
	Input.action_press("sprint")
	for path in [
		Terrain.WEST, Terrain.EAST, Terrain.OUTLET,
		Terrain.RIDGE, Terrain.WEST_BANK, Terrain.MEADOW, Terrain.EAST_BANK,
	]:
		if not await walk(path):
			quit(1)
			return
		if path == Terrain.WEST:
			player.intent.interact = true
			for i in 210:
				await physics_frame
			if level.rain > 0.0:
				push_error("Shelter interaction failed")
				quit(1)
				return
	Input.action_release("sprint")
	print("Valley routes and rain shelter passed")
	quit()

func walk(path: Array) -> bool:
	player.position = level.terrain.point(path[0]) + Vector3.UP*0.1
	player.velocity = Vector3.ZERO
	for target in path.slice(1):
		Input.action_press("forward")
		var reached = false
		for i in 260:
			var delta = Vector2(player.position.x,player.position.z) - target
			if delta.length() < 0.3:
				reached = true
				break
			player.get_node("Rig").rotation.y = atan2(delta.x,delta.y)
			await physics_frame
		Input.action_release("forward")
		if not reached:
			push_error("Blocked near %s on the way to %s" % [player.position,target])
			return false
	for i in 20:
		await physics_frame
	return true
