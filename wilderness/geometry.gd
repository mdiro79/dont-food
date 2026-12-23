extends RefCounted

# Batch the valley by material. Collision uses the same rock faces and trunk axes.
const Terrain = preload("terrain.gd")
const ROCK = Color("515255")
const WOOD = Color("654737")
const Trees = preload("trees.gd")
const FERN = Rect2(24,132,107,74)
const GRASS = Rect2(214,157,72,48)
const REED = Rect2(44,331,54,112)
const BUSH = Rect2(442,386,63,54)
const ATLAS = Vector2(720,537.6)

var land: Terrain
var root: Node3D
var solids = StaticBody3D.new()
var rng = RandomNumberGenerator.new()
var rocks = SurfaceTool.new()
var logs = SurfaceTool.new()
var trees: Trees
var geology = RandomNumberGenerator.new()
var herbs = SurfaceTool.new()
var stone_material: ShaderMaterial
var wood_material: ShaderMaterial
var ground_material: ShaderMaterial

func _init(parent: Node3D, terrain: Terrain):
	root = parent
	land = terrain
	rng.seed = 3028
	root.add_child(solids)
	for batch in [rocks,logs,herbs]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone_material = ShaderMaterial.new()
	stone_material.shader = preload("stone.gdshader")
	stone_material.set_shader_parameter("grain",preload("res://architecture/earth.png"))
	ground_material = stone_material.duplicate()
	ground_material.set_shader_parameter("ground",true)
	wood_material = stone_material.duplicate()
	wood_material.set_shader_parameter("bark",true)
	trees = Trees.new(wood_material)
	geology.seed = 9764
	var mat = ShaderMaterial.new()
	mat.shader = preload("foliage.gdshader")
	mat.set_shader_parameter("sheet",preload("undergrowth.jpg"))
	herbs.set_material(mat)

func display(mesh: Mesh, label: String, solid: bool = false):
	var instance = MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	if label == "Understory":
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(instance)
	if solid:
		var shape = mesh.create_trimesh_shape()
		shape.backface_collision = true
		collider(shape,Vector3.ZERO)

func collider(shape: Shape3D, at: Vector3):
	var body = CollisionShape3D.new()
	body.shape = shape
	body.position = at
	solids.add_child(body)

func finish():
	display(land.surface(ground_material),"Watershed",true)
	rocks.set_material(stone_material)
	logs.set_material(wood_material)
	display(rocks.commit(),"Outcrops",true)
	display(logs.commit(),"Deadwood")
	display(herbs.commit(),"Understory")

func rangef(low: float, high: float) -> float:
	return rng.randf_range(low,high)

