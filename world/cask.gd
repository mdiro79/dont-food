extends RigidBody3D

# Local Y is the stave axis. The convex hull follows both shoulders.
func _ready():
	mass=12
	physics_material_override=PhysicsMaterial.new()
	physics_material_override.friction=.26
	linear_damp=.65
	angular_damp=1.5
	collision_mask=3
	can_sleep=true
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hull=PackedVector3Array()
	var profile=[Vector2(.287,-.45),Vector2(.303,-.39),Vector2(.335,-.21),Vector2(.35,0),Vector2(.335,.21),Vector2(.303,.39),Vector2(.287,.45)]
	for i in 16:
		var a=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/16)
		var b=a.rotated(Vector3.UP,TAU/16)
		var wood=Color("895135")*(.78+.19*sin(i*11.))
		wood.a=1
		for k in 6:
			var u=profile[k]
			var v=profile[k+1]
			var left=a*u.x+Vector3.UP*u.y
			var right=b*u.x+Vector3.UP*u.y
			var high=b*v.x+Vector3.UP*v.y
			var end=a*v.x+Vector3.UP*v.y
			hull.append(left)
			hull.append(end)
			quad(st,left,right,high,end,wood)
			if k in [0,2,3,5]:
				var f=.76 if k in [0,2] else .02
				var g=f+.22 if k in [0,5] else f+.17
				quad(st,left.lerp(end,f)+a*.009,right.lerp(high,f)+b*.009,right.lerp(high,g)+b*.009,left.lerp(end,g)+a*.009,Color("38313a"))
		for sign in [-1,1]:
			var center=Vector3.UP*.45*sign
			st.set_color(Color("76482e"))
			for pt in [center,center+a*.287,center+b*.287]:
				st.add_vertex(pt)
	st.generate_normals()
	var visual=MeshInstance3D.new()
	visual.mesh=st.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	visual.material_override=mat
	add_child(visual)
	var shape=CollisionShape3D.new()
	var convex=ConvexPolygonShape3D.new()
	convex.points=hull
	shape.shape=convex
	add_child(shape)

func quad(st,a,b,c,d,col):
	st.set_color(col)
	for pt in [a,d,c,a,c,b]:
		st.add_vertex(pt)
