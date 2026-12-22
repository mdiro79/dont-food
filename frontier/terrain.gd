extends Node3D

const Atlas = preload("res://frontier/atlas.gd")
const SEGMENTS := 24
const RESOURCE_COLORS := {
	"wood": Color("785232"), "stone": Color("9b9b93"), "clay": Color("be694c"),
	"ore": Color("5e7189"), "fiber": Color("ccd473"),
}
var atlas := Atlas.new()
var loaded := {}
var last_tile := Vector2i(999, 999)
var terrain_material := StandardMaterial3D.new()
var materials := {}
var workers := {}

func _ready() -> void:
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 1.0

func update_tiles(point: Vector2) -> void:
	var tile := Atlas.tile_at(point)
	if tile == last_tile:
		return
	last_tile = tile
	for key in loaded.keys():
		if absi(key.x - tile.x) > 1 or absi(key.y - tile.y) > 1:
			loaded[key].queue_free()
			loaded.erase(key)
	for z in range(tile.y - 1, tile.y + 2):
		for x in range(tile.x - 1, tile.x + 2):
			var key := Vector2i(x, z)
			if not loaded.has(key) and Atlas.inside(Atlas.point_of(key) + Vector2.ONE):
				loaded[key] = build_tile(key)

func build_tile(tile: Vector2i) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "Tile_%d_%d" % [tile.x, tile.y]
	var origin := Atlas.point_of(tile)
	chunk.position = Vector3(origin.x, 0, origin.y)
	add_child(chunk)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step_size := float(Atlas.TILE) / SEGMENTS
	for z in SEGMENTS + 1:
		for x in SEGMENTS + 1:
			var local := Vector2(x, z) * step_size
			var point := origin + local
			var colors: Array = Atlas.PALETTES[Atlas.biome(point)]
			var road := 1.0 - smoothstep(2.5, 6.5, Atlas.road_distance(point))
			var tint: Color = colors[0].lerp(colors[1], road)
			tint = tint.lightened(atlas.noise.get_noise_2dv(point * 4.0) * 0.18)
			surface.set_color(tint)
			surface.add_vertex(Vector3(local.x, atlas.height(point), local.y))
	for z in SEGMENTS:
		for x in SEGMENTS:
			var a := z * (SEGMENTS + 1) + x
			var c := a + SEGMENTS + 1
			for index in [a, a + 1, c, a + 1, c + 1, c]:
				surface.add_index(index)
	surface.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = surface.commit()
	land.material_override = terrain_material
	chunk.add_child(land)
	land.create_trimesh_collision()
	add_landmarks(chunk, tile)
	add_river(chunk, origin)
	return chunk

func add_river(chunk: Node3D, origin: Vector2) -> void:
	if origin.x != 240:
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SEGMENTS:
		var z0 := origin.y + i * 5.0
		var z1 := z0 + 5.0
		var a := Atlas.river_x(z0) - origin.x
		var b := Atlas.river_x(z1) - origin.x
		var left := Vector3(a - 8.5, -2.0, z0 - origin.y)
		var right := Vector3(a + 8.5, -2.0, z0 - origin.y)
		var far_left := Vector3(b - 8.5, -2.0, z1 - origin.y)
		var far_right := Vector3(b + 8.5, -2.0, z1 - origin.y)
		for point in [left, right, far_left, right, far_right, far_left]:
			surface.add_vertex(point)
	surface.generate_normals()
	add_mesh(chunk, surface.commit(), Vector3.ZERO, Color("537c91"))
	for row in Atlas.ROWS:
		var z := Atlas.center(row * Atlas.COLUMNS).y
		if z < origin.y or z >= origin.y + Atlas.TILE:
			continue
		var local := Vector3(Atlas.river_x(z) - origin.x, -0.21, z - origin.y)
		add_box(chunk, local, Vector3(38, 0.44, 8.4), Color("86654a"), true)
		for side in [-1, 1]:
			add_box(chunk, local + Vector3(0, 0.62, side * 4.0), Vector3(36, 0.72, 0.22), Color("564137"), true)
		for offset in [-9, 9]:
			add_box(chunk, local + Vector3(offset, -2.5, 0), Vector3(1.0, 4.8, 6), Color("716c65"), true)

