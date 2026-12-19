extends Node3D

# The source is in a relaxed stance, facing +Z. Apply joint deltas in rest-space axes.
@onready var rig: Skeleton3D = $Larten/Character/Skeleton3D
var joints := {}
var phase := 0.0
var blend := 0.0
var clock := 0.0
var running := 0.0
var airborne := 0.0
var landing := 0.0
@onready var walk: Animation = $Larten/AnimationPlayer.get_animation("InPlace")
const CALM: Animation = preload("res://actors/crepsley/Calm.tres")
const ALERT: Animation = preload("res://actors/crepsley/Alert.tres")
var calm_tracks := {}
var alert_tracks := {}
var still_time := 0.0
var alert_time := 0.0
var alert_weight := 0.0
const SPRINT: Animation = preload("res://actors/crepsley/Sprint.tres")
const SPRINT_STRIDE = 4.2 * 21.0 / 24.0
var walk_tracks := {}
var sprint_tracks := {}
const WALK_STRIDE = 36 * 0.021 * 1.46
var was_in_air := false
var shadow: MeshInstance3D

func _ready():
	for piece in [rig.get_node("Portrait"),rig.get_node("Costume")]:
		var source: StandardMaterial3D = piece.mesh.surface_get_material(0)
		var cloth := ShaderMaterial.new()
		cloth.shader = preload("res://actors/crepsley/cloth.gdshader")
		cloth.set_shader_parameter("portrait",piece.name == &"Portrait")
		cloth.set_shader_parameter("atlas",source.albedo_texture)
		cloth.set_shader_parameter("normals",source.normal_texture)
		cloth.set_shader_parameter("surface",source.roughness_texture)
		piece.set_surface_override_material(0,cloth)
	for i in rig.get_bone_count():
		var axes = rig.get_bone_global_rest(i).basis.get_rotation_quaternion()
		joints[rig.get_bone_name(i)] = [i, rig.get_bone_rest(i).basis.get_rotation_quaternion()*axes.inverse(), axes]
	calm_tracks = map_tracks(CALM)
	alert_tracks = map_tracks(ALERT)
	walk_tracks = map_tracks(walk)
	sprint_tracks = map_tracks(SPRINT)
	shadow = MeshInstance3D.new()
	shadow.mesh = PlaneMesh.new()
	shadow.mesh.size = Vector2(1.05,0.82)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position.y = 0.015
	shadow.material_override = ShaderMaterial.new()
	shadow.material_override.shader = preload("res://actors/contact.gdshader")
	add_child(shadow)
	step(0.0,0.0)

func turn(bone: String, delta_rotation: Quaternion):
	var joint = joints[bone]
	rig.set_bone_pose_rotation(joint[0],joint[1]*delta_rotation*joint[2])

