extends RefCounted
var water := 78.0
var food := 84.0
var energy := 100.0

func tick(sprinting: bool, resting: bool):
	water = maxf(0,water-0.18)
	food = maxf(0,food-0.11)
	energy = clampf(energy+(-1.6 if sprinting else (1.0 if resting else 0.16)),0,100)

func consume(pack, id: String) -> bool:
	if id=="water" and water<100 and pack.take(id):
		water = minf(100,water+38)
		return true
	if id=="berries" and food<100 and pack.take(id):
		food = minf(100,food+32)
		return true
	return false
