extends SceneTree
func _initialize():
	call_deferred("capture")

func capture():
	var player = load("res://actors/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var body = player.get_node("Body")
	var rig: Skeleton3D = body.rig
	var out = FileAccess.open(OS.get_environment("POSE_PATH"),FileAccess.WRITE)
	for f in range(-72,36):
		body.phase = f/36.0-0.90/24.0/body.WALK_STRIDE
		body.blend = 1.0
		body.step(0.90/24,1.0/24)
		if f < 0: continue
		rig.force_update_all_bone_transforms()
		var frame = {}
		for j in rig.get_bone_count():
			var t = rig.get_bone_global_pose(j)*rig.get_bone_global_rest(j).affine_inverse()
			t.origin += body.get_node("Larten").position/1.46
			frame[rig.get_bone_name(j)] = [t.basis.x.x,t.basis.x.y,t.basis.x.z,0,t.basis.y.x,t.basis.y.y,t.basis.y.z,0,t.basis.z.x,t.basis.z.y,t.basis.z.z,0,t.origin.x,t.origin.y,t.origin.z,1]
		out.store_line(JSON.stringify(frame))
	quit()
