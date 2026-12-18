extends SceneTree

var failed=false

func _initialize():
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	for i in 4:
		await physics_frame
	# Ray from the clear pavement, independent of the player capsule.
	for probe in [[5.0,.38,4.37],[6.79,.19,4.52],[6.79,1.5,4.67],[9.2,1.5,4.73],[4.0,1.5,4.63]]:
		var origin=Vector3(-4.22,probe[1],probe[0])
		var query=PhysicsRayQueryParameters3D.create(origin,origin+Vector3.LEFT,1)
		var hit=root.world_3d.direct_space_state.intersect_ray(query)
		if hit.is_empty() or abs(hit.position.x+probe[2])>.015:
			push_error("Unexpected wall at %s: %s"%[origin,hit])
			failed=true
	if not failed:
		print("Pier, threshold, door, plaster and masonry collisions OK")
	quit(1 if failed else 0)
