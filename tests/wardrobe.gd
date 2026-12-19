extends SceneTree

# Exercise both imported skins and every material surface.
func _initialize():
	call_deferred("run")

func run():
	var player = load("res://actors/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var body = player.get_node("Body")
	var rig: Skeleton3D = body.rig
	var model: MeshInstance3D = rig.get_node_or_null("Portrait")
	if rig.get_bone_count() != 64 or not model or not model.skin or not model.mesh:
		return fail("Missing Biped skin or geometry")
	var bounds := model.mesh.get_aabb().merge(rig.get_node("Costume").mesh.get_aabb())
	# Rest pose is arms lowered, boot soles on the ground, crown just below the capsule.
	if absf(bounds.position.y) > 0.02 or absf(bounds.end.y - 1.282) > 0.04 or absf(bounds.size.x - 0.58) > 0.10:
		return fail("Unexpected relaxed pose dimensions: %s" % bounds)
	var used := {}
	var count := 0
	var jaw_vertices := 0
	for part in [model, rig.get_node("Costume")]:
		model = part
		var cloth := model.get_surface_override_material(0) as ShaderMaterial
		if not cloth:
			return fail("Missing character material")
		for key in ["atlas", "normals", "surface"]:
			if not cloth.get_shader_parameter(key) is Texture2D:
				return fail("Missing %s on %s" % [key,model.name])
		var bindings: Array[StringName] = []
		for i in model.skin.get_bind_count():
			var name := model.skin.get_bind_name(i)
			var index := rig.find_bone(name) if name != &"" else model.skin.get_bind_bone(i)
			if index < 0 or index >= rig.get_bone_count():
				return fail("Unresolved bind %d" % i)
			bindings.append(rig.get_bone_name(index))
		for s in model.mesh.get_surface_count():
			var arrays := model.mesh.surface_get_arrays(s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var weights = arrays[Mesh.ARRAY_WEIGHTS]
			var bones = arrays[Mesh.ARRAY_BONES]
			if weights == null or bones == null or weights.size() != points.size()*4 or bones.size() != weights.size():
				return fail("Expected four weight slots per vertex on surface %d" % s)
			for v in points.size():
				var total := 0.0
				# The front of the mandible must not stretch with the neck during sprint.
				var chin := model.name == &"Portrait" and points[v].y >= 1.114 and points[v].y < 1.135 and points[v].z > .045
				if chin:
					jaw_vertices += 1
				for j in range(v*4, v*4+4):
					if weights[j] == 0:
						continue
					var bind: int = bones[j]
					if bind < 0 or bind >= model.skin.get_bind_count() or weights[j] < 0:
						return fail("Invalid influence at surface %d vertex %d" % [s, v])
					if points[v].y < 0.1 and not (str(bindings[bind]).begins_with("DEF-foot") or str(bindings[bind]).begins_with("DEF-toe") or str(bindings[bind]).begins_with("DEF-shin")):
						return fail("Unexpected boot influence")
					if chin and bindings[bind] != &"DEF-spine.006":
						return fail("Neck influence on the chin")
					used[bindings[bind]] = true
					total += weights[j]
				if not points[v].is_finite() or not is_finite(total) or absf(total - 1.0) > 0.001:
					return fail("Invalid position or weights at surface %d vertex %d" % [s, v])
			count += points.size()
	if jaw_vertices == 0:
		return fail("No chin samples")
	for bone in [&"DEF-spine.006", &"DEF-spine.003", &"DEF-hand.L", &"DEF-hand.R", &"DEF-thigh.L", &"DEF-thigh.R", &"DEF-foot.L", &"DEF-foot.R"]:
		if not used.has(bone):
			return fail("No geometry attached to %s" % bone)
	for frame in 90:
		body.step(4.2/60.0, 1.0/60, frame >= 30 and frame < 60, (45-frame)*0.4)
		for bone in rig.get_bone_count():
			if not rig.get_bone_global_pose(bone).is_finite():
				return fail("Invalid pose for %s" % rig.get_bone_name(bone))
	print("Wardrobe OK: ", count, " skinned vertices, rest bounds ", bounds)
	quit()

func fail(reason):
	push_error(reason)
	quit(1)
