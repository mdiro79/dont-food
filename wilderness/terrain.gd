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
const RIDGE = [SPAWN, Vector2(-4,12), Vector2(-10,14), Vector2(-18,15), Vector2(-24,11), Vector2(-29,4), Vector2(-32,-5)]
const WEST_BANK = [Vector2(-32,-5), Vector2(-34,-12), Vector2(-39,-16), Vector2(-43,-18), Vector2(-48,-20)]
const MEADOW = [Vector2(5,-13), Vector2(11,-15), Vector2(17,-14), Vector2(23,-11), Vector2(29,-9), Vector2(36,-10), Vector2(41,-15)]
const EAST_BANK = [Vector2(41,-15), Vector2(45,-18), Vector2(49,-22), Vector2(54,-24)]
const MEADOW_CENTER = Vector2(29,-8)
const ROUTES = [WEST,EAST,OUTLET,RIDGE,WEST_BANK,MEADOW,EAST_BANK]
const GRID_ORIGIN = Vector2i(190,168)
const CELL = 0.45
const COLUMNS = 381
const ROWS = 283

var occlusion = PackedFloat32Array()
var noise = FastNoiseLite.new()

func _init():
	occlusion.resize(COLUMNS*ROWS)
	noise.seed = 318
	noise.frequency = 0.16
	noise.fractal_octaves = 4

func river(x: float) -> float:
	var local = -29 + 3.2*sin(x*0.18) + 1.7*cos(x*0.29)
	var bend = -35 + 5.2*sin(x*.13)
	return lerpf(local,bend,smoothstep(14,32,absf(x)))

func channel_width(x: float) -> float:
	return lerpf(3.0,6.6,smoothstep(14,39,absf(x)))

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
	var meadow = 1.0-smoothstep(5.5,13.3,p.distance_to(MEADOW_CENTER))
	base = lerpf(base,2.1+rough*.25,meadow)
	var terrace = smoothstep(13,23,-x)*(1.0-smoothstep(42,55,-x))
	var terrace_height = 3.8+1.25*sin(z*.14)+rough*.73
	var bank_trail = 1.0-smoothstep(1.0,5.0,path_distance_squared(p,WEST_BANK))
	base = lerpf(base,terrace_height,maxf(terrace*.84,bank_trail))
	var ridge_cut = smoothstep(14,23,x)*(1.0-smoothstep(3,10,absf(z+14)))
	base = lerpf(base,1.8+rough*.31,ridge_cut*.86)
	var east_trail = 1.0-smoothstep(1.0,6.25,path_distance_squared(p,EAST_BANK))
	var east_terrace = lerpf(3.2,1.35,smoothstep(41,54,x))+rough*.33
	base = lerpf(base,east_terrace,east_trail)
	var width = channel_width(x)
	var outer_bank = smoothstep(18,30,absf(x))*(1.0-smoothstep(width+7, width+13,dist))
	var graded_bank = 2.3 + .24*dist + rough*.45
	base = lerpf(base,minf(base,graded_bank),outer_bank)
	var bank = -2.45 + 1.15*smoothstep(width-2.0,width+1.0,dist+rough)
	return lerpf(bank,base,smoothstep(width,width+6.5,dist))

func point(p: Vector2) -> Vector3:
	return Vector3(p.x,height(p),p.y)

func path_distance_squared(p: Vector2, path: Array) -> float:
	var distance = INF
	for i in range(1,path.size()):
		var closest = Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i])
		distance = minf(distance,p.distance_squared_to(closest))
	return distance

func distance_to_route(p: Vector2) -> float:
	var distance = INF
	for path in ROUTES:
		distance = minf(distance,path_distance_squared(p,path))
	return sqrt(distance)

func shade(p: Vector2, radius: float):
	var origin = Vector2i((p/CELL).floor()) + GRID_ORIGIN
	var steps = ceili(radius/CELL)
	for row in range(maxi(0,origin.y-steps),mini(ROWS,origin.y+steps+1)):
		for col in range(maxi(0,origin.x-steps),mini(COLUMNS,origin.x+steps+1)):
			var distance = p.distance_to(Vector2(Vector2i(col,row)-GRID_ORIGIN)*CELL)
			var index = row*COLUMNS+col
			occlusion[index] = maxf(occlusion[index],1.0-smoothstep(radius*.31,radius,distance))

func surface(material: Material) -> ArrayMesh:
	var vertices = PackedVector3Array()
	var colors = PackedColorArray()
	var indices = PackedInt32Array()
	for row in ROWS:
		for col in COLUMNS:
			var p = Vector2(Vector2i(col,row)-GRID_ORIGIN)*CELL
			var h = height(p)
			var n = noise.get_noise_2d(p.x*1.9,p.y*1.9)
			var dirt = 1.0-smoothstep(0.65,2.1,distance_to_route(p)+n*0.65)
			var cover = 1.0-smoothstep(2.5,4.8,p.distance_to(HOLLOW))
			dirt = maxf(dirt,cover)
			vertices.append(Vector3(p.x,h,p.y))
			colors.append(Color(dirt,cover,clampf(0.5+n,0,1),1.0-occlusion[row*COLUMNS+col]*.58))
			if col>0 and row>0:
				var k = row*COLUMNS+col
				indices.append_array(PackedInt32Array([k-COLUMNS-1,k-COLUMNS,k,k-COLUMNS-1,k,k-1]))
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
