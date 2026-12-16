extends Node3D
var spots := {}
var roofs := []
var covers := 0
var ray := RayCast3D.new()
var forms = preload("res://world/forms.gd").new()

func _ready():
	add_child(ray)
	ray.collision_mask = 1
	add_spot("water",Vector3(3.4,0,6.6))
	add_spot("berries",Vector3(-3.3,0,5.3))
	add_spot("wood",Vector3(3.6,0,-12.3))
	for center in [Vector3(-3.45,0,9.5),Vector3(-3.4,0,-7)]:
		shelter(center)

func shelter(center):
	var world = get_parent()
	world.solid(center+Vector3.UP*2.85,Vector3(3.1,0.18,3.8),"6a4154")
	for x in [-1.4,1.4]:
		for z in [-1.72,1.72]:
			world.solid(center+Vector3(x,1.4,z),Vector3(0.13,2.8,0.13),"6e3944")
	forms.form(self,center+Vector3.UP*0.02,Vector3(2.94,0.03,3.6),"355165")
	var area = Area3D.new()
	area.collision_mask = 2
	area.collision_layer = 0
	var collider = CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(3,2.8,3.7)
	area.add_child(collider)
	add_child(area)
	area.position = center+Vector3.UP*1.4
	area.body_entered.connect(func(_body): covers += 1)
	area.body_exited.connect(func(_body): covers = maxi(0,covers-1))
	roofs.append(area)

func add_spot(id,pos):
	var base = get_parent().solid(pos+Vector3.UP*0.42,Vector3(1,0.84,1),"695252" if id=="water" else "513f36")
	spots[id] = base
	if id=="water":
		forms.form(base,Vector3.UP*0.45,Vector3(1.48,0.25,1.48),"998295",10)
		forms.form(base,Vector3.UP*0.59,Vector3(1.12,0.04,1.12),"55d0cf",10)
		for x in [-0.62,0.62]:
			forms.form(base,Vector3(x,1,0),Vector3(0.10,1.8,0.1),"583442")
		forms.form(base,Vector3.UP*1.98,Vector3(2.55,0.75,2.55),"2f7572",4,0.02).rotation.y=PI/4
	elif id=="berries":
		forms.form(base,Vector3.UP*0.2,Vector3(1.8,1.25,1.8),"497f48",8,0.5)
		for i in 12:
			forms.form(base,Vector3(cos(i*2.4)*0.68,0.34+0.19*sin(i),sin(i*2.4)*0.68),Vector3.ONE*0.21,"ed475c",6)
	else:
		for i in 3:
			forms.form(base,Vector3(0,0.45,i*0.32-0.32),Vector3(0.31,1.43,0.31),"be7134",8).rotation.z=PI/2

func nearby(pos: Vector3, depleted: bool) -> String:
	for id in spots:
		if id=="wood" and depleted:
			continue
		var point = spots[id]
		if pos.distance_to(point.position)<2.05:
			ray.global_position = pos+Vector3.UP*1.1
			ray.target_position = point.position-ray.global_position
			ray.force_raycast_update()
			if ray.get_collider()==point:
				return id
	return ""

func daylight(minute):
	var light := smoothstep(285,390,minute%1440)*(1.0-smoothstep(1030,1140,minute%1440))
	for material in get_parent().forms.materials.values():
		material.set_shader_parameter("daylight",light)
	var sky = get_viewport().world_3d.environment.sky.sky_material
	sky.sky_horizon_color = Color("695285").lerp(Color("ffbd91"),light)
	sky.sky_top_color = Color("101127").lerp(Color("518ac2"),light)
