extends SceneTree

# Usage: godot --headless -s tools/sprint/bake.gd -- /tmp/run.json
func _initialize():
	var source = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var clip := Animation.new()
	clip.resource_name = "Sprint"
	clip.length = 21.0/24.0
	clip.step = 1.0/96.0
	clip.loop_mode = Animation.LOOP_LINEAR
	for key in source:
		var translate = key == "position"
		var bone = "DEF-spine" if translate else key
		var track = clip.add_track(Animation.TYPE_POSITION_3D if translate else Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath("Character/Skeleton3D:"+bone))
		for i in source[key].size():
			var v = source[key][i]
			if translate:
				clip.position_track_insert_key(track,i/96.0,Vector3(v[0],v[1],v[2]))
			else:
				clip.rotation_track_insert_key(track,i/96.0,Quaternion(v[0],v[1],v[2],v[3]).normalized())
	quit(ResourceSaver.save(clip,"res://actors/crepsley/Sprint.tres"))
