extends SceneTree

func _initialize():
	call_deferred("run")

func fail(message):
	push_error(message)
	quit(1)

func run():
	var player = load("res://actors/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var body = player.get_node("Body")
	var rig: Skeleton3D = body.rig
	var clip: Animation = body.SPRINT
	if body.sprint_tracks.size() != clip.get_track_count() or not is_equal_approx(clip.length,21./24):
		return fail("Missing sprint tracks or wrong period")
	var previous := {}
	var start_phase := 0.0
	var peak := 0.0
	for tick in 169:
		body.step(4.2/96,1./96)
		if tick < 83:
			continue
		if not rig.get_bone_pose_position(rig.find_bone("root")).is_zero_approx():
			return fail("Root movement must be applied by the motor only")
		for i in rig.get_bone_count():
			var q := rig.get_bone_pose_rotation(i)
			if not q.is_finite() or not q.is_normalized():
				return fail("Invalid sprint rotation")
			if previous.has(i):
				peak = maxf(peak,q.angle_to(previous[i]))
			previous[i] = q
		if tick == 83:
			start_phase = body.phase
		if tick == 167:
			if absf(wrapf(body.phase-start_phase,-.5,.5)) > .0001:
				return fail("Phase drift")
		for side in [".L",".R"]:
			var index := rig.find_bone("DEF-foot"+side)
			var foot := rig.get_bone_global_pose(index).origin
			var phase := fposmod(float(body.phase)+(0.5 if side==".R" else 0.),1.)
			if phase > .47 and phase < .57 and foot.y < .28:
				return fail("Missing heel recovery "+side)
	if peak > deg_to_rad(10.):
		return fail("Discontinuous sprint rotation")
	print("Maximum rotation per 1/96 s, including wrap: ",rad_to_deg(peak))
	for speed in [0.9,4.2,0.0]:
		for i in 45:
			body.step(speed/60.,1./60.,i>=10 and i<22,4.-i*.3)
			for j in rig.get_bone_count():
				if not rig.get_bone_global_pose(j).is_finite():
					return fail("Non-finite movement transition")
	if body.blend != 0. or body.running != 0. or body.airborne != 0.:
		return fail("Sprint failed to settle")
	quit()
