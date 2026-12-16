extends Node3D
enum State { PATROL, CHASE, RETURN }
const HOME = Vector3(3.4,1.1,-7)
var state := State.PATROL
var elapsed := 0.0
var cooldown := 0.0

func _ready():
	position = HOME
	var f = preload("res://world/forms.gd").new()
	f.form(self,Vector3.ZERO,Vector3(0.7,0.68,0.65),"402048",7,0.42)
	f.form(self,Vector3(0,0,0.3),Vector3(0.41,0.1,0.12),"ffd76b",6)
	for side in [-1,1]:
		f.form(self,Vector3(side*0.49,0.17,0),Vector3(0.52,0.14,0.28),"8d477c",5).rotation.z = side*0.5

func advance(delta: float, target: Vector3, hidden_target: bool) -> float:
	elapsed += delta
	cooldown -= delta
	target.y = HOME.y
	var distance := target.distance_to(position)
	var close := not hidden_target and target.z < -4 and target.distance_to(HOME)<4.4
	if state==State.PATROL and close and distance<3.5:
		state = State.CHASE
	elif state==State.CHASE and not close:
		state = State.RETURN
	elif state==State.RETURN and position.distance_to(HOME)<0.2:
		state = State.PATROL
	var goal := HOME
	if state==State.PATROL:
		goal.z += sin(elapsed)*1.45
	elif state==State.CHASE:
		goal = target
	position = position.move_toward(goal,delta*1.95)
	position.y = HOME.y+sin(elapsed*3)*0.1
	if distance<0.92 and state==State.CHASE and cooldown<=0:
		cooldown = 1.6
		return 12
	return 0
