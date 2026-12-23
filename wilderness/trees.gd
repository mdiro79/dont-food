extends RefCounted

# A small library of 8 m trees. Instances share meshes, including at the tree line.
var library = {}
var rng = RandomNumberGenerator.new()
var timber: SurfaceTool
var leaves: SurfaceTool
var bark: Material
var foliage = ShaderMaterial.new()
var detailed: bool

func _init(wood: Material):
	bark = wood
	foliage.shader = preload("crown.gdshader")
	foliage.set_shader_parameter("leaves", preload("canopy.jpg"))

func mesh(fir: bool, close: bool, variant: int) -> ArrayMesh:
	var key = Vector3i(int(fir),int(close),variant)
	if library.has(key):
		return library[key]
	rng.seed = 1907 + variant * 23 + int(fir)
	detailed = close
	timber = SurfaceTool.new()
	leaves = SurfaceTool.new()
	timber.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	timber.set_material(bark)
	leaves.set_material(foliage)
	var lean = direction(rng.randf()*TAU) * rng.randf_range(.15,.55)
	var trunk = [Vector3.DOWN*.45, Vector3.UP*.15, Vector3.UP*1.1 + lean*.22,
		Vector3.UP*2.7 + lean*.45, Vector3.UP*4.4 + lean, Vector3.UP*5.7 + lean*.8]
	if fir:
		trunk.append(Vector3.UP*7.9 + lean)
	limb(trunk,[.67,.43,.29,.232,.17,.10,.018],12 if close else 6)
	if close:
		for i in 7:
			var d = direction(i*TAU/7 + rng.randf()*.3)
			var span = rng.randf_range(.75,1.48)
			limb([trunk[2]*.74,d*.37+Vector3.UP*.3,d*span*.69,d*span-Vector3.UP*.45],[.16,.22,.115,.023],6)
	if fir:
		spruce(lean)
	else:
		oak(trunk)
	var result = timber.commit()
	leaves.commit(result)
	library[key] = result
	return result

