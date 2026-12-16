extends Node3D
var forms = preload("res://world/forms.gd").new()
var rng := RandomNumberGenerator.new()
var lamps := []
var bulbs := []

func solid(pos,size,color,tilt=0.0):
	var body = StaticBody3D.new()
	add_child(body)
	body.position = pos
	body.rotation.x = tilt
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	forms.form(body,Vector3.ZERO,size,color)
	return body

func pine(x,z,h):
	forms.form(self,Vector3(x,h*0.25,z),Vector3(0.48,h*0.5,0.48),"472639",6)
	for i in 3:
		var w = h*(0.52-0.09*i)
		forms.form(self,Vector3(x,h*(0.38+i*0.2),z),Vector3(w,h*0.56,w),["163742","215054","387064"][i],7,0.03)

func house(x,z):
	solid(Vector3(x,1.65,z),Vector3(4,3.3,4),"d68a64")
	forms.form(self,Vector3(x,4.7,z),Vector3(7.2,3.3,7.2),"52314d",4,0.05).rotation.y=PI/4
	forms.form(self,Vector3(x+1.2,4.65,z),Vector3(0.6,2.4,0.6),"713e49")
	for side in [-1,1]:
		for dz in [-1.12,1.12]:
			forms.form(self,Vector3(x+2.03*side,1.6,z+dz),Vector3(0.12,1.45,0.85),"ffcb65")
			forms.form(self,Vector3(x+2.1*side,1.6,z+dz),Vector3(0.1,1.5,0.08),"492136")
			forms.form(self,Vector3(x+2.1*side,1.7,z+dz),Vector3(0.1,0.08,0.93),"492136")
		for dz in [-1.94,0,1.94]:
			forms.form(self,Vector3(x+2*side,1.65,z+dz),Vector3(0.2,3.3,0.19),"492136")
	for dx in [-1.9,-0.65,0.65,1.9]:
		forms.form(self,Vector3(x+dx,1.65,z+2),Vector3(0.16,3.3,0.2),"4b2940")
	for dx in [-1.28,1.28]:
		forms.form(self,Vector3(x+dx,1.65,z+2.03),Vector3(0.88,1.24,0.1),"ffcb65")
		forms.form(self,Vector3(x+dx,1.65,z+2.1),Vector3(0.07,1.24,0.1),"4b2940")
	forms.form(self,Vector3(x,1,z+2.04),Vector3(1.1,2.1,0.1),"643243")
	forms.form(self,Vector3(x,2.78,z+2.04),Vector3(4,0.18,0.1),"4b2940")

func lantern(pos):
	lamps.append(pos)
	solid(pos+Vector3.UP*0.68,Vector3(0.2,1.36,0.2),"392336")
	forms.form(self,pos+Vector3.UP*0.25,Vector3(0.64,0.5,0.64),"786073",6,0.7)
	bulbs.append(forms.form(self,pos+Vector3.UP*1.6,Vector3(0.47,0.55,0.47),"91e6da",6))
	forms.form(self,pos+Vector3.UP*2,Vector3(0.79,0.32,0.79),"482a40",6,0.15)

func _ready():
	rng.seed = 7902
	for i in 200:
		var x = rng.randf_range(2.2,9.5)*(-1 if i%2 else 1)
		var z = rng.randf_range(4.3,17)*(-1 if i%3 else 1)
		forms.form(self,Vector3(x,0.015,z),Vector3(0.7,0.025,0.9),"537749",6)
		if i%2:
			forms.form(self,Vector3(x,0.13,z),Vector3(0.24,0.35,0.21),"9dc45c",4,0.01)
			forms.form(self,Vector3(x,0.28,z),Vector3(0.16,0.15,0.16),"ffbb65" if i%4==1 else "fd9c99",5)
	for side in [-1,1]:
		for i in 12:
			var fir = Sprite3D.new()
			fir.texture = preload("res://world/fir.svg")
			fir.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			fir.pixel_size = 0.026
			fir.position = Vector3(side*(7+i*1.6),4.6,-21-i%3)
			add_child(fir)
	var moon = forms.form(self,Vector3(-8,10,-23),Vector3(4.5,0.12,4.5),"ffde88",40)
	moon.rotation.x = PI/2
	for side in [-1,1]:
		solid(Vector3(0,0.65,19.65*side),Vector3(24,1.3,0.45),"574152")
		for half in [-1,1]:
			solid(Vector3(10*side,0.62,12*half),Vector3(0.35,1.24,16),"574152")
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("37244e")
	sky.sky_horizon_color = Color("ffb28e")
	sky.sky_curve = 0.24
	env.environment.sky.sky_material = sky
	add_child(env)
	for side in [-1,1]:
		solid(Vector3(0,-1,side*12),Vector3(24,2,16),"668953")
		for i in 110:
			var x = rng.randf_range(-2.2,2.2)
			var z = side*rng.randf_range(4.2,19)
			if abs(x)<2:
				forms.form(self,Vector3(x,0.008,z),Vector3(0.66,0.016,0.46),"c99776",7)
			else:
				forms.form(self,Vector3(x,0.12,z),Vector3(0.29,0.35,0.29),"aabb64",4,0.05)
		forms.form(self,Vector3(0,0.001,side*12),Vector3(3.9,0.009,16),"b78869")
		for i in 22:
			pine(side*rng.randf_range(10,18),rng.randf_range(-24,19),rng.randf_range(5,12))
		for z in [-12,3,14]:
			house(7*side,z if z!=3 else 6)
		for i in 5:
			solid(Vector3(1.85*side,0.85,2*i-4),Vector3(0.25,2.0,0.25),"513244")
		for half in [-1,1]:
			solid(Vector3(1.85*side,1.32,half*2),Vector3(0.18,0.2,4.15),"754338",half*0.195)
		solid(Vector3(0,0.25,side*2),Vector3(3.8,0.3,4.14),"8c4c39",side*0.195)
		for i in 10:
			z_plank(side*(i*0.4+0.2))
		solid(Vector3(side*10,0.55,9),Vector3(0.5,1.1,6),"785568")
	forms.form(self,Vector3(0,-1.05,0),Vector3(90,0.12,60),"42889c")
	for i in 80:
		forms.form(self,Vector3(rng.randf_range(-15,15),-0.977,rng.randf_range(-4,4)),Vector3(rng.randf_range(0.2,1.6),0.02,0.07),"92cdbe")
	for i in 42:
		pine(rng.randf_range(-22,22),rng.randf_range(-30,-20),rng.randf_range(3,7))
	for i in 15:
		forms.form(self,Vector3(rng.randf_range(-50,50),0,-52),Vector3(24,rng.randf_range(22,51),25),"62426b",6,0.02)
	for i in 7:
		var h = 12-abs(i-3)*2+rng.randf_range(-1,1)
		var x = (i-3)*2.1+4
		forms.form(self,Vector3(x,h/2,-33),Vector3(2.4,h,2.4),"392745",8)
		forms.form(self,Vector3(x,h+2,-33),Vector3(3,5,3),"3b2641",8,0)
		for j in 3:
			forms.form(self,Vector3(x,h-1-j*1.9,-31.79),Vector3(0.32,0.9,0.07),"ffbb45")
	lantern(Vector3(-1.6,0,6))
	lantern(Vector3(1.4,0.79,0))
	lantern(Vector3(-1,0,-10))

func z_plank(z):
	forms.form(self,Vector3(0,0.8-abs(z)*0.198,z),Vector3(3.65,0.04,0.37),"ba7651").rotation.x=sign(z)*0.195
