extends Node3D
# All positions in the town grid are metres. Positive Z faces the south gate.
const NAMES=["Market","Forge","Joiner","Kiln","Warehouse","Tavern","Home","Library","Town Hall","Chapel","Stable","Castle"]
const PLOTS=[Vector3(15,.084,-7),Vector3(-65,.084,-9),Vector3(65,.084,-9),Vector3(-65,.084,50),Vector3(65,.084,50)]
const NORTH=-165
const Details=preload("res://world/details.gd")
const Courses=preload("res://world/walls/courses.gd")
var sites={}
var towns={}
var regions={}
var mats={}
var grid=AStarGrid2D.new()
var lamps=[]
var rotor
var residents=[]
var wildlife=[]
var flag
var water
var gate_closed=false
var gate
var sun
var stars
var rain
var env
var moon
var falls
var breeze
var weather_audio
var celestial
var wall="81776d"
var slate="353649"
var timber="654431"

func material(col):
	if mats.has(col):return mats[col]
	if col in ["366480","6594a8"]:
		var ripples=ShaderMaterial.new()
		ripples.shader=preload("res://world/water.gdshader")
		mats[col]=ripples
		return ripples
	if col=="63734d":
		var grass=ShaderMaterial.new()
		grass.shader=preload("res://world/meadow.gdshader")
		grass.set_shader_parameter("dirt",preload("res://architecture/earth.png"))
		mats[col]=grass
		return grass
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(col)
	if col in [wall,"958779","685e59","948777"]:
		m.albedo_texture=preload("res://architecture/stone.png")
	elif col=="ac9a84":
		m.albedo_texture=preload("res://world/setts.jpg")
	if m.albedo_texture:
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*.26
	if col=="ffbf67":
		m.emission_enabled=true
		m.emission=Color("b06320")*.62
	mats[col]=m
	return m

func shape(parent,pos,size,col,solid=false,sides=0,taper=1.):
	var item=MeshInstance3D.new()
	var mesh
	if sides:
		mesh=CylinderMesh.new()
		mesh.radial_segments=sides
		mesh.rings=1
		mesh.height=1
		mesh.bottom_radius=.5
		mesh.top_radius=.5*taper
	else:mesh=BoxMesh.new()
	item.mesh=mesh
	item.material_override=material(col)
	item.scale=size
	item.position=pos
	parent.add_child(item)
	if solid:
		var b=StaticBody3D.new()
		parent.add_child(b)
		b.position=pos
		var c=CollisionShape3D.new()
		c.shape=BoxShape3D.new()
		c.shape.size=size
		b.add_child(c)
	return item

func label_at(parent,pos,title):
	var l=Label3D.new()
	parent.add_child(l)
	l.position=pos
	l.text=title
	l.modulate=Color("ffe2aa")
	l.font_size=56
	l.visibility_range_end=32
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	return l

func node(parent,pos):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=pos
	return n

func road_at(x,z,w,d):
	shape(self,Vector3(x,-.025,z),Vector3(w,.06,d),"ac9a84")

func floor_rect(x1,z1,x2,z2):
	if x2>x1 and z2>z1:shape(self,Vector3((x1+x2)*.5,-.51,(z1+z2)*.5),Vector3(x2-x1,1,z2-z1),"63734d",true)

