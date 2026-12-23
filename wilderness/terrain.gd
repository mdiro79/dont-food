extends RefCounted

# The river, seep, walking surface and plant roots share one height field.
const SEEP = Vector2(-7.3, -2.6)
const HOLLOW = Vector2(-10, -10)
const SPAWN = Vector2(0, 9)
const RIVER_LEVEL = -1.65
const POOL_LEVEL = 0.02
const WEST = [SPAWN, Vector2(-3,4), Vector2(-5,-1), Vector2(-5,-4.7), Vector2(-8,-5.2), Vector2(-10,-8), HOLLOW]
const EAST = [SPAWN, Vector2(4,3), Vector2(4,1), Vector2(8,0), Vector2(9,-2), Vector2(8,-7), Vector2(5,-13), Vector2(2,-16)]
const OUTLET = [Vector2(-5,-5), Vector2(-3,-10), Vector2(2,-16), Vector2(0,-22), Vector2(-5,-26)]
const CELL = 0.45
const SIZE = 202

var occlusion = PackedFloat32Array()
var noise = FastNoiseLite.new()

func _init():
	occlusion.resize(SIZE*SIZE)
	noise.seed = 318
	noise.frequency = 0.16
	noise.fractal_octaves = 4

func river(x: float) -> float:
	return -29 + 3.2*sin(x*0.18) + 1.7*cos(x*0.29)

func height(p: Vector2) -> float:
	var x = p.x
	var z = p.y
	var dist = absf(z-river(x))
	var slope = 4.65 * smoothstep(-3.8, 11.6, z)
	slope += .52 * smoothstep(5, 9.5, z)
	# Leave a saddle to the southwest so the shelter looks out over the canopy.
	var saddle = smoothstep(4,14,-x)*smoothstep(-2,9,z)
	slope *= 1.0-.98*saddle
	var hill = (smoothstep(13, 30, absf(x)) * 9 + smoothstep(12, 27, z) * 7)*(1.0-.94*saddle)
	hill += 11 * smoothstep(1, 21, river(x)-z)
	var rough = noise.get_noise_2d(x,z)
	var base = slope + hill + rough * (0.32 + hill*0.47) + 0.07*sin(2.4*x+z)
	base += 1.9 * exp(-Vector2(x-0.8,z+4.0).length_squared()/15.0)
	base += 1.7 * exp(-Vector2(x-10,z+16).length_squared()/30.0)
	base = lerpf(base,0.12+0.07*rough,1.0-smoothstep(3,6,p.distance_to(HOLLOW)))
	var radius = (p-SEEP).length() + 0.4*rough
	base = lerpf(base,-0.26+radius*0.075,1.0-smoothstep(0.75,2.05,radius))
	var bank = -2.45 + 1.15*smoothstep(1.0,4.0,dist+rough)
	return lerpf(bank,base,smoothstep(3.0,9.5,dist))

func point(p: Vector2) -> Vector3:
	return Vector3(p.x,height(p),p.y)

func distance_to_route(p: Vector2) -> float:
	var d = INF
	for path in [WEST,EAST,OUTLET]:
		for i in range(1,path.size()):
			var closest = Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i])
			d = minf(d,p.distance_squared_to(closest))
	return sqrt(d)

func shade(p: Vector2, radius: float):
	var origin = Vector2i(p/CELL) + Vector2i(100,125)
	var steps = ceili(radius/CELL)
	for row in range(maxi(0,origin.y-steps),mini(SIZE,origin.y+steps+1)):
		for col in range(maxi(0,origin.x-steps),mini(SIZE,origin.x+steps+1)):
			var distance = p.distance_to(Vector2(col-100,row-125)*CELL)
			var index = row*SIZE+col
			occlusion[index] = maxf(occlusion[index],1.0-smoothstep(radius*.31,radius,distance))

func surface(material: Material) -> ArrayMesh:
	var vertices = PackedVector3Array()
	var colors = PackedColorArray()
	var indices = PackedInt32Array()
	for row in SIZE:
		for col in SIZE:
			var p = Vector2(col-100,row-125)*CELL
			var h = height(p)
			var n = noise.get_noise_2d(p.x*1.9,p.y*1.9)
			var dirt = 1.0-smoothstep(0.65,2.1,distance_to_route(p)+n*0.65)
			var cover = 1.0-smoothstep(2.5,4.8,p.distance_to(HOLLOW))
			dirt = maxf(dirt,cover)
			vertices.append(Vector3(p.x,h,p.y))
			colors.append(Color(dirt,cover,clampf(0.5+n,0,1),1.0-occlusion[row*SIZE+col]*.58))
			if col>0 and row>0:
				var k = row*SIZE+col
				indices.append_array(PackedInt32Array([k-SIZE-1,k-SIZE,k,k-SIZE-1,k,k-1]))
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface_tool = SurfaceTool.new()
	surface_tool.create_from_arrays(arrays)
	surface_tool.generate_normals()
	surface_tool.set_material(material)
	return surface_tool.commit()
