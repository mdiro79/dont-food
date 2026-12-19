extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var player = load("res://actors/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var body = player.get_node("Body")
	var rig = body.rig
	if rig.get_bone_count() != 64 or rig.find_bone("DEF-foot.L") < 0:
		quit(1)
		return
	for speed in [0.90,4.2]:
		var drift := 0.0
		var distance := 0.0
		var last_z := 0.0
		var last_x := 0.0
		var lateral := 0.0
		var planted := false
		for i in 180:
			body.step(speed/60.0,1.0/60)
			distance += speed/60.0
			var foot = rig.get_bone_global_pose(rig.find_bone("DEF-foot.L")).origin * 1.46
			var z = distance + foot.z
			var contact = body.blend == 1 and body.phase < (0.36 if speed>3 else 0.41) and (speed>3 or body.phase >= 0.085) and (speed<3 or body.running==1)
			if contact and planted:
				drift = maxf(drift,absf(z-last_z))
				lateral = maxf(lateral,absf(foot.x + body.get_node("Larten").position.x - last_x))
			last_x = foot.x + body.get_node("Larten").position.x
			last_z = z
			planted = contact
		print("Foot drift per tick: ",drift)
		print("Lateral drift per tick: ",lateral)
		if drift > 0.01 or (speed < 3 and lateral > 0.002):
			quit(1)
			return
		for i in 12:
			body.step(0,1.0/60)
		if body.blend != 0:
			quit(1)
			return
	quit()