func terrain():
	# Split around the excavatable lots, existing lane floor and river.
	var holes=[Rect2(-5,-37,10,54),Rect2(-500,-173,1000,16)]
	for p in PLOTS:holes.append(Rect2(p.x-10,p.z-10,20,20))
	var edges=[-500.,500.]
	for h in holes:edges.append_array([h.position.y,h.end.y])
	edges.sort()
	holes.sort_custom(func(a,b):return a.position.x<b.position.x)
	for i in edges.size()-1:
		var z=edges[i]
		var x=-500.
		for h in holes:
			if z>=h.position.y and z<h.end.y:
				floor_rect(x,z,h.position.x,edges[i+1])
				x=h.end.x
		floor_rect(x,z,500,edges[i+1])
	for sign in [-1,1]:
		shape(self,Vector3(sign*500,2,0),Vector3(1,6,1000),wall,true)
		shape(self,Vector3(0,2,sign*500),Vector3(1000,6,1),wall,true)
		shape(self,Vector3(sign*150,3,0),Vector3(2,6,300),wall,true)
		for a in [-1,1]:
			shape(self,Vector3(a*77,3,sign*150),Vector3(146,6,2),wall,true)
			shape(self,Vector3(a*5,4,sign*150),Vector3(3,8,4),wall,true,8)
			shape(self,Vector3(a*5,10,sign*150),Vector3(4,4,5),slate,false,8,.01)
		for edge in [-1,1]:
			shape(self,Vector3(sign*252,.46,NORTH+edge*8),Vector3(496,1,.6),wall,true)
		for i in 17:
			shape(self,Vector3(sign*4,.96,NORTH+i-8),Vector3(.62,.19,.975),"958779")
			if i%8==0:
				shape(self,Vector3(sign*4,.66,NORTH+i-8),Vector3(.86,1.5,.86),wall,true)
				Details.add(self,"lamp",Vector3(sign*4,1.4,NORTH+i-8))
				lamps.append(shape(self,Vector3(sign*4,4.75,NORTH+i-8),Vector3(.45,.65,.45),"ffbf67",false,6,.75))
		Courses.dress(self,16,.91,Vector3(sign*3.799,.46,NORTH),-sign*PI*.5)
		shape(self,Vector3(sign*4,.43,NORTH),Vector3(.4,.96,16),wall,true)
	water=shape(self,Vector3(0,-.52,NORTH),Vector3(1000,.2,16),"366480")
	shape(self,Vector3(0,-.3,NORTH),Vector3(8,.6,16),wall,true)
	gate=node(self,Vector3(0,0,-150))
	shape(gate,Vector3(0,1.8,0),Vector3(8,3.6,.5),timber,true)
	gate.position.y=5
	road_at(0,-96,6,120)
	road_at(0,84,6,134)
	road_at(0,-55,170,11)
	road_at(0,27,170,6)
	road_at(0,-108,170,6)
	for x in [-82,-50,50,82]:road_at(x,-11,5,198)
	for z in [-9,50]:
		for side in [-1,1]:road_at(side*52,z,6,4)
	shape(self,Vector3(0,-.021,-55),Vector3(34,.06,24),"ac9a84")
	shape(self,Vector3(0,.35,-55),Vector3(5,.72,5),wall,true,16)
	shape(self,Vector3(0,.73,-55),Vector3(4.6,.08,4.6),"366480",false,16)
	shape(self,Vector3(0,1.8,-55),Vector3(.8,2.4,.8),wall,true,8)
	Details.add(self,"fountain",Vector3(0,0,-55))
	for tier in [[1.82,1.47,1.07],[2.76,.92,.94]]:
		shape(self,Vector3(0,tier[0],-55),Vector3(tier[1]*2,.064,tier[1]*2),"366480",false,24)
		for k in 16:
			var v=Vector3(sin(k*PI/8),0,cos(k*PI/8))
			shape(self,v*(tier[1]+.025)+Vector3(0,tier[0]-tier[2]*.5,-55),Vector3(.054,tier[2]+.03,.054),"366480",false,6,.52)
	for x in [-46,46,-18,18]:
		for z in [-49,-61,24,30]:
			shape(self,Vector3(x,1.6,z),Vector3(.14,3.2,.14),slate)
			Details.add(self,"lamp",Vector3(x,0,z))
			lamps.append(shape(self,Vector3(x,3.35,z),Vector3(.45,.65,.45),"ffbf67",false,6,.75))
	for p in PLOTS:
		for sign in [-1,1]:
			Courses.dress(self,20,1.28,p+Vector3(0,.64,sign*10.),PI if sign>0 else 0.)
			shape(self,p+Vector3(0,.64,sign*10.15),Vector3(20,1.28,.25),wall,p!=PLOTS[0])
		Courses.dress(self,20,1.28,p+Vector3(10,.64,0),-PI*.5)
		shape(self,p+Vector3(10.15,.64,0),Vector3(.25,1.28,20),wall,p!=PLOTS[0])
	sites["Site desk"]=Vector3(5.9,0,-4)
	shape(self,sites["Site desk"]+Vector3.UP*.43,Vector3(.7,.86,1.4),timber,true)
	shape(self,sites["Site desk"]+Vector3.UP*.91,Vector3(.52,.09,.63),"d6ab72")
	label_at(self,sites["Site desk"]+Vector3.UP*1.6,"FIELD NOTES")
	grid.region=Rect2i(-100,-200,201,300)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	towns["North gate"]=Vector3(0,0,-147)
	towns["Mill"]=Vector3(13,0,-193)
	for x in [-100,3]:
		grid.fill_solid_region(Rect2i(x,-174,98,26),true)
	grid.fill_solid_region(Rect2i(-100,-200,201,7),true)
	# Leave the plaza and northern roads available. Couriers cannot cross the lower rooftops.
	grid.fill_solid_region(Rect2i(-100,-36,201,136),true)
	grid.fill_solid_region(Rect2i(-3,-58,7,7),true)
	for i in NAMES.size():
		var x=[-38,-24,-10,10,24,38][i%6]
		house(NAMES[i],Vector3(x,0,-69 if i<6 else -41),1 if i<6 else -1,i)
	for x in [-49,49]:
		for z in [-19,4,45,73]:
			for k in 3:
				var p=Vector3(x*.68,0,z+k*7)
				shape(self,p+Vector3.UP*4,Vector3(9,8,6.85),wall,true)
				shape(self,p+Vector3.UP*9,Vector3(10,2,7),slate,false,4,.65)
				for y in [2,5]:
					for a in [-1,1]:shape(self,p+Vector3(-sign(x)*4.52,y,a*1.6),Vector3(.08,1.5,.9),"ffbf67")
	outskirts()

