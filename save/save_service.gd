extends RefCounted

const VERSION = 1
var path: String
var locked := false

func _init(slot := "user://crossing.json"):
	path = ProjectSettings.globalize_path(slot)

func valid(d: Dictionary) -> bool:
	if d.get("version")!=VERSION or d.get("region")!="crossing" or d.get("actor")!="larten":
		return false
	for k in ["minute","count","xp","immunity","water","food","energy","hp","x","y","z","harvest"]:
		if typeof(d.get(k)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(d[k]):
			return false
	for k in ["minute","count","xp","immunity","harvest"]:
		if d[k]<0 or d[k]!=floor(d[k]) or d[k]>2147483647:
			return false
	for k in ["water","food","energy","hp"]:
		if d[k]<0 or d[k]>100:
			return false
	if d.hp<=0 or d.count>3 or d.immunity>40 or abs(d.x)>12 or abs(d.z)>20 or d.y < -2 or d.y>4:
		return false
	if not d.get("items") is Dictionary or d.items.size()!=3:
		return false
	var bag = preload("res://survival/inventory.gd").new()
	for key in bag.items:
		var n = d.items.get(key)
		if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or n!=floor(n) or n<0 or n>bag.definitions[key].limit:
			return false
		bag.items[key] = int(n)
	return bag.total()<=bag.CAPACITY

func read_file(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var json = JSON.new()
	if json.parse(FileAccess.get_file_as_string(file))!=OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if d.has("version") and d.version!=VERSION:
		locked = true
		return {}
	return d if valid(d) else {}

func restore() -> Dictionary:
	locked = false
	var d = read_file(path)
	if d.is_empty() and not locked:
		d = read_file(path+".bak")
	return d

func save(d: Dictionary) -> bool:
	var old = read_file(path)
	if locked or not valid(d):
		return false
	var tmp := path+".tmp"
	var file = FileAccess.open(tmp,FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(d))
	file.close()
	if read_file(tmp).is_empty():
		return false
	if not old.is_empty() and DirAccess.copy_absolute(path,path+".bak")!=OK:
		return false
	return DirAccess.rename_absolute(tmp,path)==OK
