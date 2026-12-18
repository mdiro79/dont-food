extends StaticBody3D

# Batch masonry and metalwork into a single static mesh.
var st = SurfaceTool.new()
var rng = RandomNumberGenerator.new()
var lamps = []
const IRON = "262537"
const TRIM = "726963"
const DARK = "211c26"

func shade(p, n, base):
	var c = base * Color(.54,.65,.87) * (.58+.36*n.y+.09*n.x+.07*n.z)
	c *= .56+.44*clampf(p.y*1.6,0,1)
	for l in lamps:
		var d = l-p
		var r = d.length_squared()
		if r<32:
			c += base*Color(1,.58,.24)*(.25+.75*maxf(0,n.dot(d.normalized())))*9.0/(1+r)*pow(1-r/32,2)
	c.a=1
	return c

func face(a,b,c,d,col,lit=true):
	var n=(b-a).cross(c-a).normalized()
	var start=vertices
	for p in [a,b,c,d]:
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

func barrier(p,s):
	var cs=CollisionShape3D.new()
	cs.shape=BoxShape3D.new()
	cs.shape.size=s
	add_child(cs)
	cs.position=p

func paving(x,y,z,w,h):
	var p=Vector3(x,y,z)
	var a=Vector3(w*.5,0,0)
	var b=Vector3(0,0,h*.5)
	var col=Color("94847b")*rng.randf_range(.72,1.22)
	var edge=[-a-b,-a+b,a+b,a-b]
	var top=[]
	for e in edge:
		top.append(p+e*rng.randf_range(.86,.96)+Vector3.UP*rng.randf_range(.013,.025))
	face(top[0],top[1],top[2],top[3],col)
	for i in 4:
		face(p+edge[i-1],p+edge[i],top[i],top[i-1],col*.65)

func arch(p,r,side):
	for i in 13:
		var a=(i+.5)*PI/13
		var offset=Vector3(0,sin(a),cos(a))*r
		var size=Vector3(.28,.24,r*.238)
		if side==0:
			offset=Vector3(offset.z,offset.y,0)
			size=Vector3(size.z,size.y,.45)
		box(p+offset,size,"a19381" if i==6 else TRIM,-a if side else a,Vector3.RIGHT if side else Vector3.BACK)

func facade(side,z,h):
	var x=side*5.0
	var stone=Color(["8c7970","787783","907d6f","6e6c71"][rng.randi()%4])
	box(Vector3(x+side*2.1,h*.5,z),Vector3(4,h,6),DARK)
	for row in int(h*2):
		var u=-3.0
		while u<2.99:
			var w=minf(3-u,rng.randf_range(.76,1.38))
			box(Vector3(x,row*.5+.25,z+u+w*.5),Vector3(rng.randf_range(.26,.34),.48,w-.018),stone*rng.randf_range(.82,1.1))
			u+=w
	for y in [.24,3.8,h-.25,h]:
		box(Vector3(x,y,z),Vector3(.58,.2,6),TRIM)
	for k in [-1,1]:
		var f=x-side*.23
		var t=z+k*1.46
		box(Vector3(f,1.24,t),Vector3(.1,2.52,1.54),DARK)
		for j in range(-4,5):
			var height=2.46+sqrt(.59-pow(j*.17,2))
			box(Vector3(f-side*.06,height*.5,t+j*.17),Vector3(.07,height,.159),Color("593934")*rng.randf_range(.65,1.05))
		for y in [.47,1.95]:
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
	if rng.randf()<.7:
		box(Vector3(x-side*.57,4,z),Vector3(1.3,.22,4.6),TRIM)
		for i in range(-11,12):
			box(Vector3(x-side*1.15,4.5,z+i*.2),Vector3(.043,.9,.043),IRON)
		for y in [4.23,4.84,4.95]:
			box(Vector3(x-side*1.15,y,z),Vector3(.07,.06,4.55),IRON)
	for sign in [-1,1]:
		box(Vector3(x+side*1.7,h+1.4,z+sign*1.55),Vector3(5,.25,4.48),"353449",sign*.77)
	box(Vector3(x+side,h+1.6,z+.8),Vector3(.55,4,.55),TRIM)
	box(Vector3(x+side,h+3.6,z+.8),Vector3(.7,.19,.7),IRON)

