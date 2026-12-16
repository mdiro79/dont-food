extends Resource

var id: String
var limit: int

func _init(key: String, cap: int):
	id = key
	limit = cap
