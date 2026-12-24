extends Node3D

const Terrain = preload("terrain.gd")
const Forest = preload("forest.gd")
var terrain = Terrain.new()
var forest: Forest
var climate = Environment.new()
var sun = DirectionalLight3D.new()
var rain_material = ShaderMaterial.new()
var prompt = Label.new()
var rain = 1.0
var waiting = false
var drank = false
var message_time = 0.0
@onready var player = $Player
@onready var arm = $Player/Rig/Arm
@onready var camera = $Player/Rig/Arm/Camera3D

func _ready():
	forest = Forest.new(self,terrain)
	atmosphere()
	forest.build()
	water()
	rainfall()
	var hud = CanvasLayer.new()
	add_child(hud)
	hud.add_child(prompt)
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -300
	prompt.offset_top = -52
	prompt.size = Vector2(600,44)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_color_override("font_color",Color("f7dfb3"))
	prompt.add_theme_color_override("font_shadow_color",Color.BLACK)
	prompt.add_theme_constant_override("shadow_outline_size",5)
	player.respawn_position = terrain.point(Terrain.SPAWN)+Vector3.UP*.13
	player.fall_limit = -5
	player.respawn()
	reset_camera()

func reset_camera():
	arm.spring_length = 3.9
	arm.rotation.x = -.345
	camera.fov = 46
	camera.h_offset = .5

func atmosphere():
	var sky = Sky.new()
	var gradient = ProceduralSkyMaterial.new()
	gradient.sky_top_color = Color("536779")
	gradient.sky_horizon_color = Color("dcd2bf")
	gradient.sky_curve = .34
	gradient.ground_horizon_color = Color("90a4ae")
	sky.sky_material = gradient
	climate.background_mode = Environment.BG_SKY
	climate.sky = sky
	climate.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	climate.ambient_light_color = Color("c2d0dc")
	climate.ambient_light_energy = .47
	climate.fog_enabled = true
	climate.fog_light_color = Color("8299ab")
	climate.fog_mode = Environment.FOG_MODE_DEPTH
	climate.fog_depth_begin = 7.0
	climate.fog_depth_end = 54.0
	climate.fog_depth_curve = 1.26
	climate.fog_density = .91
	climate.fog_sky_affect = .4
	var environment = WorldEnvironment.new()
	environment.environment = climate
	add_child(environment)
	sun.rotation_degrees = Vector3(-43,-136,0)
	sun.light_color = Color("fff2df")
	sun.light_energy = .42
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 46
	sun.shadow_blur = 1.65
	sun.directional_shadow_split_1 = .14
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	# Cool bounce from the open sky along the wet edge of the shelter.
	var bounce = OmniLight3D.new()
	bounce.position = Vector3(-10,3,-4.75)
	bounce.omni_range = 9.5
	bounce.light_color = Color("dceaff")
	bounce.light_energy = 1.45
	bounce.light_specular = .2
	add_child(bounce)

func water_plane(at: Vector3, size: Vector2, speed: float, waterfall := false):
	var sheet = PlaneMesh.new()
	sheet.size = size
	var mat = ShaderMaterial.new()
	mat.shader = preload("water.gdshader")
	mat.set_shader_parameter("grain",preload("res://architecture/earth.png"))
	mat.set_shader_parameter("flow",speed)
	mat.set_shader_parameter("cascade",waterfall)
	mat.set_shader_parameter("pool",is_equal_approx(at.y, Terrain.POOL_LEVEL))
	sheet.material = mat
	var surface = MeshInstance3D.new()
	surface.mesh = sheet
	surface.position = at
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if waterfall:
		surface.rotation_degrees = Vector3(81,90,0)
	add_child(surface)

func water():
	water_plane(Vector3(0,Terrain.RIVER_LEVEL,-33),Vector2(171,31),.96)
	water_plane(Vector3(-7.3,Terrain.POOL_LEVEL,-2.6),Vector2(4.5,4.2),.23)
	water_plane(Vector3(-7.96,.91,-2.6),Vector2(.74,1.89),1.25,true)

