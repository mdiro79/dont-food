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
		var previous_support := -1
		var checked := 0
		for i in 180:
			body.step(speed/60.0,1.0/60)
			distance += speed/60.0
			var bone: int = rig.find_bone("DEF-foot.L")
			var pose: Transform3D = rig.get_bone_global_pose(bone)
			var foot := pose.origin * 1.46
			var support := -1
			if speed < 3 and body.blend == 1 and body.phase >= 0.085 and body.phase < 0.41:
				support = 0
			elif speed > 3 and body.running == 1 and body.blend == 1:
				# The running ankle moves around the heel, then around the toe.
				# Follow the active support point and exclude flight.
				var frame: float = body.phase * 21.0
				if frame < 6.25:
					support = 0 if frame < .9 else (1 if frame < 3.3 else 2)
					var pivot := Vector3(0,-.065,[-.04,0.,.13][support])
					var rest: Transform3D = rig.get_bone_global_rest(bone)
					foot += pose.basis * rest.basis.inverse() * pivot * 1.46
			var z = distance + foot.z
			if support >= 0 and support == previous_support:
				checked += 1
				drift = maxf(drift,absf(z-last_z))
				lateral = maxf(lateral,absf(foot.x + body.get_node("Larten").position.x - last_x))
			last_x = foot.x + body.get_node("Larten").position.x
			last_z = z
			previous_support = support
		print("Foot drift per tick: ",drift)
		print("Lateral drift per tick: ",lateral)
		if checked < 10 or drift > 0.01 or lateral > 0.002:
			quit(1)
			return
		for i in 12:
			body.step(0,1.0/60)
		if body.blend != 0:
			quit(1)
			return
	quit()
