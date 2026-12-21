extends SceneTree

func _initialize():
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	await process_frame
	var p=current_scene.get_node("Player")
	var w=current_scene.get_node("Workshop")
	p.position=Vector3(1,.1,-5)
	p.get_node("Rig").rotation.y=0
	Input.action_press("right")
	Input.action_press("sprint")
	for i in 115:await physics_frame
	Input.action_release("right")
	Input.action_release("sprint")
	for i in 22:await physics_frame
	print("Street to lot ",p.position)
	assert(p.position.x>6.0 and p.is_on_floor())
	var origin=p.global_position
	var initial=root.get_camera_3d().get_camera_transform()
	w.hold()
	assert(w.guide.global_position.distance_to(initial.origin)<.005)
	var last=w.guide.global_position
	var peak=0.
	var body=p.get_node("Body")
	var rig=body.rig
	for i in 180:
		w._process(1./24)
		peak=maxf(peak,last.distance_to(w.guide.global_position))
		last=w.guide.global_position
		if i>=32 and i<179:
			assert(w.paper.visible)
			for side in [".L",".R"]:
				var thumb=rig.to_global(rig.get_bone_global_pose(rig.find_bone("DEF-thumb.02"+side)).origin)
				var local=w.paper.to_local(thumb)
				assert(abs(local.z)<.02 and abs(local.x)<.38)
		if i<179:assert(w.mode=="paper")
	print("Camera step ",peak," state ",w.mode)
	assert(peak<.13 and w.mode=="editor")
	w.close()
	assert(p.global_position.is_equal_approx(origin))
	quit()