func add_landmarks(chunk: Node3D, tile: Vector2i) -> void:
	var origin := Atlas.point_of(tile)
	var town := Atlas.nearest_town(origin + Vector2(60, 60))
	if Atlas.tile_at(Atlas.center(town)) == tile:
		add_town(chunk, town)
	var rng := RandomNumberGenerator.new()
	rng.seed = Atlas.SEED + (tile.x + 2) * 7211 + (tile.y + 2) * 293
	for i in Atlas.SITES_PER_TILE:
		var site := Atlas.site(tile, i)
		if site.is_empty():
			continue
		var point: Vector2 = site.point
		var local := point - origin
		var base := Vector3(local.x, atlas.height(point), local.y)
		var color: Color = RESOURCE_COLORS[site.good]
		if site.good == "wood":
			add_tree(chunk, base, 1.25, Atlas.biome(point))
		else:
			var rock := SphereMesh.new()
			rock.radius = 0.82
			rock.height = 1.12
			rock.radial_segments = 6
			rock.rings = 3
			add_mesh(chunk, rock, base + Vector3.UP * 0.30, color)
	for i in 28:
		var local := Vector2(rng.randf_range(3, Atlas.TILE - 3), rng.randf_range(3, Atlas.TILE - 3))
		var point := origin + local
		if Atlas.road_distance(point) < 9 or Atlas.river_distance(point) < 17 or point.distance_to(Atlas.center(town)) < 46:
			continue
		var size := rng.randf_range(0.65, 1.4)
		var biome := Atlas.biome(point)
		var base := Vector3(local.x, atlas.height(point), local.y)
		if biome == "forest" or (biome in ["meadow", "coast"] and i % 3 == 0):
			add_tree(chunk, base, size, biome)
		else:
			add_box(chunk, base + Vector3.UP * (0.12 * size), Vector3(0.85, 0.32, 0.66) * size,
				Atlas.PALETTES[biome][2], false)

func add_tree(chunk: Node3D, base: Vector3, size: float, biome: String) -> void:
	add_box(chunk, base + Vector3.UP * size, Vector3(0.42, 2.0, 0.42) * size, Color("614833"), false)
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = size * 1.2
	crown.height = 2.8 * size
	crown.radial_segments = 6
	var color: Color = Atlas.PALETTES[biome][0]
	add_mesh(chunk, crown, base + Vector3.UP * (2.8 * size), color.darkened(0.16))

