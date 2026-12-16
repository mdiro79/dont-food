extends RefCounted
var hp := 100.0
var xp := 50
var immunity := 0

func hit(value: float) -> bool:
	if immunity>0 or value<=0:
		return false
	hp -= value
	if hp>0:
		return false
	xp = maxi(0,xp-10)
	hp = 100
	immunity = 40
	return true
