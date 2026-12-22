extends SceneTree
const Courses=preload("res://world/walls/courses.gd")
const Detail=preload("res://world/details.gd")

func _initialize():
	for field in [true,false]:
		for wh in [Vector2(6,9),Vector2(.23,3),Vector2(4.7,5.3),Vector2(.7,.47)]:
			var m=Courses.relief(wh.x,wh.y,field)
			assert(m==Courses.relief(wh.x,wh.y,field))
			var arrays=m.surface_get_arrays(0)
			var points=arrays[Mesh.ARRAY_VERTEX]
			var uv=arrays[Mesh.ARRAY_TEX_UV]
			var indices=arrays[Mesh.ARRAY_INDEX]
			var bounds=m.get_aabb()
			assert(bounds.size.z>.032 and bounds.size.z<.066)
			assert(is_equal_approx(bounds.size.x,wh.x) and is_equal_approx(bounds.size.y,wh.y))
			var repeat=3. if field else 2.45
			for i in points.size():
				var p=points[i]
				var expected=Vector2(p.x+wh.x*.5,wh.y*.5-p.y)/repeat
				assert(expected.distance_to(uv[i])<.0001)
			for i in range(0,indices.size(),3):
				var a=points[indices[i]]
				var cross=(points[indices[i+2]]-a).cross(points[indices[i+1]]-a)
				assert(cross.is_finite() and cross.length_squared()>0.0 and cross.z>=-.000001)
	for kind in ["shop","mill","fountain","sail","depot","fir","torso","barrel"]:
		var first=Detail.add(root,kind,Vector3.ZERO,5 if kind=="shop" else 0)
		var second=Detail.add(root,kind,Vector3.ZERO,5 if kind=="shop" else 0)
		assert(first.mesh==second.mesh and first.mesh.get_surface_count()==1)
	print("PASS: stone volume, UV registration, triangle orientation and shared detail meshes")
	quit()