func radial(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

func tri(batch: SurfaceTool, a: Vector3,b: Vector3,c: Vector3, color: Color):
	var normal = (c-a).cross(b-a).normalized()
	batch.set_normal(normal)
	batch.set_color(color)
	batch.add_vertex(a)
	batch.add_vertex(b)
	batch.add_vertex(c)

# Blend the side planes into worn edges while retaining the broad fracture faces.
func rock(center: Vector3, size: Vector3, spin: float = 0, tilt: float = 0):
	var large = size.length() > .84
	var sides = 17 if large else 8
	var profile = [Vector2(.01,-1),Vector2(.8,-.94),Vector2(.97,-.72),Vector2(1,.32),
		Vector2(.94,.73),Vector2(.8,.92),Vector2(.48,1),Vector2(.01,1.02)]
	if not large:
		profile = [Vector2(.02,-1),Vector2(1,-.38),Vector2(.79,.71),Vector2(.02,1)]
	var rotation = Basis(Vector3.UP,spin) * Basis(Vector3.FORWARD,tilt)
	var tone = ROCK * geology.randf_range(.8,1.18)
	var corners = []
	var rings = []
	var normals = []
	var angle = geology.randf_range(0,TAU)
	for i in sides:
		var d = radial(angle + i*TAU/sides + geology.randf_range(-.06,.06))
		var bevel = pow(pow(absf(d.x),4) + pow(absf(d.z),4),.25)
		corners.append(d * geology.randf_range(.91,1.05) / bevel)
	for row in profile:
		var ring = []
		for corner in corners:
			var v: Vector3 = corner*row.x*geology.randf_range(.94,1.04)
			v.y = row.y + row.x*(geology.randf_range(-.067,.067)+corner.x*.065)
			ring.append(center + rotation*(size*v))
		rings.append(ring)
	for r in rings.size():
		var row = []
		for i in sides:
			var tangent: Vector3 = rings[r][(i+1)%sides]-rings[r][i-1]
			var vertical: Vector3 = rings[mini(r+1,rings.size()-1)][i]-rings[maxi(r-1,0)][i]
			row.append(vertical.cross(tangent).normalized())
		normals.append(row)
	for r in range(1,rings.size()):
		rocks.set_color(tone*lerpf(.54,1.08,float(r)/rings.size()))
		for i in sides:
			var j = (i+1)%sides
			var face: Vector3 = (rings[r][i]-rings[r-1][i]).cross(rings[r-1][j]-rings[r-1][i]).normalized()
			for index in [Vector2i(r-1,i),Vector2i(r-1,j),Vector2i(r,i),Vector2i(r,i),Vector2i(r-1,j),Vector2i(r,j)]:
				rocks.set_normal(normals[index.x][index.y].lerp(face,.22).normalized())
				rocks.add_vertex(rings[index.x][index.y])
	for i in sides:
		var j = (i+1)%sides
		tri(rocks,rings[-1][i],rings[-1][j],center+rotation*Vector3.UP*size.y*1.02,tone)
		tri(rocks,rings[0][j],rings[0][i],center-rotation*Vector3.UP*size.y,tone)
	if large:
		var foot = Vector2(center.x,center.z)
		if center.y-size.y < land.height(foot)+.5:
			land.shade(foot,maxf(size.x,size.z)*1.45)

func outcrop(x: float,z: float,sx: float,sy: float,sz: float,turn: float = 0,tilt: float = 0):
	rock(land.point(Vector2(x,z))+Vector3.UP*sy*.67,Vector3(sx,sy,sz),turn,tilt)

func branch(a: Vector3,b: Vector3,r1: float,r2: float):
	var axis = (b-a).normalized()
	var side = axis.cross(Vector3.RIGHT if absf(axis.x)<.8 else Vector3.FORWARD).normalized()
	var color = WOOD * rangef(.73,1.1)
	for i in 8:
		var u = side.rotated(axis,i*TAU/8)
		var v = side.rotated(axis,(i+1)*TAU/8)
		tri(logs,a+u*r1,b+u*r2,a+v*r1,color)
		tri(logs,a+v*r1,b+u*r2,b+v*r2,color)
		tri(logs,b,b+v*r2,b+u*r2,color)

func foliage(batch: SurfaceTool, bottom: Vector3, right: Vector3, up: Vector3, rect: Rect2, tint: Color):
	batch.set_color(tint)
	batch.set_normal(Vector3.UP)
	for uv in [Vector2.ZERO,Vector2.DOWN,Vector2.RIGHT,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		batch.set_uv2(uv)
		batch.set_uv((rect.position+Vector2(uv.x,1-uv.y)*rect.size)/ATLAS)
		batch.add_vertex(bottom + right*(uv.x-.5) + up*uv.y)

func specimen(scene: PackedScene, p: Vector2, height: float, yaw: float, buried := .12, solid := false):
	var model = scene.instantiate()
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var bounds = mesh.get_aabb()
	var factor = height / bounds.size.y
	model.scale = Vector3.ONE * factor
	model.rotation.y = yaw
	var base = bounds.get_center()
	base.y = bounds.position.y + bounds.size.y * buried
	model.position = land.point(p) - model.basis * base
	root.add_child(model)
	if solid:
		var hull = mesh.mesh.create_convex_shape(true, true)
		hull.points = Transform3D(model.basis, Vector3.ZERO) * hull.points
		collider(hull, model.position)
	land.shade(p, minf(height * .55, 1.8))

func tree(p: Vector2, height: float, fir: bool, solid: bool):
	var scale = height / 8.0
	var variant = rng.randi_range(0,3)
	var yaw = rangef(0,TAU)
	if fir and solid and p.length() < 18.0:
		specimen(preload("grove/model13.glb"), p, height, yaw, .04)
	else:
		var instance = MeshInstance3D.new()
		instance.mesh = trees.mesh(fir,solid,variant)
		instance.position = land.point(p)
		instance.scale = Vector3.ONE*scale
		instance.rotation.y = yaw
		if not solid:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)
	if solid:
		var shape = CylinderShape3D.new()
		shape.radius = scale*.32
		shape.height = height*.75
		collider(shape,land.point(p)+Vector3.UP*height*.375)
		land.shade(p,scale*2.15)

func plant(p: Vector2, scale: float, rect: Rect2):
	var base = land.point(p)-Vector3.UP*.04
	var tint = Color(.79,.85,.77)*rangef(.68,1.0)
	var spin = rangef(0,PI)
	for i in 3:
		var d = radial(spin+i*PI/3)
		var lean = d.cross(Vector3.UP)*.2
		foliage(herbs,base,d*scale*rect.size.x/rect.size.y,(Vector3.UP+lean)*scale,rect,tint)
