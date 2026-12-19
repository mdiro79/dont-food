extends SceneTree

func _initialize():
	var service = preload("res://updater.gd").new("", "")
	var folder = ProjectSettings.globalize_path("user://").path_join("batch-"+str(OS.get_process_id()))
	DirAccess.make_dir_recursive_absolute(folder)
	var batch = []
	for i in 12:
		var file = folder.path_join(str(i))
		var src = file+".src"
		var data = str(i).repeat(i).to_utf8_buffer()
		var out = FileAccess.open(src,FileAccess.WRITE)
		out.store_buffer(data)
		out.close()
		batch.append({"url":"file://"+src.replace(" ","%20"),"file":file,"entry":{"size":data.size(),"sha":service.digest(data)}})
	var ok = service.fetch_batch(batch)
	batch[2].entry.sha = batch[3].entry.sha
	var rejected = not service.fetch_batch(batch)
	for job in batch:
		DirAccess.remove_absolute(job.file)
		DirAccess.remove_absolute(job.file+".src")
	DirAccess.remove_absolute(folder)
	print("Batch verified: ",ok,"  Corruption rejected: ",rejected)
	quit(0 if ok and rejected else 1)