func direction(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

# Carry the previous cross-section along a bent branch so the bark stays continuous.
func limb(path: Array, widths: Array, sides: int):
	var side = Vector3.RIGHT
	var last = []
	var color = Color("594339") * rng.randf_range(.78,1.1)
	for i in path.size():
		var axis: Vector3 = (path[mini(i+1,path.size()-1)] - path[maxi(0,i-1)]).normalized()
		if absf(side.dot(axis)) > .99:
			side = Vector3.FORWARD
		side = side.slide(axis).normalized()
		var ring = []
		for j in sides:
			var normal = side.rotated(axis, j*TAU/sides)
			ring.append([path[i]+normal*widths[i]*(1+.075*sin(j*13.7)),normal])
		if i>0:
			for j in sides:
				var k = (j+1)%sides
				timber.set_color(color*(.88+.12*sin(j*4.71)))
				for v in [last[j],ring[j],last[k],last[k],ring[j],ring[k]]:
					timber.set_normal(v[1])
					timber.add_vertex(v[0])
		last = ring

func oak(trunk: Array):
	var spin = rng.randf()*TAU
	for i in 10:
		var d = direction(spin+i*2.4)
		var rank = i / 5.0
		var fork: Vector3 = trunk[3].lerp(trunk[4], minf(rank*.77,1.))
		var tip = Vector3.UP*(4.04+i*.33)+d*(1.9-.11*i)+trunk[4]*Vector3(.8,0,.8)
		var elbow = fork.lerp(tip,.56)+d*.31-Vector3.UP*.26+d.cross(Vector3.UP)*.24*sin(i*4.74)
		var size = rng.randf_range(.89,1.21)
		if detailed:
			var stem = fork.lerp(elbow,.28)+Vector3.UP*.11
			var crook = elbow.lerp(tip,.59)+d*.16
			limb([fork,stem,elbow,crook,tip],[.151,.123,.085,.054,.022],8)
			var twig = elbow.lerp(tip,.64) + d.cross(Vector3.UP)*.75
			limb([elbow,twig],[.063,.017],5)
			tuft(twig,size*.67)
		tuft(tip,size)

func tuft(center: Vector3, size: float):
	var shade = rng.randf_range(.78,1.08)
	var count = 13 if detailed else 6
	var rows = 7 if detailed else 4
	var last = []
	for row in rows+1:
		var pitch = PI*(float(row)/rows-.5)
		var ring = []
		for j in count:
			var normal = direction((j+.35*(row%2))*TAU/count)*cos(pitch)+Vector3.UP*sin(pitch)
			var offset = normal*Vector3(1,.82,.96)*size
			var radius = 1.0 if row in [0,rows] else rng.randf_range(.83,1.15)
			var point = center+offset*radius
			ring.append([point,normal])
			if detailed and row>0 and row<rows:
				var tangent = normal.cross(Vector3.UP).normalized()
				for n in 4:
					var base = point+tangent*rng.randf_range(-.19,.19)
					var axis = (normal + Vector3.UP*rng.randf_range(-.64,.52)).normalized()
					var width = tangent.rotated(axis,rng.randf()*PI)*size*.064
					var end = base+axis*size*rng.randf_range(.10,.24)
					var mid = base.lerp(end,.52)
					blade(base,mid+width,end,mid-width,normal,shade*rng.randf_range(.84,1.28))
		if row>0:
			for j in count:
				var k = (j+1)%count
				for v in [last[j],ring[j],last[k],last[k],ring[j],ring[k]]:
					leaf_vertex(v[0],v[1],shade,false)
		last = ring

func spruce(lean: Vector3):
	var layers = 15 if detailed else 11
	for tier in layers:
		var t = float(tier)/layers
		var center = Vector3.UP*(2.5+5.68*t)+lean*(.4+.6*t)
		var span = (1.76-1.58*t)*rng.randf_range(.88,1.08)
		var count = 9 if detailed else 7
		for i in count:
			var d = direction(i*TAU/count+tier*2.37+rng.randf()*.13)
			var side = d.cross(Vector3.UP)
			var reach = span*rng.randf_range(.71,1.15)
			var tip = center+d*reach-Vector3.UP*(.36+(.39+.17*sin(i*7.3+tier))*reach)
			var middle = center.lerp(tip,.54)-Vector3.UP*.14
			var width = side*span*.29
			var shade = rng.randf_range(.72,1.08)
			blade(center,middle+width,tip,middle-width,d,shade,true)
			# Narrow hanging sprays break up the contour on each side of the bough.
			var sprays = 8 if detailed else 3
			for j in sprays:
				var f = .18+.71*j/sprays
				var origin = center.lerp(tip,f) - Vector3.UP*.06
				var fan = width*(1.15-f)*(.85 if j%2 else -.85)
				var end = origin+d*span*.24+fan*1.52-Vector3.UP*(.14+.27*abs(sin(i+j*3.51)))
				var bend = origin.lerp(end,.48)-Vector3.UP*.07
				blade(origin,bend+fan*.53,end,bend-fan*.38,d,shade*1.14,true)
	var apex = lean+Vector3.UP*8.46
	for i in 8:
		var d = direction(i*PI/4)
		var spread = d.cross(Vector3.UP)*.085
		var bottom = apex+d*(.18+.09*sin(i*3.4))-Vector3.UP*(.83+.18*cos(i*2.7))
		blade(apex,bottom+spread,bottom-Vector3.UP*.3,bottom-spread,d,.93,true)

func blade(a: Vector3,b: Vector3,c: Vector3,d: Vector3,normal: Vector3,shade: float,fir := false):
	for point in [a,b,c,a,c,d]:
		leaf_vertex(point,normal,shade,fir)

func leaf_vertex(point: Vector3,normal: Vector3,shade: float,fir: bool):
	leaves.set_normal(normal)
	leaves.set_color(Color(shade*.7,float(fir),point.y/9))
	leaves.add_vertex(point)
