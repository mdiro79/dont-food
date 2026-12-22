extends RefCounted

# Batch the valley by material. Collision uses the same rock faces and trunk axes.
const Terrain = preload("terrain.gd")
const ROCK = Color("515255")
const WOOD = Color("654737")
const CONIFER = Color("7db9a9")
const FERN = Rect2(24,132,107,74)
const GRASS = Rect2(214,157,72,48)
const REED = Rect2(44,331,54,112)
const BUSH = Rect2(116,347,70,72)
const LEAVES = Rect2(10,65,191,142)
const ATLAS = Vector2(720,537.6)

var land: Terrain
var root: Node3D
var solids = StaticBody3D.new()
var rng = RandomNumberGenerator.new()
var rocks = SurfaceTool.new()
var logs = SurfaceTool.new()
var crowns = SurfaceTool.new()
var herbs = SurfaceTool.new()
var stone_material: ShaderMaterial
var wood_material: ShaderMaterial
var ground_material: ShaderMaterial

func _init(parent: Node3D, terrain: Terrain):
	root = parent
	land = terrain
	rng.seed = 3028
	root.add_child(solids)
	for batch in [rocks,logs,crowns,herbs]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone_material = ShaderMaterial.new()
	stone_material.shader = preload("stone.gdshader")
	stone_material.set_shader_parameter("grain",preload("res://architecture/earth.png"))
	ground_material = stone_material.duplicate()
	ground_material.set_shader_parameter("ground",true)
	wood_material = stone_material.duplicate()
	wood_material.set_shader_parameter("bark",true)
	for batch in [crowns,herbs]:
		var mat = ShaderMaterial.new()
		mat.shader = preload("foliage.gdshader")
		mat.set_shader_parameter("sheet",preload("canopy.jpg") if batch == crowns else preload("undergrowth.jpg"))
		batch.set_material(mat)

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
	display(crowns.commit(),"Canopies")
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

# Four irregular rings form undercut bases, fracture planes and beveled lips.
func rock(center: Vector3, size: Vector3, spin: float = 0, tilt: float = 0):
	var corners: Array[Vector3] = []
	var rotation = Basis(Vector3.UP,spin) * Basis(Vector3.FORWARD,tilt)
	for i in 9:
		var d = radial(i*TAU/9.0+rangef(-.13,.13))
		d /= maxf(absf(d.x),absf(d.z))
		corners.append(d*rangef(.84,1.04))
	var color = ROCK * rangef(.74,1.14)
	var prev: Array[Vector3] = []
	for row in 4:
		var ring: Array[Vector3] = []
		for corner in corners:
			var v: Vector3 = corner * [0.63,1.0,.93,.65][row] * rangef(.88,1.10)
			v.y = [-1.0,-.49,.47,1.0][row] + rangef(-.12,.12)
			ring.append(center + rotation*(size*v))
		for i in ring.size():
			var j = (i+1)%ring.size()
			if row>0:
				tri(rocks,prev[i],prev[j],ring[i],color)
				tri(rocks,ring[i],prev[j],ring[j],color)
			if row==3:
				tri(rocks,ring[i],ring[j],center+rotation*Vector3.UP*size.y*1.04,color)
			if row==0:
				tri(rocks,ring[j],ring[i],center-rotation*Vector3.UP*size.y,color)
		prev = ring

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

func clump(base: Vector3, width: float, depth: float, tint: Color):
	var spin = rangef(0,PI)
	for i in 3:
		var d = radial(spin+i*PI/3)
		foliage(crowns,base,d*width,Vector3.UP*depth+d.cross(Vector3.UP)*width*.19,LEAVES,tint)

func tree(p: Vector2, height: float, fir: bool, solid: bool):
	var foot = land.point(p) - Vector3.UP*.14
	var radius = height*rangef(.022,.038)
	var step = Vector3(rangef(-.055,.055),1,rangef(-.055,.055))*height
	var fork = foot+step*.42+Vector3(.32*sin(p.x*12.7),0,.29*cos(p.y))
	branch(foot,fork,radius*1.25,radius*.75)
	branch(fork,foot+step,radius*.75,.04)
	if solid:
		var shape = CylinderShape3D.new()
		shape.radius = radius
		shape.height = height*.78
		collider(shape,foot+step*.39)
		for n in 5:
			var spread = radial(n*1.257+rangef(-.35,.35))
			branch(foot+Vector3.UP*radius*3,foot+spread*radius*4.3,radius*.72,.055)
	if not solid:
		if fir:
			for i in 5:
				clump(foot+step*(.22+i*.147),height*(.45-.078*i),height*.355,CONIFER*.78)
		else:
			clump(foot+step*.34,height*.73,height*.74,Color(.86,1,.95))
		return
	if fir:
		for layer in 8:
			var anchor = foot+step*(.22+layer*.101)
			var width = height*(.22-layer*.022)
			for i in 5:
				var d = radial(1.257*i+layer*2.35)
				var end = anchor+d*width-Vector3.UP*width*.49
				foliage(crowns,end,d.cross(Vector3.UP)*width*.93,(anchor-end)+Vector3.UP*width*.62,LEAVES,CONIFER*rangef(.58,.93))
				foliage(crowns,end,d*width*.69,Vector3.UP*width*.60,LEAVES,CONIFER*.76)
		clump(foot+step*.89,height*.095,height*.19,CONIFER)
	else:
		var spin = rangef(0,TAU)
		for i in 8:
			var t = .5+i*.059
			var d = radial(spin+i*2.4)
			var tip = foot+step*t+d*(1.17-t)*height*.33
			branch(foot+step*(t-.21),tip,radius*.54,.035)
			clump(tip-Vector3.UP*height*.11,height*rangef(.24,.36),height*.32,Color(.93,1,.91)*rangef(.72,1.0))

func plant(p: Vector2, scale: float, rect: Rect2):
	var base = land.point(p)-Vector3.UP*.04
	var tint = Color(.87,1,.86)*rangef(.68,1.0)
	var spin = rangef(0,PI)
	for i in 3:
		var d = radial(spin+i*PI/3)
		var lean = d.cross(Vector3.UP)*.2
		foliage(herbs,base,d*scale*rect.size.x/rect.size.y,(Vector3.UP+lean)*scale,rect,tint)
