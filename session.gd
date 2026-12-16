extends Node

@onready var world = $"../World"
@onready var player = $"../World/Player"
@onready var ui = $"../UI".overlay
@onready var camera = player.get_node("Rig/Arm/Camera3D")
var count := 0
var original: Material
var lit: Material
var clock = preload("res://world/world_clock.gd").new()
var pack = preload("res://survival/inventory.gd").new()
var needs = preload("res://survival/needs.gd").new()
var life = preload("res://survival/life.gd").new()
var saves = preload("res://save/save_service.gd").new()
var camp = preload("res://world/camp.gd").new()
var wisp = preload("res://survival/wisp.gd").new()
var harvest := 0
var spot := ""
var resting := false
var exhausted := false

func _ready():
	world.add_child(camp)
	world.add_child(wisp)
	original = world.bulbs[0].material_override
	lit = original.duplicate()
	lit.set_shader_parameter("pigment",Color("ffad21"))
	clock.tick.connect(tick)
	player.jumped.connect(func(): needs.energy = maxf(0,needs.energy-12))
	ui.session = self
	ui.intent = player.intent
	pack.changed.connect(ui.refresh_bag)
	ui.refresh_bag()
	camp.daylight(clock.minute)

func tick():
	if clock.minute%5==0:
		camp.daylight(clock.minute)
	if life.immunity>0:
		life.immunity -= 1
	needs.tick(player.intent.sprint and player.can_run and player.velocity.length()>1,resting)
	if needs.energy<=0:
		exhausted = true
	elif needs.energy>=20:
		exhausted = false
	var burn = clock.sunny() and camp.covers==0 and not resting
	damage((0.55 if burn else 0.0)+(0.4 if needs.water<=0 or needs.food<=0 else 0.0))

func damage(amount):
	if life.hit(amount):
		player.respawn()
		needs.water = maxf(needs.water,25)
		needs.food = maxf(needs.food,25)
		ui.message("You returned   /   -10 XP")

func snapshot():
	var pos = player.position
	return {"version":1,"actor":"larten","region":"crossing","minute":clock.minute,"count":count,
		"xp":life.xp,"immunity":life.immunity,"hp":life.hp,"x":pos.x,"y":pos.y,"z":pos.z,
		"items":pack.items.duplicate(),"food":needs.food,"energy":needs.energy,"water":needs.water,"harvest":harvest}

func restore():
	var d = saves.restore()
	if d.is_empty():
		ui.message("Unsupported save" if saves.locked else "No valid save")
		return
	player.respawn()
	player.position = Vector3(d.x,d.y,d.z)
	clock.minute = int(d.minute)
	clock.remainder = 0
	camp.daylight(clock.minute)
	life.hp = d.hp
	life.immunity = int(d.immunity)
	life.xp = int(d.xp)
	harvest = int(d.harvest)
	needs.water = d.water
	needs.food = d.food
	needs.energy = d.energy
	exhausted = needs.energy<=0
	for id in pack.items:
		pack.items[id] = int(d.items[id])
	pack.changed.emit()
	set_lamps(int(d.count))
	ui.message("Progress restored")

func set_lamps(value):
	count = value
	for i in world.bulbs.size():
		world.bulbs[i].material_override = lit if i<count else original

func command(action):
	match action:
		"save":
			ui.message("Saved" if saves.save(snapshot()) else "Cannot save")
		"load":
			restore()
		"rest":
			if camp.covers>0:
				resting = true
				clock.advance(15)
				resting = false
				ui.message("Rested one hour")
			else:
				ui.message("Rest under the shelter")
		"water","berries":
			ui.message("Consumed "+action if needs.consume(pack,action) else "Empty or already full")

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var actions = {KEY_1:"water",KEY_2:"berries",KEY_T:"rest",KEY_F5:"save",KEY_F9:"load"}
		if actions.has(event.keycode):
			command(actions[event.keycode])

func interact():
	if not spot.is_empty():
		if pack.add(spot):
			if spot=="wood":
				harvest = clock.minute+180
			ui.message("+1  "+spot)
		else:
			ui.message("Pack or stack full")
	elif count==world.lamps.size():
		set_lamps(0)
		player.respawn()
	elif player.position.distance_to(world.lamps[count])<2.4:
		set_lamps(count+1)

func _physics_process(delta):
	clock.advance(delta)
	player.can_run = not exhausted
	player.can_jump = needs.energy>=12
	damage(wisp.advance(delta,player.position,camp.covers>0))
	spot = camp.nearby(player.position,clock.minute<harvest)
	if player.intent.interact:
		interact()
		player.intent.interact = false
	var wood = camp.spots.wood
	wood.visible = clock.minute>=harvest
	wood.collision_layer = 1 if wood.visible else 0
	var target = world.lamps[mini(count,world.lamps.size()-1)]
	ui.complete = count == world.lamps.size()
	ui.count = count
	ui.distance = player.position.distance_to(target)
	ui.behind = camera.is_position_behind(target)
	if not ui.behind:
		ui.target = camera.unproject_position(target+Vector3.UP*2.6)
	ui.queue_redraw()
