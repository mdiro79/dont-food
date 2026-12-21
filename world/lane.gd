extends StaticBody3D

# Batch masonry and metalwork into a single static mesh.
var st = SurfaceTool.new()
var rng = RandomNumberGenerator.new()
var lamps = []
var street: ShaderMaterial
const IRON = "262537"
const TRIM = "726963"
const DARK = "211c26"

func shade(p, n, base):
	var c = base * Color(.54,.65,.87) * (.58+.36*n.y+.09*n.x+.07*n.z)
	c *= .7+.3*clampf(p.y*1.6,0,1)
	for l in lamps:
		var d = l-p
		if l==lamps[0] and n.y>.7 and p.y<.25:
			d.x+=1.85
			d.z+=.43
			d.y*=1.14
		var r = d.length_squared()
		if r<32:
			c += base*Color(1,.62,.27)*(.25+.75*maxf(0,n.dot(d.normalized())))*6.7/(1+r)*pow(1-r/32,2)
	c.a=1
	return c

var finish=0.0

func face(a,b,c,d,col,lit=true):
	var n=(b-a).cross(c-a).normalized()
	var start=vertices
	var bevel = lit and a.distance_to(b)>.12 and a.distance_to(d)>.12
	for p in [a,b,c,d]:
		var corner=vertices-start
		st.set_uv(Vector2(1 if corner in [1,2] else 0,1 if corner>=2 else 0) if bevel else Vector2(.5,.5))
		st.set_uv2(Vector2(finish if lit else 3.0,0))
		st.set_color(shade(p,n,col) if lit else col)
		st.add_vertex(p)
		vertices+=1
	for i in [0,1,2,0,2,3]:
		st.add_index(start+i)

var vertices=0
func box(p,s,color,angle=0.0,axis=Vector3.RIGHT,lit=true):
	var m=Basis(axis,angle).scaled_local(s*.5)
	var pts=[]
	for i in 8:
		pts.append(p+m*Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1))
	var col=Color(color)
	for q in [[0,2,3,1],[4,5,7,6],[1,3,7,5],[0,4,6,2],[2,6,7,3],[0,1,5,4]]:
		face(pts[q[0]],pts[q[1]],pts[q[2]],pts[q[3]],col,lit)

func barrier(p,s,tilt=0.0):
	var cs=CollisionShape3D.new()
	cs.shape=BoxShape3D.new()
	cs.shape.size=s
	add_child(cs)
	cs.position=p
	cs.rotation.z=tilt

func paving(x,y,z,w,h):
	var p=Vector3(x,y,z)
	var a=Vector3(w*.5,0,0)
	var b=Vector3(0,0,h*.5)
	var col=Color("a58e78")*rng.randf_range(.8,1.15)
	var edge=[-a-b,-a+b,a+b,a-b]
	var top=[]
	for e in edge:
		top.append(p+e*rng.randf_range(.935,.99)+Vector3.UP*rng.randf_range(.013,.025))
	face(top[0],top[1],top[2],top[3],col)
	for i in 4:
		face(p+edge[i-1],p+edge[i],top[i],top[i-1],col*.94)

func arch(p,r,side):
	var horizontal=Vector3.BACK if side else Vector3.RIGHT
	var depth=Vector3.RIGHT*.16 if side else Vector3.BACK*.23
	for i in 15:
		var u=horizontal.rotated(horizontal.cross(Vector3.UP),PI*(i+.012)/15)
		var v=horizontal.rotated(horizontal.cross(Vector3.UP),PI*(i+.988)/15)
		var outer=r+(.21 if i==7 else .136)
		var ring=[u*(r-.12),u*outer,v*outer,v*(r-.12)]
		var color=Color("ad997e" if i==7 else "827569")*(.91+.1*sin(i*7.))
		for sign in [-1,1]:
			var q=p+depth*sign
			face(q+ring[0],q+ring[1],q+ring[2],q+ring[3],color)
		for k in 4:
			var a=p+ring[k-1]
			var b=p+ring[k]
			face(a-depth,a+depth,b+depth,b-depth,color*.8)

func taper(p,lo,hi,h,color,glass=false):
	for i in 4:
		var a=Vector3(1,0,1).rotated(Vector3.UP,i*PI/2)
		var b=a.rotated(Vector3.UP,PI/2)
		var top=p+Vector3.UP*h
		face(p+a*lo,p+b*lo,top+b*hi,top+a*hi,Color(color),not glass)

var walls=preload("res://world/walls/kit.gd").new()

