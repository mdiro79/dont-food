extends "geometry.gd"

func build():
	# Root fans, storm debris and stone shelves frame the two descent routes.
	specimen(preload("grove/model8.glb"), Vector2(-2.8, 7.7), 1.25, .6, .12, true)
	specimen(preload("grove/model1.glb"), Vector2(-2.1, 7.5), .21, -.6)
	specimen(preload("grove/model0.glb"), Vector2(2.1, 7.6), .28, .5)
	specimen(preload("grove/model10.glb"), Vector2(3.3, 6.4), .47, -.35)
	specimen(preload("grove/model11.glb"), Vector2(-2, -.8), .78, .35, .23, true)
	specimen(preload("grove/model2.glb"), Vector2(1.25, -1.28), .54, -.4)
	specimen(preload("grove/model4.glb"), Vector2(-6.3, -1.3), .32, .8)
	specimen(preload("grove/model5.glb"), Vector2(-8.8, -3.2), .73, .1)
	specimen(preload("grove/model14.glb"), Vector2(-14, -5), 2.4, .45)
	specimen(preload("grove/model12.glb"), Vector2(6, -4), 1.35, -.2, .12, true)
	specimen(preload("grove/model7.glb"), Vector2(9, -10), 1.55, .4, .12, true)
	specimen(preload("grove/model3.glb"), Vector2(4, -26), .65, .25, .52)
	specimen(preload("grove/model9.glb"), Vector2(-4, -27), .68, -.3)
	for x in [-12, -6, -3, 2, 5, 9]:
		specimen(preload("grove/model6.glb"), Vector2(x, land.river(x)+2.35), .94, x, .22)
	for angle in [.45, 1.8, 3.2, 4.1]:
		specimen(preload("grove/model6.glb"), Terrain.SEEP + Vector2.from_angle(angle)*1.48, .83, angle, .24)
	shelter()
	outcrop(-1,-3,1.6,1.56,1.66,.3,.22)
	outcrop(-.4,-5,2.4,1.55,2.5,-.4,-.17)
	outcrop(4.2,-2.5,1.02,1.24,1.29,-.43,.34)
	outcrop(5.65,-2.35,.8,1.19,1.63,-.43,.35)
	outcrop(-9.63,-2.2,1.23,.25,1.1,.25)
	outcrop(-11.4,-2.65,1.47,.33,1.44)
	outcrop(-13.2,-1.7,1.77,.55,1.83)
	rock(Vector3(-8.96,.79,-2.64),Vector3(.92,.89,1.16))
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
			if (x<0 and z>0) or absf(z-land.river(x))<3:
				continue
			var size = Vector3(rangef(2,3.5),rangef(2,5),rangef(2.4,3.4))
			var turn = rangef(-.22,.22)
			if land.distance_to_route(Vector2(x,z)) > 4.1:
				outcrop(x,z,size.x,size.y,size.z,turn)
	for i in 23:
		var x = rangef(-16,16)
		if x > -6:
			outcrop(x,rangef(18,21),3.0,rangef(1.7,4.2),2.3)
		outcrop(x,land.river(x)-rangef(6,10),3.8,rangef(2,5),3.5)
	for i in 50:
		var x = rangef(-16,16)
		var z = land.river(x)+rangef(-2.2,2.2)
		outcrop(x,z,rangef(.15,.83),rangef(.26,.65),rangef(.25,.68),rangef(0,PI))
	for i in 83:
		var p = Vector2(rangef(-15,15),rangef(-24,17))
		if open_ground(p,3.4) and not (p.x < -5 and p.y > -4):
			outcrop(p.x,p.y,rangef(.5,1.85),rangef(.4,1.92),rangef(.5,1.42),rangef(0,PI),rangef(-.42,.42))
	woodland()
	rock(Vector3(-8.91,1.62,-2.61),Vector3(.96,.35,1.04))
	for i in 12:
		var x = rangef(-14,-6)
		rock(Vector3(x,rangef(3.82,4.14),-6.64),Vector3(rangef(.54,1.49),rangef(.42,.93),.87),.12,rangef(-.19,.21))
	# Low sedimentary ledges frame the spring and break the blocky outer silhouette.
	for i in 5:
		rock(Vector3(-10.2-i*.75,.58+i*.44,-2.62),Vector3(1.34,.47,1.08),.13*i,-.09)
		rock(Vector3(-4.9,1.44+i*.9,-10.65),Vector3(.91,.67,1.54),.17*i,.05)
	for i in 4:
		rock(Vector3(-9.56+i*.89,3.9+i*.42,-7.42),Vector3(1.84,.46,1.61),.23,.09)
	for i in 23:
		var p = Vector2(rangef(-12.9,-7.3),rangef(-10,-5.7))
		if absf(p.x+10)>1.65:
			var size = rangef(.04,.31)
			rock(land.point(p),Vector3(size,size*.68,size*.92),rangef(0,TAU))
	litter()
	for p in [Vector2(-16,14),Vector2(-18,17),Vector2(-11,21),Vector2(-14,19)]:
		tree(p,rangef(6.7,9.2),true,false)
	outer_forest()
	finish()

