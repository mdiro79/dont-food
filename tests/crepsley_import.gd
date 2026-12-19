extends SceneTree

func _initialize():
	var model = load("res://actors/crepsley/Crepsley.glb").instantiate()
	root.add_child(model)
	model.print_tree_pretty()
	var rig = model.find_children("*","Skeleton3D",true,false)[0]
	print(rig.get_bone_count())
	for joint in ["Hips","Head","Jaw","Tail.L","Arm.R","Foot.L"]:
		assert(rig.find_bone(joint) >= 0)
	var meshes = model.find_children("*","MeshInstance3D",true,false)
	assert(meshes.size() == 2)
	for part in meshes:
		assert(part.skin != null)
	rig.set_bone_pose_rotation(rig.find_bone("Head"),Quaternion(Vector3.UP,0.2))
	rig.force_update_all_bone_transforms()
	assert(rig.get_bone_global_pose(rig.find_bone("Head")).is_finite())
	model.free()
	quit()