func house(title,p,side,i):
	var h=node(self,p)
	if side<0:h.rotation.y=PI
	var c=[wall,"958779","685e59","948777"][i%4]
	var ht=7.6 if i in [7,9,11] else 5.3
	Details.add(h,"shop",Vector3.ZERO,ht)
	Courses.dress(h,12,ht,Vector3(0,ht*.5,-5.181),PI)
	Courses.dress(h,12,ht,Vector3(0,ht*.5,-4.819))
	Courses.dress(h,2.6,ht-3,Vector3(0,(ht+3)*.5,5.181))
	shape(h,Vector3(0,2.65,4.48),Vector3(.35,.47,.35),"ffbf67",false,6,1.25)
	shape(h,Vector3(0,ht/2,-5),Vector3(12,ht,.36),c,true)
	for a in [-1,1]:
		Courses.dress(h,4.7,ht,Vector3(a*3.65,ht*.5,5.181))
		Courses.dress(h,4.7,ht,Vector3(a*3.65,ht*.5,4.819),PI)
		Courses.dress(h,10,ht,Vector3(a*6.001,ht*.5,0),a*PI*.5)
		Courses.dress(h,10,ht,Vector3(a*5.639,ht*.5,0),-a*PI*.5)
		if ht>6:shape(h,Vector3(a*3.65,5.06,5.31),Vector3(1.28,1.84,.13),"ffbf67")
		shape(h,Vector3(a*5.82,ht/2,0),Vector3(.36,ht,10),c,true)
		shape(h,Vector3(a*3.65,ht/2,5),Vector3(4.7,ht,.36),c,true)
		shape(h,Vector3(a*3.65,2.1,5.27),Vector3(1.38,1.95,.13),slate)
		for b in [-1,1]:shape(h,Vector3(a*3.65+b*.29,2.1,5.36),Vector3(.48,1.67,.08),"ffbf67")
		for x in [1.32,5.88]:shape(h,Vector3(a*x,ht/2,5.25),Vector3(.23,ht,.32),timber)
		shape(h,Vector3(a*3.12,ht+1.12,0),Vector3(7.1,.4,11.7),slate).rotation.z=-a*.37
	shape(h,Vector3(0,(ht+3)/2,5),Vector3(2.6,ht-3,.36),c,true)
	shape(h,Vector3(0,ht,0),Vector3(12,.32,10),timber,true)
	shape(h,Vector3(0,4.1,5.55),Vector3(5,.85,.25),timber)
	var plaque=label_at(h,Vector3(0,4.1,5.74),title.to_upper())
	plaque.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	plaque.font_size=84
	for edge in [-1,1]:
		Details.add(h,"planter",Vector3(edge*1.96,0,5.81))
		Details.add(h,"barrel",Vector3(edge*5.09,0,5.71))
	for x in [-4,4]:
		for y in [1.,1.5,2.]:
			shape(h,Vector3(x,y,-3),Vector3(2,.18,1),timber)
			for k in 4:shape(h,Vector3(x-.75+k*.46,y+.25,-3),Vector3(.33,.31,.52),[slate,timber,"aa8453"][k%3])
	shape(h,Vector3(0,.5,-1),Vector3(3.2,1,1),timber,true)
	shape(h,Vector3(0,1.07,-1),Vector3(.85,.14,.56),"d6ab72")
	if i in [1,3]:shape(h,Vector3(-4,1.4,1),Vector3(2,2.8,2),wall,true,8,.65)
	if i in [9,11]:
		for x in [-5,5]:
			shape(h,Vector3(x,5,-4),Vector3(3,10,3),wall,true,8)
			shape(h,Vector3(x,12,-4),Vector3(4,5,4),slate,false,8,.01)
	sites[title]=p+Vector3(0,0,side)
	towns[title]=p+Vector3(0,0,side*7)
	grid.fill_solid_region(Rect2i(int(p.x)-6,int(p.z)-6,13,13),true)
	# The centre cell is the door. Work and rest take place inside.
	for step in range(2,7):grid.set_point_solid(Vector2i(p.x,p.z+side*step),false)
	for step in [2,3]:
		for offset in range(-2,3):grid.set_point_solid(Vector2i(p.x+offset,p.z+side*step),false)

