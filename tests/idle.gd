extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var player = load("res://actors/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var body = player.get_node("Body")
	var rig: Skeleton3D = body.rig
	assert(body.calm_tracks.size() == body.CALM.get_track_count())
	assert(body.alert_tracks.size() == body.ALERT.get_track_count())
	var head := rig.find_bone("DEF-spine.006")
	var feet := [rig.find_bone("DEF-foot.L"),rig.find_bone("DEF-foot.R")]
	var start := {}
	var peak := 0.0
	var drift := 0.0
	var last := rig.get_bone_global_pose(head).basis.get_rotation_quaternion()
	for tick in 840:
		body.step(0.,1./60)
		if tick == 120 or tick == 800:
			assert(body.alert_weight == 0.)
		if tick == 470:
			assert(body.alert_weight == 1.)
		for bone in feet:
			var foot := rig.get_bone_global_pose(bone).origin
			if tick == 0:
				start[bone] = foot
			drift = maxf(drift,foot.distance_to(start[bone]))
		var current := rig.get_bone_global_pose(head).basis.get_rotation_quaternion()
		peak = maxf(peak,last.angle_to(current))
		last = current
	print("Idle drift ",drift," head step ",rad_to_deg(peak))
	assert(drift < .001 and peak < deg_to_rad(4.0))
	for i in 720:
		body.step(0.,1./60)
	assert(body.alert_weight == 1.)
	for speed in [0.9,4.2,0.]:
		for i in 45:
			body.step(speed/60.,1./60.)
		assert(body.alert_weight == 0.)
	quit()