func add_town(chunk: Node3D, town: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Atlas.SEED + town * 125
	var biome: String = Atlas.REGION_BIOMES[town]
	var palette: Array = Atlas.PALETTES[biome]
	for x in [-1, 1]:
		for z in [-1, 1]:
			for i in 3:
				var p := Vector3(60 + x * (13 + i * 10), 0, 60 + z * (16 + (i % 2) * 11))
				p.y = atlas.height(Atlas.center(town) + Vector2(p.x - 60, p.z - 60))
				var size := Vector3(rng.randf_range(6, 8), rng.randf_range(4, 8), rng.randf_range(7, 9))
				add_box(chunk, p + Vector3.UP * size.y * 0.5, size, palette[1].darkened(i * 0.07), true)
				if biome in ["badlands", "dunes"]:
					add_box(chunk, p + Vector3.UP * size.y, Vector3(size.x + 0.45, 0.46, size.z + 0.45), palette[2], false)
				else:
					var roof := CylinderMesh.new()
					roof.radial_segments = 4
					roof.top_radius = 0.0
					roof.bottom_radius = size.x * 0.82
					roof.height = 2.8
					var hip := add_mesh(chunk, roof, p + Vector3.UP * (size.y + 1.3), palette[2])
					hip.rotation.y = PI / 4.0
				add_box(chunk, p + Vector3(x * (-size.x * 0.5 - 0.025), 1.2, 0), Vector3(0.06, 2.4, 1.2), palette[2], false)
				for row in range(3, int(size.y), 2):
					add_box(chunk, p + Vector3(0, row, -z * (size.z * 0.5 + 0.03)), Vector3(2.2, 0.65, 0.08), Color("483d39"), false)
	var tower_height := 8.0 + town % 4
	add_box(chunk, Vector3(51, tower_height * 0.5, 51), Vector3(5, tower_height, 5), palette[2], true)
	add_box(chunk, Vector3(51, tower_height, 51), Vector3(5.6, 0.55, 5.6), palette[1], false)
	add_box(chunk, Vector3(64, 0.6, 60), Vector3(2.1, 1.2, 1.0), palette[2], true)
	signpost(chunk, Atlas.TOWN_NAMES[town], Vector3(64, 2.2, 60))
	var destinations := [
		[town - Atlas.COLUMNS, Vector3(64, 1.8, 29)],
		[town + Atlas.COLUMNS, Vector3(56, 1.8, 91)],
		[town - 1 if town % Atlas.COLUMNS != 0 else -1, Vector3(29, 1.8, 56)],
		[town + 1 if town % Atlas.COLUMNS != Atlas.COLUMNS - 1 else -1, Vector3(91, 1.8, 64)],
	]
	for destination in destinations:
		if destination[0] >= 0 and destination[0] < Atlas.TOWN_NAMES.size():
			var post: Vector3 = destination[1]
			add_box(chunk, post - Vector3.UP * 0.9, Vector3(0.18, 1.8, 0.18), palette[2], false)
			signpost(chunk, "%s · %d m" % [Atlas.TOWN_NAMES[destination[0]], Atlas.DISTANCE - 31], post)

	if town == 0:
		signpost(chunk, "Lower District gate", Vector3(60, 2.0, 75))

func signpost(parent: Node3D, title: String, location: Vector3) -> void:
	var sign := Label3D.new()
	sign.text = title
	sign.position = location
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size = 0.012
	sign.font_size = 44
	sign.outline_size = 9
	parent.add_child(sign)

func add_box(parent: Node3D, location: Vector3, size: Vector3, color: Color, solid: bool) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := add_mesh(parent, mesh, location, color)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		item.add_child(body)

func add_mesh(parent: Node3D, mesh: Mesh, location: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = location
	if not materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		materials[color] = material
	node.material_override = materials[color]
	parent.add_child(node)
	return node

func update_workers(data, minute: float, viewer: Vector2) -> void:
	var visible := {}
	for town in Atlas.TOWN_NAMES.size():
		var center := Atlas.center(town)
		for index in data.WORKERS.size():
			var id := "%d:%d" % [town, index]
			var home := center + Vector2(6.7, -2.0 + index * 3.0)
			var point := home
			var order: Dictionary = data.contracts.get(id, {})
			if not order.is_empty() and not order.complete:
				var site := Atlas.site_by_id(order.site)
				var progress := clampf((minute - order.start) / (order.due - order.start), 0.0, 1.0)
				var destination: Vector2 = site.point
				var offset := destination - center
				var turn := center + (Vector2(offset.x, 0) if absf(offset.x) > absf(offset.y) else Vector2(0, offset.y))
				var leg := 1.0 - absf(2.0 * progress - 1.0)
				point = home.lerp(turn, leg * 2.0) if leg < 0.5 else turn.lerp(destination, leg * 2.0 - 1.0)
			if point.distance_squared_to(viewer) > 105.0 * 105.0:
				continue
			visible[id] = true
			if not workers.has(id):
				workers[id] = make_worker(data.WORKERS[index], index)
			workers[id].position = Vector3(point.x, atlas.height(point), point.y)
	for id in workers.keys():
		if not visible.has(id):
			workers[id].queue_free()
			workers.erase(id)

func make_worker(display_name: String, index: int) -> Node3D:
	var figure := Node3D.new()
	add_child(figure)
	var coat := CapsuleMesh.new()
	coat.radius = 0.26
	coat.height = 1.18
	coat.radial_segments = 8
	coat.rings = 4
	add_mesh(figure, coat, Vector3(0, 0.80, 0), Color("286660") if index == 0 else Color("944e41"))
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.34
	head.radial_segments = 8
	head.rings = 4
	add_mesh(figure, head, Vector3(0, 1.45, 0), Color("cda880"))
	signpost(figure, display_name, Vector3(0, 1.92, 0))
	return figure

func update_depots(data) -> void:
	for town in Atlas.TOWN_NAMES.size():
		var tile := Atlas.tile_at(Atlas.center(town))
		if not loaded.has(tile):
			continue
		var chunk: Node3D = loaded[tile]
		var prior := chunk.get_node_or_null("PlayerDepot")
		var estate: Dictionary = data.estates.get(str(town), {})
		if not estate.get("built", false):
			if prior:
				prior.free()
			continue
		if prior:
			continue
		var building := Node3D.new()
		building.name = "PlayerDepot"
		chunk.add_child(building)
		building.position = Vector3(83, 0, 68)
		add_box(building, Vector3(0, 1.5, 0), Vector3(5, 3, 4), Color("a37957"), true)
		add_box(building, Vector3(0, 3.06, 0), Vector3(5.5, 0.4, 4.5), Color("3b514e"), false)
		signpost(building, "Larten's depot", Vector3(0, 3.65, 0))