func outskirts():
	for i in 40:
		var side=1 if i%2 else -1
		Details.add(self,"meadow",Vector3(side*(4.7+sin(i)*1.3),0,-174-i*.77)).rotation.y=i*.945
		if i%4==0:
			shape(self,Vector3(5.2,.56,-175-i*.57),Vector3(.23,1.25,.25),timber)
			for y in [.48,.93]:shape(self,Vector3(5.2,y,-176.14-i*.57),Vector3(.16,.18,2.29),timber)
	var mountains=Details.add(self,"ridge",Vector3(0,0,-348))
	mountains.visibility_range_end=0
	for k in 110:
		var p=Vector3(-94+k*1.75,0,-252+sin(k*.94)*6)
		if abs(p.x)<5 or p.x>44:continue
		var fir=Details.add(self,"fir",p)
		fir.scale*=1.33+.36*sin(k*2.15)
		fir.rotation.y=k
	for i in 18:
		var p=Vector3(-32+i*3.1,0,-228.7)
		var rock=shape(self,p,Vector3(4.2,2.3+sin(i)*1.6,4.5),wall,false,7,.5)
		rock.rotation.y=i
	for x in [9.5,16.3]:
		Details.add(self,"barrel",Vector3(x,0,-195.3))
		Details.add(self,"planter",Vector3(x+.65,0,-195.1))
	var mill=Vector3(13,0,-198)
	house_remote("Mill",mill)
	shape(self,mill+Vector3.UP*4,Vector3(7,8,7),wall,true,10,.64)
	Details.add(self,"mill",mill)
	rotor=node(self,mill+Vector3(0,5,3.9))
	for i in 4:
		var blade=node(rotor,Vector3.ZERO)
		blade.rotation.z=i*PI/2
		Details.add(blade,"sail")
	for k in 10:shape(self,Vector3(25+k*1.6,.28,-201),Vector3(.9,.6,23),"c69a48")
	for i in 12:
		var tree=Details.add(self,"fir",Vector3(-10-i*.94,0,-184-i*1.21))
		tree.scale*=1.+.21*sin(i)
	var hut=Vector3(-24,0,-207)
	house_remote("Cabin",hut)
	Details.add(self,"cabin",hut)
	for i in 52:
		var p=Vector3(-49+(i%7)*3.1,0,-172-floori(i/7.)*3.45)
		if i>=30:p=Vector3(46+(i%6)*3.7,0,-181-floori(i/6.)*4.2)
		Details.add(self,"fir",p).rotation.y=i*1.37
		shape(self,p+Vector3.UP*1.55,Vector3(.52,3.1,.52),timber,true,7)
	shape(self,hut+Vector3.UP*2,Vector3(7,4,7),timber,true)
	shape(self,hut+Vector3.UP*5,Vector3(10,3,10),slate,false,4,.1)
	for i in 15:
		var grave=Vector3(-39+i%5*2,0,-227+int(i/5)*3)
		shape(self,grave+Vector3.UP*.7,Vector3(.9,1.4,.28),wall,true)
	for i in 6:
		shape(self,Vector3(61+i*3,4,-267),Vector3(4,9+i%2,5),wall,true,7,.65)
	falls=shape(self,Vector3(69,4,-264),Vector3(7,8,.35),"6594a8")
	shape(self,Vector3(68,.015,-240),Vector3(42,.06,58),"366480",false,32)
	house_remote("Mine",Vector3(0,0,-280))
	for i in 14:
		var a=i*TAU/14
		if i==0:continue
		shape(self,Vector3(sin(a)*17,5,-295+cos(a)*17),Vector3(11,14+i%3*3,11),wall,true,7,.42)
	shape(self,Vector3(0,7,-292),Vector3(26,3,27),wall,true)
	for i in 8:
		var animal=node(self,Vector3(0,0,-210))
		shape(animal,Vector3(0,.76,0),Vector3(.51,.57,1.18),"886649")
		shape(animal,Vector3(0,1.17,-.55),Vector3(.35,.47,.45),"886649")
		for a in [-1,1]:
			for b in [-1,1]:shape(animal,Vector3(.19*a,.33,.41*b),Vector3(.11,.68,.12),timber)
		wildlife.append(animal)

