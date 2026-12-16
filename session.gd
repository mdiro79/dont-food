extends Node
@onready var world = $"../World"
@onready var player = $"../World/Player"
@onready var ui = $"../UI".overlay
@onready var camera = player.get_node("Rig/Arm/Camera3D")
var count := 0
var original: Material

func _ready():
	original = world.bulbs[0].material_override

func _physics_process(_delta):
	var use_lamp = player.intent.interact
	player.intent.interact = false
	if count == world.lamps.size() and use_lamp:
		for bulb in world.bulbs:
			bulb.material_override = original
		player.respawn()
		count = 0
	elif use_lamp and player.position.distance_to(world.lamps[count]) < 2.4:
		var mat = original.duplicate()
		mat.set_shader_parameter("pigment",Color("ffad21"))
		world.bulbs[count].material_override = mat
		count += 1
	var target = world.lamps[mini(count,world.lamps.size()-1)]
	ui.complete = count == world.lamps.size()
	ui.count = count
	ui.distance = player.position.distance_to(target)
	ui.behind = camera.is_position_behind(target)
	if not ui.behind:
		ui.target = camera.unproject_position(target+Vector3.UP*2.6)
	ui.intent = player.intent
	ui.queue_redraw()
