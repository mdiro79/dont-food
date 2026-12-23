extends RefCounted

# Adapted from fdemir/real-controller character.gd for Larten's input and rig.
static func target(camera_basis: Basis, input_dir: Vector2, sprinting: bool) -> Vector3:
	var input_strength := minf(input_dir.length(), 1.0)
	var direction := (camera_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var current_speed := 4.75 if sprinting else 1.08
	return direction * current_speed * input_strength

static func facing(yaw: float, motion: Vector3, delta: float) -> float:
	var target_yaw := atan2(-motion.x, -motion.z)
	return lerp_angle(yaw, target_yaw, 1.0 - exp(-15.0 * delta))
