extends RefCounted

signal tick
const RATE = 4
var minute := 300
var remainder := 0.0

func advance(seconds: float, paused := false):
	if paused:
		return
	remainder += seconds * RATE
	while remainder >= 1.0 - 0.000001:
		remainder -= 1.0
		minute += 1
		tick.emit()

func sunny() -> bool:
	return minute%1440 >= 360 and minute%1440 < 1080

func display() -> String:
	return "DAY %02d    %02d:%02d" % [1+minute/1440,minute/60%24,minute%60]