func facade(side,z,h):
	var x=side*5.0
	var house=z in ([8,-10,-22] if side<0 else [2,-16,14])
	var panel=z in ([2,-16] if side<0 else [8,-4,-22])
	if house: h=8
	walls.building(side,z,h,house,panel)
	barrier(Vector3(side*4.88,1.96,z-3),Vector3(1.02,3.8,1.02))
	if house:
		# The centre of the painted door is 100/448 of the width off centre.
		var entrance=z+side*1.214
		barrier(Vector3(side*4.69,.195,entrance),Vector3(.34,.23,1.62))
		barrier(Vector3(side*4.8,1.6,entrance),Vector3(.26,3.2,2.1))
	else:
		barrier(Vector3(side*4.86,1.77,z),Vector3(.46,3.55,6))
	box(Vector3(x+side*2.1,h*.5,z),Vector3(4,h,6),DARK)
	for y in ([h-.25,h] if house else [3.8,h-.25,h]):
		box(Vector3(x,y,z),Vector3(.58,.2,6),TRIM)
	if not house:
		for k in [-1,1]:
			opening(side,z,h,k,panel and k==-1)
	if not house and rng.randf()<.7:
		box(Vector3(x-side*.57,4,z),Vector3(1.3,.22,4.6),TRIM)
		for i in range(-11,12):
			box(Vector3(x-side*1.15,4.5,z+i*.2),Vector3(.043,.9,.043),IRON)
		for y in [4.23,4.84,4.95]:
			box(Vector3(x-side*1.15,y,z),Vector3(.07,.06,4.55),IRON)
	for sign in [-1,1]:
		box(Vector3(x+side*1.7,h+1.4,z+sign*1.55),Vector3(5,.25,4.48),"353449",sign*.77)
	box(Vector3(x+side,h+1.6,z+.8),Vector3(.55,4,.55),TRIM)
	box(Vector3(x+side,h+3.6,z+.8),Vector3(.7,.19,.7),IRON)

func opening(side,z,h,k,blank):
	var x=side*5.0
	var f=x-side*.23
	var t=z+k*1.46
	if not blank:
		box(Vector3(f,1.24,t),Vector3(.1,2.52,1.54),DARK)
		var barred=k==1 and int(z)%12!=2
		finish=2 if barred else 1
		for j in range(-4,5):
			var height=2.46+sqrt(.59-pow(j*.17,2))
			box(Vector3(f-side*.06,height*.5,t+j*.17),Vector3(.07,height,.04 if barred else .159),Color("593934")*rng.randf_range(.65,1.05))
		finish=0
		if barred:
			walls.place(walls.apron_mesh,side,t,.075,.22)
			box(Vector3(f-side*.12,1.39,t),Vector3(.32,.09,1.65),TRIM)
		else:
			for i in 12:
				var a=i*TAU/12
				box(Vector3(f-side*.17,1.36+.107*sin(a),t+.107*cos(a)),Vector3(.04,.06,.033),IRON,-a)
		for y in ([1.95] if barred else [.47,1.95]):
			box(Vector3(f-side*.11,y,t),Vector3(.08,.11,1.52),IRON)
		arch(Vector3(f,2.45,t),.86,side)
		for sign in [-1,1]:
			for i in 5:
				box(Vector3(f,.245+i*.49,t+sign*.86),Vector3(.29,.48,.24),TRIM)
	for j in range(5,h-1,3):
		box(Vector3(f,j,t),Vector3(.1,1.94,1.33),DARK)
		var glow=rng.randf()<.35
		for i in [-1,1]:
			for b in [-1,0,1]:
				box(Vector3(f-side*.06,j+b*.56,t+i*.28),Vector3(.04,.5,.5),"e0a260" if glow else "31425c",0,Vector3.UP,false)
		box(Vector3(f,j-1,t),Vector3(.51,.15,1.62),TRIM)
		box(Vector3(f,j+1,t),Vector3(.42,.12,1.57),TRIM)

func lamp_post(p):
	box(p-Vector3.UP*1.52,Vector3(.095,2.52,.095),IRON)
	for i in 4:
		var w=.42-.067*i
		box(p-Vector3.UP*(2.72-.11*i),Vector3(w,.125,w),IRON)
	taper(p-Vector3.UP*.22,.104,.177,.44,"ffda86",true)
	finish=2
	for a in [-1,1]:
		for b in [-1,1]:
			var axis=Vector3(b,0,-a).normalized()
			box(p+Vector3(.143*a,0,.143*b),Vector3(.029,.47,.029),IRON,.23,axis)
	box(p+Vector3.UP*.238,Vector3(.445,.055,.445),IRON)
	taper(p+Vector3.UP*.26,.222,.036,.19,IRON)
	box(p+Vector3.UP*.497,Vector3(.055,.105,.055),IRON)
	box(p-Vector3.UP*.24,Vector3(.27,.055,.27),IRON)
	taper(p-Vector3.UP*.35,.035,.134,.09,IRON)
	finish=0