func outer_forest():
	rng.seed = 63413
	var pine = preload("grove/model13.glb")
	var reeds = preload("grove/model6.glb")
	var ledge = preload("grove/model12.glb")
	var roots = preload("grove/model8.glb")
	var deadwood = preload("grove/model11.glb")
	for p in [Vector2(-22,16),Vector2(-30,9),Vector2(-37,-6),Vector2(-42,-15),Vector2(22,-6),Vector2(35,-17),Vector2(46,-12),Vector2(52,-17)]:
		var height = rangef(7.5,10.5)
		specimen(pine,p,height,rangef(0,TAU),.04)
		var trunk = CylinderShape3D.new()
		trunk.radius = .34
		trunk.height = height*.7
		collider(trunk,land.point(p)+Vector3.UP*trunk.height*.5)
	for p in [Vector2(-25,7),Vector2(-34,-1),Vector2(-41,-13),Vector2(23,-16),Vector2(37,-16),Vector2(48,-14)]:
		specimen(roots,p,rangef(.65,1.25),rangef(0,TAU))
		specimen(deadwood,p+Vector2(-1.5,1.7),rangef(.32,.54),rangef(0,TAU))
	for side in [-1,1]:
		for i in 98:
			var x = side*rangef(19,78)
			var p = Vector2(x,rangef(-65,42))
			if not open_ground(p,3.6) or p.distance_to(Terrain.MEADOW_CENTER)<8.7:
				continue
			if absf(p.y-land.river(x)) > land.channel_width(x)+1.2:
				tree(p,rangef(5,11.5),rng.randf()<.58,absf(x)<62)
		for i in 16:
			var x = side*(22.0+i*2.35)
			var p = Vector2(x,land.river(x)-land.channel_width(x)-5.8)
			outcrop(p.x,p.y,rangef(2.4,4.5),rangef(2.7,5.6),rangef(2,3.6),rangef(-.6,.6))
			if i%3==0:
				specimen(ledge,p+Vector2(0,3.6),rangef(1.2,2.2),rangef(-.7,.7))
			var bank = Vector2(x,land.river(x)+land.channel_width(x)+1.0)
			specimen(reeds,bank,rangef(.55,.93),rangef(0,TAU),.22)
			for j in 4:
				plant(bank+Vector2(rangef(-1,1),rangef(-.5,1.0)),rangef(.35,.8),REED)
	for i in 1250:
		var p = Vector2(rangef(-55,58),rangef(-39,25))
		var edge = land.distance_to_route(p)
		if absf(p.x)<16 or edge<1.12 or absf(p.y-land.river(p.x))<land.channel_width(p.x):
			continue
		var variation = rng.randf()
		var kind = GRASS if variation<.76 else (FERN if variation<.94 else BUSH)
		plant(p,rangef(.26,.64),kind)

func litter():
	var leaves = SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 1240:
		var p = Vector2(rangef(-14,14),rangef(-14,12))
		var border = land.distance_to_route(p)
		if border>2.65 and p.distance_to(Terrain.HOLLOW)>3.7:
			continue
		var start = land.point(p)+Vector3.UP*.029
		var dir = radial(rangef(0,TAU)) * rangef(.065,.20)
		var span = dir.cross(Vector3.UP)*.29
		var mid = start+dir*.46+Vector3.UP*.017
		var color = Color("ac7343").lerp(Color("513628"),rng.randf())
		tri(leaves,start,mid+span,start+dir,color)
		tri(leaves,start,start+dir,mid-span,color*.81)
	leaves.set_material(wood_material)
	display(leaves.commit(),"Leaf litter")

func shelter():
	# An open front on the south looks back over the low ground.
	for i in 4:
		var y = .4+i*1.1
		rock(Vector3(-10,y,-14.5),Vector3(5,.98,1.67))
		for x in [-14.45,-5.55]:
			rock(Vector3(x,y,-9.6),Vector3(1.4,.91,3.56),rangef(-.15,.15))
	rock(Vector3(-10,4.78,-11.15),Vector3(5.4,1.08,4.9),.02,.04)
	rock(Vector3(-10.4,4.1,-7.12),Vector3(4.34,.66,1.51),-.03,-.05)
	# Stagger the fractured ledges above the dry lip.
	for i in 4:
		for j in 3:
			var lip = Vector3(-13.55+i*2.15,4.48+j*.86,-7.2-j*.48)
			rock(lip,Vector3(1.65,.59,1.44),rangef(-.19,.19),rangef(-.2,.2))
	for j in 6:
		rock(Vector3(-5.65,.43+j*1.03,-9.6),Vector3(1.69,.75,2.52),.14,.12)
	for i in 9:
		outcrop(rangef(-15,-6),rangef(-17,-15),2.64,rangef(3.1,5.75),3.18)
	for i in 18:
		var x = -10 + (1 if i%2 else -1)*rangef(2.7,3.95)
		outcrop(x,rangef(-12,-6),.54,rangef(.26,.86),.74,rangef(0,PI))

