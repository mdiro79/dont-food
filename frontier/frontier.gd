extends Node3D

const Atlas = preload("res://frontier/atlas.gd")
const Settlement = preload("res://civilization/settlement.gd")
const Logistics = preload("res://frontier/logistics.gd")
const Save = preload("res://civilization/district_save.gd")
const Clock = preload("res://world/world_clock.gd")

var simulation := Settlement.new()
var logistics := Logistics.new()
var saves := Save.new()
var clock := Clock.new()
var local_town := -1
var local_site := {}
var at_gate := false
var site_tile := Vector2i(999, 999)
var nearby_sites: Array[Dictionary] = []
var sun := DirectionalLight3D.new()

@onready var player = $Player
@onready var terrain = $Terrain
@onready var journal = $Journal

func _ready() -> void:
	build_environment()
	player.fall_limit = -30.0
	load_progress(false)
	clock.tick.connect(tick)
	journal.world = self
	journal.setup()

func build_environment() -> void:
	var scenery := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("416d9a")
	sky_material.sky_horizon_color = Color("afc8da")
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c2d4eb")
	environment.ambient_light_energy = 0.7
	environment.fog_enabled = true
	environment.fog_light_color = Color("a6bace")
	environment.fog_density = 0.003
	scenery.environment = environment
	add_child(scenery)
	sun.rotation_degrees = Vector3(-54, -28, 0)
	sun.light_color = Color("ffe6c4")
	sun.shadow_enabled = true
	add_child(sun)
	# The eastern shore meets the sea. Roads and town ground remain walkable.
	var sea := MeshInstance3D.new()
	var sea_plane := PlaneMesh.new()
	sea_plane.size = Vector2(640, 1150)
	sea.mesh = sea_plane
	sea.position = Vector3(Atlas.MAX_X + 272, -2.1, 455)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("5587a1")
	water.roughness = 0.34
	sea.material_override = water
	add_child(sea)

func point() -> Vector2:
	return Vector2(player.position.x, player.position.z)

func place_player(where: Vector2) -> void:
	terrain.update_tiles(where)
	terrain.update_depots(logistics)
	player.position = Vector3(where.x, terrain.atlas.height(where) + 0.2, where.y)
	player.velocity = Vector3.ZERO
	player.respawn_position = player.position

func _physics_process(delta: float) -> void:
	var position_xz := point()
	if not Atlas.inside(position_xz):
		place_player(Vector2(clampf(position_xz.x, Atlas.MIN_EDGE + 2, Atlas.MAX_X - 2),
			clampf(position_xz.y, Atlas.MIN_EDGE + 2, Atlas.MAX_Z - 2)))
		position_xz = point()
	var prior_tile: Vector2i = terrain.last_tile
	terrain.update_tiles(position_xz)
	if terrain.last_tile != prior_tile:
		terrain.update_depots(logistics)
	if player.position.y < terrain.atlas.height(position_xz) - 3.0:
		place_player(position_xz)
	logistics.position = position_xz
	update_interactions(position_xz)
	clock.advance(delta)
	terrain.update_workers(logistics, clock.minute + clock.remainder, position_xz)
	journal.update_context()
	if player.intent.interact:
		player.intent.interact = false
		journal.interact()

func update_interactions(where: Vector2) -> void:
	var nearest := Atlas.nearest_town(where)
	var center := Atlas.center(nearest)
	var distance := where.distance_to(center)
	if distance <= 54 and nearest not in logistics.visited:
		logistics.visited.append(nearest)
		journal.feedback("Discovered " + Atlas.TOWN_NAMES[nearest])
	local_town = nearest if where.distance_to(center + Vector2(4, 0)) <= 4.5 else -1
	at_gate = where.distance_to(Atlas.center(0) + Vector2(0, 15)) <= 6.0
	var tile := Atlas.tile_at(where)
	if tile != site_tile:
		site_tile = tile
		nearby_sites.clear()
		for z in range(tile.y - 1, tile.y + 2):
			for x in range(tile.x - 1, tile.x + 2):
				for index in Atlas.SITES_PER_TILE:
					var site := Atlas.site(Vector2i(x, z), index)
					if not site.is_empty():
						nearby_sites.append(site)
	local_site = {}
	var closest := 3.5
	for site in nearby_sites:
		var gap := where.distance_to(site.point)
		if gap <= closest:
			local_site = site
			closest = gap

func tick() -> void:
	logistics.advance(clock.minute)
	if clock.minute % 60 == 0:
		simulation.step()
	apply_daylight()

func apply_daylight() -> void:
	var hour := float(clock.minute % 1440) / 60.0
	var daylight := smoothstep(4.0, 8.0, hour) * (1.0 - smoothstep(17.0, 21.0, hour))
	sun.light_energy = lerpf(0.27, 1.12, daylight) * (0.65 if simulation.weather() == "Rain" else 1.0)

func snapshot() -> Dictionary:
	return {"version": Save.VERSION, "region": "ravenhurst", "actor": "larten",
		"minute": clock.minute, "settlement": simulation.snapshot(), "frontier": logistics.snapshot()}

func save_progress() -> bool:
	logistics.position = point()
	return saves.save(snapshot())

func load_progress(show_message := true) -> void:
	var data := saves.restore()
	if not data.is_empty():
		clock.minute = int(data.minute)
		clock.remainder = 0.0
		simulation.restore(data.settlement)
		logistics = Logistics.new()
		logistics.restore(data.get("frontier", {}))
	place_player(logistics.position)
	apply_daylight()
	if show_message:
		journal.feedback("Expedition restored." if not data.is_empty() else "No valid expedition save.")

func return_to_district() -> void:
	if not at_gate:
		return
	if not save_progress():
		journal.feedback("Could not save the expedition.")
		return
	get_tree().change_scene_to_file("res://world/lane.tscn")