func lantern(p,halo):
	if p!=lamps[0]:
		lamp_post(p)
	var s=Sprite3D.new()
	add_child(s)
	s.position=p+Vector3(.18 if p.x<0 else -.18,0,.2)
	s.texture=halo
	s.pixel_size=.031
	s.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	s.modulate=Color(1,.58,.21)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture=halo
	mat.albedo_color=s.modulate
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	s.material_override=mat
	var light=OmniLight3D.new()
	add_child(light)
	light.position=p
	light.light_color=Color("ffb563")
	light.omni_range=6
	light.light_energy=2.65

func _ready():
	rng.seed=451
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		lamps.append(Vector3(-3.16 if i%2==0 else 3.16,2.76,7-i*4.6))
	lamps[0]=Vector3(-4.40,2.58,8.16)
	add_child(walls)
	walls.setup(lamps)
	var img=Image.create(128,128,false,Image.FORMAT_RGBA8)
	for i in 128:
		for j in 128:
			img.set_pixel(i,j,Color(1,1,1,pow(maxf(0,1-Vector2(i-64,j-64).length()/64),4)))
	var halo=ImageTexture.create_from_image(img)
	for p in lamps:
		lantern(p,halo)
		if p!=lamps[0]: barrier(Vector3(p.x,1.4,p.z),Vector3(.32,2.8,.32))
	for side in [-1,1]:
		for i in 9:
			var height=rng.randi_range(7,12)
			if side==1 and i in [2,3,4,5]:
				continue
			facade(side,14-i*6,height)
		if side<0:
			barrier(Vector3(side*5,5,-10),Vector3(.54,10,54))
		else:
			# Open the east frontage between Z -17 and +3, flush with the pavement.
			for z in [-27,10]:
				var length=20 if z<0 else 14
				barrier(Vector3(5,5,z),Vector3(.54,10,length))
			for z in [-17.15,3.15]:
				box(Vector3(15,.66,z),Vector3(20,1.32,.30),TRIM)
				barrier(Vector3(15,.66,z),Vector3(20,1.32,.30))
			box(Vector3(25.15,.66,-7),Vector3(.30,1.32,20),TRIM)
			barrier(Vector3(25.15,.66,-7),Vector3(.30,1.32,20))
		# Sloped collision strip bridges the curb without catching the capsule.
		barrier(Vector3(side*3.82,.042,-10),Vector3(1.78,.084,54))
		barrier(Vector3(side*2.8,-.012,-10),Vector3(.32,.102,54),side*.29)
		for i in 108:
			for j in 2:
				paving(side*(3.25+j*.91),.067,16.75-i*.5,.91,.5)
			box(Vector3(side*2.83,.038,16.75-i*.5),Vector3(.17,.135,.49),TRIM)
	barrier(Vector3(0,-.5,-10),Vector3(10,1,54))
	road()
	for z in [-28,15]:
		barrier(Vector3(0,3,z),Vector3(10,8,.5))
		box(Vector3(0,2.9,z),Vector3(10,5.8,.4),"514955")
		var f=z+(.34 if z<0 else -.34)
		arch(Vector3(0,3,f),2.17,0)
		for j in range(-12,13):
			var h=3+sqrt(4.2-pow(j*.17,2))
			box(Vector3(j*.17,h*.5,f),Vector3(.16,h,.1),DARK)
		for a in [-1,1]:
			box(Vector3(a*2.17,1.5,f),Vector3(.27,3,.46),TRIM)
			box(Vector3(a*3,3.8,z),Vector3(2,7.6,2),"50495a")
			for i in 18:
				var w=2.54-i*.138
				box(Vector3(a*3,7.6+i*(.29 if a==1 else .13),z),Vector3(w,.31,w),"252940")
			for b in [-1,1]:
				box(Vector3(a*3+b*.28,6.8,z+1.02),Vector3(.21,1.24,.05),"ffd297",0,Vector3.UP,false)
	# Iron cresting and a sagging messenger wire across the street.
	for z in [-5,-18]:
		for i in range(-16,16):
			var x=(i+.5)*.3
			box(Vector3(x,5.55+.05*x*x,z),Vector3(.33,.024,.024),IRON,atan(.1*x),Vector3.BACK)
	for i in range(-8,9):
		box(Vector3(i*.54,5.9,-28),Vector3(.35,.38,.48),TRIM)
	for z in [2,-11,-22]:
		for i in 4:
			box(Vector3(-3.94,.45,z)+Vector3(i*.111,0,0),Vector3(.1,.085,1.65),"694638")
			box(Vector3(-4.04,.59+i*.115,z),Vector3(.07,.1,1.65),"674131")
		for b in [-1,1]:
			box(Vector3(-3.8,.24,z+b*.63),Vector3(.48,.44,.08),IRON)
			box(Vector3(-4.04,.52,z+b*.63),Vector3(.09,.89,.075),IRON)
		barrier(Vector3(-3.84,.44,z),Vector3(.58,.88,1.66))
	for point in [Vector3(-3.28,.55,4.7),Vector3(2.33,.47,.8),Vector3(2.4,.47,-.07),Vector3(-3.63,.55,-6.7)]:
		var barrel=preload("res://world/cask.gd").new()
		barrel.position=point
		add_child(barrel)
		barrel.add_to_group("casks")
	var key=DirectionalLight3D.new()
	add_child(key)
	key.rotation=Vector3(-.72,.87,0)
	key.light_color=Color("ffcc98")
	key.light_energy=.65
	# Simulate a warm edge on the avatar from the lamps down the lane.
	var rim=DirectionalLight3D.new()
	add_child(rim)
	rim.rotation=Vector3(-.5,-2.36,0)
	rim.light_color=Color("ffb36b")
	rim.light_energy=.94
	rim.light_cull_mask=2
	var mesh=MeshInstance3D.new()
	add_child(mesh)
	mesh.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://world/masonry.gdshader")
	var noise=FastNoiseLite.new()
	noise.frequency=.066
	var grain=noise.get_seamless_image(256,256)
	grain.generate_mipmaps()
	mat.set_shader_parameter("grain",ImageTexture.create_from_image(grain))
	mesh.material_override=mat
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var dusk=ProceduralSkyMaterial.new()
	dusk.sky_top_color=Color("111934")
	dusk.sky_horizon_color=Color("41749a")
	dusk.sky_curve=.35
	env.sky.sky_material=dusk
	env.fog_sky_affect=.1
	env.background_color=Color("264164")
	var model=$Player/Body/Larten/Character/Skeleton3D/Portrait
	model.layers=3
	$Player/Body/Larten/Character/Skeleton3D/Costume.layers=3
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("aec3ec")
	env.fog_enabled=true
	env.fog_light_color=Color("485e7c")
	env.fog_density=.012
	env.ambient_light_energy=.81
	var we=WorldEnvironment.new()
	add_child(we)
	we.environment=env
	$Player/Rig.position.y=1.09
	$Player/Body.shadow.scale*=Vector3(.78,1,.69)
	$Player/Body.shadow.position.y=.021
	$Player/Rig/Arm.spring_length=3.04
	$Player/Rig/Arm.rotation.x=-.045
	$Player/Rig/Arm/Camera3D.fov=45
	$Player/Rig/Arm/Camera3D.h_offset=.5
	$Player/Rig.rotation.y=.285

