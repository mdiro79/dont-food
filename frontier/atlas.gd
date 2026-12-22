extends RefCounted

const SEED := 712451
const TILE := 120
const DISTANCE := 480
const COLUMNS := 4
const ROWS := 3
const MIN_EDGE := -120.0
const MAX_X := 1680.0
const MAX_Z := 1200.0
const SITES_PER_TILE := 6
const TOWN_NAMES := [
	"Ravenhurst", "Ashford", "Firwatch", "Saltmere",
	"Millbank", "Stonecross", "Highfell", "Greyhaven",
	"Redbank", "Emberwell", "Cinderpass", "Duneshore",
]
const BIOMES := ["meadow", "forest", "highland", "coast", "badlands", "dunes"]
const GOODS := ["wood", "stone", "clay", "ore", "fiber", "boards", "brick", "iron", "cloth"]
const RAW := ["wood", "stone", "clay", "ore", "fiber"]
const PALETTES := {
	"meadow": [Color("79944c"), Color("d2c49b"), Color("72573f")],
	"forest": [Color("466d43"), Color("aba16c"), Color("624f37")],
	"highland": [Color("77827c"), Color("aaaa93"), Color("4a565e")],
	"coast": [Color("86a28a"), Color("d5bd85"), Color("426e70")],
	"badlands": [Color("aa7252"), Color("d39163"), Color("8c4135")],
	"dunes": [Color("c9a96f"), Color("e1c08c"), Color("b47440")],
}
const REGION_BIOMES := [
	"meadow", "forest", "forest", "coast",
	"meadow", "forest", "highland", "coast",
	"badlands", "badlands", "highland", "dunes",
]
const MATERIALS := {
	"meadow": ["wood", "fiber", "clay"], "forest": ["wood", "wood", "fiber", "stone"],
	"highland": ["stone", "ore", "ore", "fiber"], "coast": ["clay", "clay", "fiber", "stone"],
	"badlands": ["clay", "stone", "ore"], "dunes": ["stone", "ore", "fiber"],
}

var noise := FastNoiseLite.new()

func _init() -> void:
	noise.seed = SEED
	noise.frequency = 0.008

static func center(town: int) -> Vector2:
	@warning_ignore("integer_division")
	return Vector2((town % COLUMNS) * DISTANCE + 60, (town / COLUMNS) * DISTANCE + 60)

static func tile_at(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / TILE), floori(point.y / TILE))

static func point_of(tile: Vector2i) -> Vector2:
	return Vector2(tile * TILE)

static func inside(point: Vector2) -> bool:
	return point.x >= MIN_EDGE and point.y >= MIN_EDGE and point.x < MAX_X and point.y < MAX_Z

static func nearest_town(point: Vector2) -> int:
	var column := clampi(roundi((point.x - 60) / DISTANCE), 0, COLUMNS - 1)
	var row := clampi(roundi((point.y - 60) / DISTANCE), 0, ROWS - 1)
	return row * COLUMNS + column

static func biome(point: Vector2) -> String:
	return REGION_BIOMES[nearest_town(point)]

static func road_distance(point: Vector2) -> float:
	var town := center(nearest_town(point))
	return minf(absf(point.x - town.x), absf(point.y - town.y))

static func river_x(z: float) -> float:
	return 300.0 + 17.0 * sin(z * 0.016)

static func river_distance(point: Vector2) -> float:
	return absf(point.x - river_x(point.y))

func height(point: Vector2) -> float:
	var town_distance := point.distance_to(center(nearest_town(point)))
	var flatness := smoothstep(25.0, 60.0, town_distance) * smoothstep(6.0, 28.0, road_distance(point))
	# Smooth the elevation across biome boundaries while retaining flatter roads and squares.
	var amplitude := 4.0 + 12.0 * smoothstep(450.0, 1050.0, point.x)
	var valley := 4.0 * (1.0 - smoothstep(5.5, 16.0, river_distance(point)))
	return noise.get_noise_2dv(point) * amplitude * flatness - valley

static func identifier(tile: Vector2i, index: int) -> String:
	return "%d:%d:%d" % [tile.x, tile.y, index]

static func decode(id: String) -> Vector3i:
	var parts := id.split(":")
	if parts.size() != 3 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return Vector3i(0, 0, -1)
	return Vector3i(int(parts[0]), int(parts[1]), int(parts[2]))

static func site(tile: Vector2i, index: int) -> Dictionary:
	if index < 0 or index >= SITES_PER_TILE or not inside(point_of(tile) + Vector2.ONE):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + (tile.x + 2) * 3119 + (tile.y + 2) * 6827 + index * 39109
	var point := point_of(tile) + Vector2(rng.randf_range(9, TILE - 9), rng.randf_range(9, TILE - 9))
	if road_distance(point) < 10 or river_distance(point) < 19 or point.distance_to(center(nearest_town(point))) < 39:
		return {}
	var types: Array = MATERIALS[biome(point)]
	var good: String = types[rng.randi_range(0, types.size() - 1)]
	return {"id": identifier(tile, index), "point": point, "good": good, "capacity": 4 + rng.randi_range(0, 3)}

static func site_by_id(id: String) -> Dictionary:
	var key := decode(id)
	if identifier(Vector2i(key.x, key.y), key.z) != id:
		return {}
	return site(Vector2i(key.x, key.y), key.z)

static func contract_site(town: int, good: String, exhausted: Dictionary, reserved: Dictionary) -> Dictionary:
	var origin := center(town)
	var tile := tile_at(origin)
	var closest := 1.0e9
	var result := {}
	for z in range(tile.y - 2, tile.y + 3):
		for x in range(tile.x - 2, tile.x + 3):
			for index in SITES_PER_TILE:
				var resource := site(Vector2i(x, z), index)
				if resource.is_empty() or resource.good != good:
					continue
				var distance: float = origin.distance_squared_to(resource.point)
				if resource.capacity - exhausted.get(resource.id, 0) - reserved.get(resource.id, 0) >= 3 and distance < closest:
					closest = distance
					result = resource
	return result