func rainfall():
	var drops = MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	var streak = QuadMesh.new()
	streak.size = Vector2(.021,.67)
	rain_material.shader = preload("rain.gdshader")
	streak.material = rain_material
	drops.mesh = streak
	drops.instance_count = 9650
	drops.custom_aabb = AABB(Vector3(-59,-4,-42),Vector3(118,42,69))
	for i in drops.instance_count:
		var p = Vector2(forest.rangef(-19,19),forest.rangef(-33,18))
		if i >= 4850:
			var side = -1.0 if i%2==0 else 1.0
			p = Vector2(side*forest.rangef(19,58),forest.rangef(-41,26))
		var location = terrain.point(p)
		if absf(p.x+10)<5.4 and p.y< -5.73 and p.y> -14:
			location.y = 5.2
		var speed = forest.rangef(.88,1.3)
		var altitude = 12.0
		var spray = 0.0
		if i >= 4400 and i < 4850:
			var cluster = i % 5
			var x: float = [-12.6,-11.2,-9.6,-9.25,-7.7][cluster] + forest.rangef(-.14,.14)
			location = terrain.point(Vector2(x,-5.95+forest.rangef(-.14,.14)))
			altitude = 3.65
			speed = forest.rangef(1.7,2.1)
			if i >= 4620:
				spray = .75
				if i >= 4780:
					spray = 1.0
					location = Vector3(-7.82,.045,forest.rangef(-2.87,-2.36))
				altitude = forest.rangef(.13,.74)
				speed = forest.rangef(3.,5.)
		drops.set_instance_transform(i,Transform3D(Basis(Vector3.UP,forest.rangef(0,PI)),location))
		drops.set_instance_custom_data(i,Color(forest.rng.randf(),speed,altitude,spray))
	var shower = MultiMeshInstance3D.new()
	shower.multimesh = drops
	shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shower)

func _unhandled_key_input(event):
	if event.is_pressed() and not event.is_echo() and event.keycode == KEY_F2:
		get_tree().change_scene_to_file("res://world/lane.tscn")

func _process(delta):
	var speed = Vector2(player.velocity.x, player.velocity.z).length()
	var sprint_weight = smoothstep(1.3, 4.75, speed)
	if Input.is_action_just_pressed("reset"):
		reset_camera()
	var p = Vector2(player.position.x,player.position.z)
	var inside = p.distance_to(Terrain.HOLLOW)<2.95 and player.position.y<2.0
	var cover = 1.0-smoothstep(2.4,4.0,p.distance_to(Terrain.HOLLOW))
	var target_fov = lerpf(46.0 + 3.0 * sprint_weight, 51.0, cover)
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-6.0 * delta))
	camera.h_offset = lerpf(.5,.76,cover)
	var by_water = p.distance_to(Terrain.SEEP)<2.35 and player.position.y<1.2
	var use = player.intent.interact
	player.intent.interact = false
	if inside and use:
		waiting = true
	if waiting and rain>0:
		rain = move_toward(rain,0,delta*.32)
		rain_material.set_shader_parameter("strength",rain)
		forest.ground_material.set_shader_parameter("rain",rain)
		forest.stone_material.set_shader_parameter("rain",rain)
		climate.fog_density = lerpf(.63,.91,rain)
		sun.light_energy = lerpf(.74,.42,rain)
	if by_water and use:
		drank = true
		message_time = 3.0
	message_time -= delta
	prompt.text = ""
	if inside and not waiting:
		prompt.text = "[E]   WAIT OUT THE RAIN"
	elif message_time>0:
		prompt.text = "You drink from the spring."
	elif by_water and not drank:
		prompt.text = "[E]   DRINK"
	elif p.distance_to(Terrain.SPAWN)<2.4:
		prompt.text = "Explore the wilderness."