func fallen_tree():
	var a = land.point(Vector2(5.24,1.36))+Vector3.UP*.55
	var b = land.point(Vector2(10.3,3.0))+Vector3.UP*.07
	var elbow = a.lerp(b,.39)+Vector3(-.06,-.13,.14)
	branch(a,elbow,.32,.41)
	branch(elbow,b,.41,.53)
	rock(a-Vector3.UP*.46,Vector3(.51,.41,.44))
	# Broken sapwood and thin raised strips of bark follow the taper.
	for i in 12:
		var offset = Vector3.UP.rotated((b-a).normalized(),i*TAU/12)
		var start = a+offset*.294
		var middle = elbow+offset*.397
		branch(start,middle,.039,.037)
		branch(middle,b+offset*.5,.037,.057)
		if i%3==0:
			branch(start,start+Vector3(-.24,.07,.07),.077,.018)
	var axis = (b-a).normalized()
	var trunk = CylinderShape3D.new()
	trunk.radius = .43
	trunk.height = a.distance_to(b)
	collider(trunk,(a+b)*.5)
	solids.get_child(-1).quaternion = Quaternion(Vector3.UP,axis)
	for i in 13:
		var ray = Vector3.UP.rotated(axis,i*TAU/13)
		var root_bend = b+ray*rangef(.54,1.22)+axis*.37
		branch(b,root_bend,.19,.09)
		branch(root_bend,root_bend+axis*rangef(.1,1.1)+ray*.38,.09,.014)
	for i in 5:
		var start = a.lerp(b,rangef(.01,.87))
		var direction = Vector3(-.37,rangef(-.2,.73),rangef(-1,1)).normalized()
		var end = start+direction*rangef(.51,.84)
		branch(start,end,.118,.064)
		branch(end,end+direction*.2+Vector3(0,.15,.13),.064,.024)

func open_ground(p: Vector2, width: float) -> bool:
	return land.distance_to_route(p)>width and p.distance_to(Terrain.SPAWN)>6 and p.distance_to(Terrain.HOLLOW)>5 and p.distance_to(Vector2(-10,-1))>4 and p.distance_to(Terrain.SEEP)>2.6

func woodland():
	rng.seed = 8925
	tree(Vector2(1.25,-1.28),4.13,false,true)
	tree(Vector2(10.3,-4.7),10.4,false,true)
	tree(Vector2(-3.1,-17),9.2,true,true)
	tree(Vector2(-13.1,8.7),5.65,true,true)
	tree(Vector2(-7.3,5.5),4.65,false,true)
	tree(Vector2(-16,9.3),6.1,true,true)
	tree(Vector2(7.7,-14.5),9.2,true,true)
	for p in [Vector2(-9.6,8),Vector2(-7,12),Vector2(6.6,-7.2),Vector2(-9,-23),Vector2(0,-24),Vector2(10,-6)]:
		tree(p,rangef(4.3,7.4),rng.randf()<.55,true)
	for i in 355:
		var p = Vector2(rangef(-40,40),rangef(-51,28))
		var near = absf(p.x)<18 and p.y<19 and p.y>land.river(p.x)-4
		if absf(p.y-land.river(p.x))<3.6 or not open_ground(p,2.75):
			continue
		if near and p.y>1 and p.x<10:
			continue
		if near and p.y<0 and (absf(p.x)<7 or p.distance_to(Terrain.HOLLOW)<8):
			continue
		if p.x < -5 and p.y>0 and p.y<24:
			continue
		var h = rangef(4.5,9.3) if near else rangef(6,14)
		tree(p,h,rng.randf()<.46,near)
	for p in [Vector2(2.4,-.48),Vector2(-1,1.0),Vector2(5,-1.32),Vector2(-12,-5.7),Vector2(-7.7,-6.35),Vector2(8.7,2.4)]:
		for i in 6:
			plant(p+Vector2(rangef(-.64,.64),rangef(-.58,.58)),rangef(.47,1.15),BUSH)
	for i in 3900:
		var p = Vector2(rangef(-16,16),rangef(-32,17))
		var edge = land.distance_to_route(p)
		if p.distance_to(Terrain.HOLLOW)<4.0 or p.distance_to(Terrain.SEEP)<1.36:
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
				plant(p,rangef(.16,.42),GRASS)
	for p in [Vector2(-3.6,5.6), Vector2(4.1,5.6),Vector2(-6,-6),Vector2(-13,-6),Vector2(-7.3,-.6)]:
		plant(p,1.1,FERN)
