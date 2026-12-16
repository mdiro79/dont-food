extends RefCounted

var move := Vector2.ZERO
var touch_move := Vector2.ZERO
var sprint := false
var interact := false
var jump := false
var stick := -1
var look := -1
var origin := Vector2.ZERO

func sample():
	move = (Input.get_vector("left","right","forward","back") + touch_move).limit_length()
	sprint = Input.is_action_pressed("sprint") or touch_move.length() > 0.94

func touch(event, size: Vector2) -> Vector2:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(size - Vector2(220,90)) < 54:
				jump = true
			elif event.position.x < size.x * 0.45 and stick == -1:
				stick = event.index
				origin = event.position
			elif event.position.distance_to(size - Vector2(90,90)) < 66:
				interact = true
			elif look == -1:
				look = event.index
		elif event.index == stick:
			stick = -1
			touch_move = Vector2.ZERO
		elif event.index == look:
			look = -1
	elif event is InputEventScreenDrag:
		if event.index == stick:
			touch_move = ((event.position-origin)/84.0).limit_length()
		elif event.index == look:
			return event.relative
	return Vector2.ZERO