func house_remote(title,p):
	sites[title]=p+Vector3(0,0,4)
	label_at(self,p+Vector3(0,2.15,4),title.to_upper())

func stream(pos):
	var key=Vector2i(floori(pos.x/100),floori(pos.z/100))
	for old in regions.keys():
		if (old-key).abs().x>1 or (old-key).abs().y>1:
			regions[old].queue_free()
			regions.erase(old)
	for x in range(key.x-1,key.x+2):
		for z in range(key.y-1,key.y+2):
			var id=Vector2i(x,z)
			if regions.has(id) or x< -5 or x>4 or z< -5 or z>4:continue
			var patch=node(self,Vector3(x*100,0,z*100))
			regions[id]=patch
			var rng=RandomNumberGenerator.new()
			rng.seed=451+101*x+z
			for i in 53:
				var offset=Vector3(rng.randf_range(0,100),0,rng.randf_range(0,100))
				var p=patch.position+offset
				if max(abs(p.x),abs(p.z))<154 or abs(p.z-NORTH)<11 or abs(p.x)<5:continue
				if p.z< -178 and p.z> -320 and p.x> -45 and p.x<94:continue
				if i%13==0:
					shape(patch,offset,Vector3(15, rng.randf_range(8,27),16),wall,true,7,.2)
				else:
					shape(patch,offset+Vector3.UP*1.7,Vector3(.48,3.4,.48),timber,true,6)
					Details.add(patch,"fir",offset).rotation.y=p.x

func atmosphere():
	flag=node(self,Vector3(4,8,-150))
	for j in 9:
		shape(flag,Vector3(.28*j,-.45,0),Vector3(.32,.96,.04),"862f37" if j!=4 else "dfb771")
	celestial=node(self,Vector3.ZERO)
	stars=MultiMeshInstance3D.new()
	celestial.add_child(stars)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var speck=BoxMesh.new()
	speck.size=Vector3.ONE*.15
	var glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.disable_fog=true
	speck.material=glow
	mm.mesh=speck
	mm.instance_count=300
	var rng=RandomNumberGenerator.new()
	rng.seed=739
	for i in mm.instance_count:
		var ray=Vector3(rng.randf_range(-1,1),rng.randf_range(.04,1),rng.randf_range(-1,1)).normalized()
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,ray*135))
	stars.multimesh=mm
	moon=shape(celestial,Vector3.ZERO,Vector3(5,5,5),"ffbf67",false,24)
	moon.mesh=SphereMesh.new()
	moon.material_override=glow
	breeze=wind_loop(1)
	weather_audio=wind_loop(2)

func wind_loop(seed_value):
	var sound=AudioStreamPlayer.new()
	var wav=AudioStreamWAV.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	wav.mix_rate=16000
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes=PackedByteArray()
	bytes.resize(64000)
	var sample=0.
	for i in 32000:
		sample=lerpf(sample,rng.randf_range(-1,1),.065 if seed_value==1 else .65)
		bytes.encode_s16(i*2,int(sample*23000*minf(1,min(i,31999-i)*.01)))
	wav.data=bytes
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=32000
	sound.stream=wav
	sound.volume_db=-38
	add_child(sound)
	if DisplayServer.get_name()!="headless":sound.play()
	return sound

func sky_motion(pos,phase,angle,light,weather,inside):
	var wind=2.8 if weather=="Storm" else 1.
	celestial.position=pos
	celestial.visible=light<.29 and weather in ["Clear","Fog"]
	moon.position=Vector3(sin(angle)*120,cos(angle)*83,-60)
	for j in flag.get_child_count():
		flag.get_child(j).position.z=j*.052*sin(phase*wind*3-j*.5)
	falls.position.z=-264+.08*sin(phase*6)
	water.position.y=-.52+.04*sin(phase)
	breeze.volume_db=(-39 if inside else -24)+wind*2+sin(phase*.77)*2
	weather_audio.volume_db=-39 if inside else (-27 if weather in ["Rain","Storm"] else clampf(-16.-pos.distance_to(falls.position),-70,-16))

func _exit_tree():
	for audio in [breeze,weather_audio]:
		if is_instance_valid(audio):audio.stop()