func _unhandled_key_input(event):
	if event.is_pressed() and event.keycode==KEY_F2:
		get_tree().change_scene_to_file("res://main.tscn")

# The photo spans two repeats on each axis. A single UV field crosses
# strip boundaries, so neither the colour nor the relief restarts there.
const ROAD_REPEAT = Vector2(4.5056, 2.5344)
const ROAD_CENTER = Vector2(0, 9.4)

func road():
	var road_surface = Node3D.new()
	road_surface.name = "Paving"
	add_child(road_surface)
	var material = ShaderMaterial.new()
	material.shader = preload("res://world/setts.gdshader")
	street = material
	material.set_shader_parameter("cobbles", preload("res://world/setts.jpg"))
	material.set_shader_parameter("span", ROAD_REPEAT)
	material.set_shader_parameter("origin", ROAD_CENTER)
	material.set_shader_parameter("lamps", PackedVector3Array(lamps))
	# Reuse one mesh and cull the strips behind the camera. The smooth
	# physics plane stays at boot height rather than tracking each groove.
	var strip = PlaneMesh.new()
	strip.size = Vector2(5.6, 3.0)
	strip.subdivide_width = 447
	strip.subdivide_depth = 239
	strip.material = material
	for i in 18:
		var piece = MeshInstance3D.new()
		piece.mesh = strip
		piece.position.z = -35.5 + 3.0*i
		piece.extra_cull_margin = .03
		road_surface.add_child(piece)

func _process(_delta):
	if street:
		street.set_shader_parameter("walker",$Player.global_position)
