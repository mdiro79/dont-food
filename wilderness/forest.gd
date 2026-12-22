extends "geometry.gd"

func build():
	shelter()
	outcrop(-1,-3,1.9,1.86,1.8,.3,.22)
	outcrop(-.4,-5,2.4,1.55,2.5,-.4,-.17)
	outcrop(4.2,-2.5,1.13,1.57,1.48,-.43,.34)
	outcrop(5.65,-2.35,.8,1.24,1.63,-.43,.35)
	outcrop(-9.63,-2.2,1.23,.84,1.1,.25)
	outcrop(-11.4,-2.65,1.47,1.06,1.44)
	outcrop(-13.2,-1.7,1.77,1.68,1.83)
	rock(Vector3(-8.57,.96,-2.64),Vector3(.51,1.07,.7))
	for i in 12:
		var angle = rangef(-1.6,3.8)
		var p = Terrain.SEEP+Vector2(cos(angle),sin(angle))*rangef(1.42,1.76)
		outcrop(p.x,p.y,.41,rangef(.11,.35),.29,angle)
		plant(p,.63,REED)
	fallen_tree()
	for side in [-1,1]:
		for i in 19:
			var z = 22-i*3.1
			var x: float = side*rangef(16,19)
			if absf(z-land.river(x))<3:
				continue
			outcrop(x,z,rangef(2,3.5),rangef(2,5),rangef(2.4,3.4),rangef(-.22,.22))
	for i in 23:
		var x = rangef(-16,16)
		outcrop(x,rangef(18,21),3.0,rangef(1.7,4.2),2.3)
		outcrop(x,land.river(x)-rangef(6,10),3.8,rangef(2,5),3.5)
	for i in 50:
		var x = rangef(-16,16)
		var z = land.river(x)+rangef(-2.2,2.2)
		outcrop(x,z,rangef(.15,.83),rangef(.26,.65),rangef(.25,.68),rangef(0,PI))
	for i in 83:
		var p = Vector2(rangef(-15,15),rangef(-24,17))
		if open_ground(p,3.4):
			outcrop(p.x,p.y,rangef(.5,1.85),rangef(.4,1.92),rangef(.5,1.42),rangef(0,PI),rangef(-.42,.42))
	woodland()
	rock(Vector3(-8.57,1.99,-2.61),Vector3(.68,.23,.7))
	for i in 12:
		var x = rangef(-14,-6)
		rock(Vector3(x,rangef(3.82,4.14),-6.64),Vector3(rangef(.54,1.49),rangef(.42,.93),.87),.12,rangef(-.19,.21))
	finish()

func shelter():
	# An open front on the south looks back over the low ground.
	for i in 4:
		var y = .4+i*1.1
		rock(Vector3(-10,y,-13.8),Vector3(5,.98,1.67))
		for x in [-14.45,-5.55]:
			rock(Vector3(x,y,-9.6),Vector3(1.4,.91,3.56),rangef(-.15,.15))
	rock(Vector3(-10,4.78,-10.65),Vector3(5.7,1.08,4.9),.02,.04)
	rock(Vector3(-10.4,4.1,-7.12),Vector3(4.34,.66,1.51),-.03,-.05)
	for i in 9:
		outcrop(rangef(-15,-6),rangef(-17,-15),2.64,rangef(3.1,5.75),3.18)
	for i in 18:
		var x = -10 + (1 if i%2 else -1)*rangef(2.7,3.95)
		outcrop(x,rangef(-12,-6),.54,rangef(.26,.86),.74,rangef(0,PI))

func fallen_tree():
	var a = land.point(Vector2(6.6,1.56))+Vector3.UP*.43
	var b = land.point(Vector2(13,3.8))+Vector3.UP*.61
	branch(a,b,.33,.51)
	var axis = (b-a).normalized()
	var trunk = CylinderShape3D.new()
	trunk.radius = .43
	trunk.height = a.distance_to(b)
	collider(trunk,(a+b)*.5)
	solids.get_child(-1).quaternion = Quaternion(Vector3.UP,axis)
	for i in 13:
		var ray = Vector3.UP.rotated(axis,i*TAU/13)
		var elbow = b+ray*rangef(.54,1.22)+axis*.37
		branch(b,elbow,.19,.09)
		branch(elbow,elbow+axis*rangef(.1,1.1)+ray*.38,.09,.014)
	for i in 6:
		var start = a.lerp(b,rangef(.01,.87))
		branch(start,start+Vector3(-.69,.75,rangef(-1,1)),.11,.02)

func open_ground(p: Vector2, width: float) -> bool:
	return land.distance_to_route(p)>width and p.distance_to(Terrain.SPAWN)>6 and p.distance_to(Terrain.HOLLOW)>5 and p.distance_to(Vector2(-10,-1))>4 and p.distance_to(Terrain.SEEP)>2.6

func woodland():
	tree(Vector2(1.3,-1.6),5.9,false,true)
	tree(Vector2(10.3,-4.7),10.4,false,true)
	tree(Vector2(-4.4,-12.5),10.9,true,true)
	tree(Vector2(7.7,-12.5),12.8,true,true)
	for i in 355:
		var p = Vector2(rangef(-40,40),rangef(-51,28))
		var near = absf(p.x)<18 and p.y<19 and p.y>land.river(p.x)-4
		if absf(p.y-land.river(p.x))<3.6 or not open_ground(p,2.75):
			continue
		if near and p.y>1 and absf(p.x)<6:
			continue
		if near and p.y<0 and (absf(p.x)<7 or p.distance_to(Terrain.HOLLOW)<8):
			continue
		var h = rangef(4.5,9.3) if near else rangef(6,14)
		tree(p,h,rng.randf()<.46,near)
	for i in 3900:
		var p = Vector2(rangef(-16,16),rangef(-32,17))
		var edge = land.distance_to_route(p)
		if p.distance_to(Terrain.HOLLOW)<3.6 or p.distance_to(Terrain.SEEP)<1.36:
			continue
		if edge < 1.25:
			continue
		if rng.randf()<.12:
			var radius = rangef(.03,.16)
			rock(land.point(p),Vector3(radius,radius*.48,radius*.77),rangef(0,TAU))
		elif edge>1.3+land.noise.get_noise_2d(p.x,p.y)*.65:
			var kind = rng.randf()
			if absf(p.y-land.river(p.x))<3.35:
				plant(p,rangef(.5,1.2),REED)
			elif kind<.14:
				plant(p,rangef(.26,.63),FERN)
			elif kind<.21 and edge>2:
				plant(p,rangef(.7,1.64),BUSH)
			else:
				plant(p,rangef(.13,.39),GRASS)
	for p in [Vector2(-3.6,5.6), Vector2(4.1,5.6),Vector2(-6,-6),Vector2(-13,-6),Vector2(-7.3,-.6)]:
		plant(p,1.1,FERN)