func lantern(p,halo):
	box(p-Vector3.UP*1.52,Vector3(.095,2.52,.095),IRON)
	for i in 4:
		var w=.42-.067*i
		box(p-Vector3.UP*(2.72-.11*i),Vector3(w,.125,w),IRON)
	box(p,Vector3(.285,.46,.285),"fff3b1",0,Vector3.UP,false)
	for a in [-1,1]:
		for b in [-1,1]:
			box(p+Vector3(.15*a,0,.15*b),Vector3(.029,.51,.029),IRON)
	for i in 5:
		var w=.49-.086*i
		box(p+Vector3.UP*(.25+i*.065),Vector3(w,.07,w),IRON)
	box(p-Vector3.UP*.26,Vector3(.39,.085,.39),IRON)
	var s=Sprite3D.new()
	add_child(s)
	s.position=p
	s.texture=halo
	s.pixel_size=.024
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
	light.omni_range=5
	light.light_energy=2

func _ready():
	rng.seed=451
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		lamps.append(Vector3(-3.16 if i%2==0 else 3.16,2.76,8-i*4.6))
	var img=Image.create(128,128,false,Image.FORMAT_RGBA8)
	for i in 128:
		for j in 128:
			img.set_pixel(i,j,Color(1,1,1,pow(maxf(0,1-Vector2(i-64,j-64).length()/64),4)))
	var halo=ImageTexture.create_from_image(img)
	for p in lamps:
		lantern(p,halo)
		barrier(Vector3(p.x,1.4,p.z),Vector3(.32,2.8,.32))
	for side in [-1,1]:
		for i in 9:
			facade(side,14-i*6,rng.randi_range(7,12))
		barrier(Vector3(side*5,5,-10),Vector3(1.3,10,54))
		barrier(Vector3(side*3.7,.04,-10),Vector3(1.8,.08,54))
		for i in 108:
			for j in 2:
				paving(side*(3.25+j*.91),.067,16.75-i*.5,.91,.5)
			box(Vector3(side*2.83,.038,16.75-i*.5),Vector3(.17,.135,.49),TRIM)
	barrier(Vector3(0,-.5,-10),Vector3(10,1,54))
	box(Vector3(0,-.11,-10),Vector3(10,.16,54),DARK)
	for i in 180:
		var x=-2.8
		while x<2.79:
			var w=minf(rng.randf_range(.33,.63),2.8-x)
			paving(x+w*.5,-.018,16.85-i*.3,w,.3)
			x+=w
	for z in [-28,15]:
		barrier(Vector3(0,3,z),Vector3(10,8,.5))
		box(Vector3(0,3,z),Vector3(10,6,.4),"514955")
		var f=z+(.34 if z<0 else -.34)
		arch(Vector3(0,3,f),2.17,0)
		for j in range(-12,13):
			var h=3+sqrt(4.2-pow(j*.17,2))
			box(Vector3(j*.17,h*.5,f),Vector3(.16,h,.1),DARK)
		for a in [-1,1]:
			box(Vector3(a*2.17,1.5,f),Vector3(.27,3,.46),TRIM)
			box(Vector3(a*3,4.5,z),Vector3(2,9,2),"50495a")
			for i in 18:
				var w=2.54-i*.138
				box(Vector3(a*3,9+i*.21,z),Vector3(w,.23,w),"252940")
			for b in [-1,1]:
				box(Vector3(a*3+b*.28,8,z+1.02),Vector3(.21,1.24,.05),"ffd297",0,Vector3.UP,false)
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
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("264164")
	var model=$Player/Body/Larten/Biped/Skeleton3D/Face
	for i in model.mesh.get_surface_count():
		var skin=model.get_surface_override_material(i)
		skin.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
		skin.roughness=.92
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("aec3ec")
	env.fog_enabled=true
	env.fog_light_color=Color("637793")
	env.fog_density=.014
	var we=WorldEnvironment.new()
	add_child(we)
	we.environment=env
	$Player/Rig.position.y=1.02
	$Player/Body.shadow.scale*=Vector3(.78,1,.69)
	$Player/Body.shadow.position.y=.021
	$Player/Rig/Arm.spring_length=3.34
	$Player/Rig/Arm.rotation.x=-.06
	$Player/Rig/Arm/Camera3D.fov=45
	$Player/Rig/Arm/Camera3D.h_offset=.5
	$Player/Rig.rotation.y=.18

func _unhandled_key_input(event):
	if event.is_pressed() and event.keycode==KEY_F2:
		get_tree().change_scene_to_file("res://main.tscn")
