extends RefCounted

signal changed
const Item = preload("res://survival/item_def.gd")
const CAPACITY = 8
var definitions := {}
var items := {"water":0,"berries":0,"wood":0}

func _init():
	for id in items:
		definitions[id] = Item.new(id,6 if id=="wood" else 4)

func total() -> int:
	return items.water+items.berries+items.wood

func add(id: String, amount := 1) -> bool:
	if not items.has(id) or amount<=0 or items[id]+amount>definitions[id].limit or total()+amount>CAPACITY:
		return false
	items[id] += amount
	changed.emit()
	return true

func take(id: String) -> bool:
	if not items.has(id) or items[id]<=0:
		return false
	items[id] -= 1
	changed.emit()
	return true