# The contact segment travels back by exactly the distance covered by the body.
# The return path eases through the knee lift before the next heel strike.
func step(distance: float, delta: float, flying := false, vertical := 0.0):
	rig.reset_bone_poses()
	clock += delta
	var speed := distance/maxf(delta,0.00001)
	running = move_toward(running,smoothstep(1.7,4.15,speed),delta*3.5)
	var stride := lerpf(WALK_STRIDE,SPRINT_STRIDE,running)
	if not flying:
		phase = fposmod(phase+distance/stride,1.0)
	if was_in_air and not flying:
		landing = 1.0
	was_in_air = flying
	landing = maxf(0,landing-delta*4.8)
	airborne = move_toward(airborne,1.0 if flying else 0.0,delta*9)
	blend = move_toward(blend,clampf(speed/0.88,0,1),delta*8)
	# After one quiet cycle, look around once, then leave two quiet cycles.
	still_time = still_time + delta if speed < .04 and not flying else 0.0
	var look := fposmod(still_time, CALM.length*2.0 + ALERT.length) - CALM.length
	if look >= 0.0 and look < ALERT.length:
		alert_time = look
		alert_weight = smoothstep(0.0,.62,look)*smoothstep(0.0,.62,ALERT.length-look)
	else:
		alert_weight = move_toward(alert_weight,0.0,delta*3.0)
	var gait := blend*(1-airborne)
	if running == 1.0 and gait == 1.0:
		$Larten.position = Vector3.ZERO
		apply_clip(SPRINT,sprint_tracks,phase*SPRINT.length,1.0)
		return
	var swing := cos(phase*TAU)*gait
	var compression := sin(landing*PI)*0.13
	var breathing := sin(clock*2.35)
	# One stride spans 36 frames at 24 fps. Position advances with actual travel.
	var stance := lerpf(0.55,0.36,running)
	var dip := gait*lerpf(0.033+0.016*cos((phase-0.015)*TAU*2),0.101+0.056*cos((phase-0.025)*TAU*2),running)
	var sway := sin(phase*TAU)*gait*(1-running)
	$Larten.position = Vector3(0.025*sway-0.046*swing*(1.0-running),-dip-compression,0)
	var lean := 0.008*breathing+gait*(-0.014+0.24*running)+compression*1.6+0.18*airborne
	var twist := -swing*(0.105+0.1*running)
	turn("DEF-spine.001",Quaternion(Vector3.UP,twist*0.4)*Quaternion(Vector3.RIGHT,lean*0.45))
	turn("DEF-spine.003",Quaternion(Vector3.UP,twist*0.6)*Quaternion(Vector3.RIGHT,lean*0.55)*Quaternion(Vector3.BACK,-0.058*swing-0.020*sway))
	turn("DEF-spine.004",Quaternion(Vector3.UP,-twist*0.48)*Quaternion(Vector3.RIGHT,-lean*0.5+0.137*gait)*Quaternion(Vector3.BACK,-0.119*swing-0.022*sway))
	turn("DEF-spine.006",Quaternion(Vector3.UP,-twist*0.47)*Quaternion(Vector3.RIGHT,-lean*0.41-0.03-0.137*gait+0.009*gait*sin(phase*TAU*2))*Quaternion(Vector3.BACK,0.098*swing+0.028*sway))
	for side in [-1,1]:
		var suffix := ".L" if side==1 else ".R"
		var t := fposmod(phase+(0.5 if side<0 else 0.0),1.0)
		var u := clampf((t-stance)/(1.0-stance),0,1)
		var arc := sin(u*PI)
		var z := (stance*0.5-t)*stride if t<stance else stance*stride*(smoothstep(0.0,1.0,u)-0.5)
		z += (1.0-running)*(-0.027+0.058*smoothstep(0.44,stance,t)*(1.0-smoothstep(0.0,0.2,u))-0.001*sin(u*TAU)*arc+0.016*smoothstep(0.48,0.76,u)*(1.0-smoothstep(0.82,1.0,u)))
		var heel := smoothstep(0.67,0.93,u) if t>=stance else 1.0-smoothstep(0.0,0.09,t)
		var push := smoothstep(0.85*stance,stance,t)*(1.0-smoothstep(0.23,0.77,u))
		var toe := gait*(push*(0.79+0.02*running)-heel*0.28+arc*0.30*(1-u))+0.26*airborne
		var lift := arc*(0.072+running*0.24)*(1+0.45*cos(PI*u))
		lift += push*0.09+heel*0.011
		var height := 0.884-dip-lift*blend-compression
		var tuck := 1.0-smoothstep(0.0,7.0,-vertical)
		height = lerpf(height,0.68-(0.30 if side>0 else 0.14)*tuck,airborne)
		z = lerpf(z*blend-0.014,side*(0.14+0.17*tuck),airborne)
		var bend := acos(clampf(Vector2(z,height).length()/0.897,0,1))
		var thigh := -atan2(z,height)-bend+0.062
		var shin := -atan2(z,height)+bend-0.100
		var roll: float = -side*0.137*blend - 0.036*sway + 0.066*swing*(1.0-running)
		var upper := Quaternion(Vector3.RIGHT,thigh)*Quaternion(Vector3.BACK,roll)
		var lower := Quaternion(Vector3.RIGHT,shin)*Quaternion(Vector3.BACK,roll*0.77)
		turn("DEF-thigh"+suffix,upper)
		turn("DEF-shin"+suffix,upper.inverse()*lower)
		turn("DEF-foot"+suffix,lower.inverse()*Quaternion(Vector3.RIGHT,toe))
		turn("DEF-toe"+suffix,Quaternion(Vector3.RIGHT,-toe*0.35))
		var drive := cos(t*TAU+0.15)*gait
		# Bring the leading hand in toward the belt, then open the elbow on the return.
		var reach_out := (0.074*cos(t*TAU) + 0.035*sin(t*TAU) - 0.060*cos(t*TAU*2) + 0.035)*gait*(1-running)
		var arm: float = drive*(0.327+0.423*running)+0.09+0.27*running+side*0.59*airborne
		turn("DEF-upper_arm"+suffix,Quaternion(Vector3.RIGHT,arm)*Quaternion(Vector3.BACK,-side*(0.201-0.017*drive-reach_out-0.12*running-0.44*airborne)))
		turn("DEF-forearm"+suffix,Quaternion(Vector3.RIGHT,-0.18-1.10*running-0.33*airborne+0.10*drive))
		turn("DEF-hand"+suffix,Quaternion(Vector3.RIGHT,0.17*drive+0.28*maxf(0,-drive)*(1-running)))

	# Both clips start with left foot contact. Never apply the captured travel
	# twice: the CharacterBody owns translation and the clips stay in place.
	var idle := (1.0-airborne)*(1.0-landing)
	if gait < 1.0 and idle > 0.0:
		apply_clip(CALM,calm_tracks,fposmod(clock,CALM.length),idle)
		if alert_weight > 0.0:
			apply_clip(ALERT,alert_tracks,alert_time,idle*alert_weight)
	$Larten.position *= (1.0-gait)*(1.0-idle)
	if gait <= 0.0:
		return
	var sprint_weight := gait*running
	if sprint_weight < 1.0:
		var frame := 22.0 + phase * 36.0
		var seam := smoothstep(55.0,58.0,frame)
		apply_clip(walk,walk_tracks,frame/24.0,(gait-sprint_weight)/(1.0-sprint_weight),seam)
	if sprint_weight > 0.0:
		apply_clip(SPRINT,sprint_tracks,phase*SPRINT.length,sprint_weight)

func map_tracks(clip: Animation) -> Dictionary:
	var result := {}
	for track in clip.get_track_count():
		var path := clip.track_get_path(track)
		if path.get_subname_count() == 1:
			var index := rig.find_bone(path.get_subname(0))
			if index >= 0:
				result[track] = index
	return result

func apply_clip(clip: Animation, tracks: Dictionary, time: float, weight: float, seam := 0.0):
	for track in tracks:
		var bone: int = tracks[track]
		match clip.track_get_type(track):
			Animation.TYPE_ROTATION_3D:
				var q := clip.rotation_track_interpolate(track,time)
				if seam > 0:
					q = q.slerp(clip.rotation_track_interpolate(track,time-1.5),seam)
				rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone).slerp(q,weight))
			Animation.TYPE_POSITION_3D:
				var pos := clip.position_track_interpolate(track,time)
				if seam > 0:
					pos = pos.lerp(clip.position_track_interpolate(track,time-1.5),seam)
				rig.set_bone_pose_position(bone,rig.get_bone_pose_position(bone).lerp(pos,weight))
