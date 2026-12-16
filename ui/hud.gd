extends CanvasLayer

var overlay = preload("res://ui/overlay.gd").new()

func _ready():
	add_child(overlay)
