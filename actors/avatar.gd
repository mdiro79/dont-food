extends Node3D
var forms = preload("res://world/forms.gd").new()
var limbs := []
var phase := 0.0
var amount := 0.0

func _ready():
	forms.form(self,Vector3(0,0.017,0),Vector3(1.0,0.012,0.65),"513846",10)
	for side in [-1,1]:
		for leg in [true,false]:
			var pivot = Node3D.new()
			add_child(pivot)
			pivot.position = Vector3(side*(0.12 if leg else 0.29),0.68 if leg else 1.12,0)
			limbs.append(pivot)
			forms.form(pivot,Vector3(0,-0.23,0),Vector3(0.18,0.49,0.2),"59374a" if leg else "327b79",7)
			forms.form(pivot,Vector3(0,-0.53 if leg else -0.44,-0.04),Vector3(0.2,0.3 if leg else 0.17,0.3 if leg else 0.18),"322036",7)
	forms.form(self,Vector3(0,0.91,0),Vector3(0.80,0.56,0.60),"226775",8,0.72)
	forms.form(self,Vector3(0,1.15,0),Vector3(0.74,0.18,0.62),"ed9848",9)
	forms.form(self,Vector3(0,1.43,0),Vector3(0.65,0.58,0.6),"174052",9,0.84)
	forms.form(self,Vector3(0,1.78,0),Vector3(0.56,0.24,0.51),"286578",9,0.25)
	forms.form(self,Vector3(0,1.42,-0.26),Vector3(0.4,0.35,0.1),"241729")
	for side in [-1,1]:
		forms.form(self,Vector3(side*0.085,1.44,-0.32),Vector3(0.04,0.08,0.03),"ffdf85")
	forms.form(self,Vector3(0,0.93,0.26),Vector3(0.44,0.34,0.2),"87432e")
	forms.form(self,Vector3(0,1.01,0.28),Vector3(0.46,0.17,0.22),"c6723a")
	forms.form(self,Vector3(0,0.94,0.4),Vector3(0.09,0.1,0.03),"ffce61")

func step(distance,delta):
	phase += distance*TAU/1.65
	amount = move_toward(amount,1 if distance>0.001 else 0,delta*9)
	for i in 4:
		limbs[i].rotation.x = sin(phase)*0.58*amount*(1 if i in [0,3] else -1)
