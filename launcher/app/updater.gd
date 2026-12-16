extends RefCounted

const API = "https://api.github.com/repos/mdiro79/dont-food/"
const RAW = "https://raw.githubusercontent.com/mdiro79/dont-food/"
const BRANCH = "main"
const LIMIT = 32 * 1024 * 1024
var client := OS.get_environment("SystemRoot").path_join("System32/curl.exe") if OS.get_name()=="Windows" else "/usr/bin/curl"
var engine: String
var home: String

func _init(binary, storage):
	engine = binary
	home = storage

func request(url: String, args: Array, output: Array) -> int:
	# Ignore curlrc so credentials and local settings cannot change the request.
	return OS.execute(client, ["-q","--fail","--silent","--connect-timeout","8","--max-time","120","--user-agent","DontFood/0.1.3"] + args + [url],output)

func api(endpoint):
	var output = []
	var result = request(API+endpoint,["--max-time","14"],output)
	if result != 0 or output.is_empty():
		return {}
	var response = JSON.parse_string(output[0])
	return response if response is Dictionary else {}

func digest(data: PackedByteArray):
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA1)
	var header = ("blob "+str(data.size())).to_utf8_buffer()
	header.append(0)
	ctx.update(header)
	if data.size():
		ctx.update(data)
	return ctx.finish().hex_encode()

func allowed(path: String):
	var parts = path.split("/")
	if parts[0] in ["docs","launcher","qa","tests",".agents",".github","playtest"]:
		return false
	for part in parts:
		if part.is_empty() or part.begins_with(".") or not part.is_valid_filename() or part.ends_with(".") or part.ends_with(" "):
			return false
	return path.get_extension().to_lower() not in ["exe","cmd","bat","dll","ps1","com","lnk","gdextension","pck","md"]

func install(current: String):
	var commit = api("commits/"+BRANCH)
	var sha = str(commit.get("sha",""))
	if sha.length()!=40 or not sha.is_valid_hex_number(false):
		return "دریافت نسخه ناموفق بود. اتصال یا محدودیت درخواست‌های گیت‌هاب را بررسی کن."
	if current.get_file()==sha:
		return "آخرین نسخه را داری."
	var tree = api("git/trees/"+sha+"?recursive=1")
	if tree.get("truncated",true) or not tree.has("tree"):
		return "فهرست فایل‌ها کامل نیست."
	var dest = home.path_join(sha)
	if DirAccess.dir_exists_absolute(dest):
		return [dest]
	var stage = home.path_join("stage-"+str(Time.get_ticks_usec())+"-"+str(OS.get_process_id()))
	var used = {}
	var total = 0
	for entry in tree.tree:
		var path = entry.path
		if entry.type!="blob" or not allowed(path):
			continue
		total += entry.size
		if used.has(path.to_lower()) or entry.mode=="120000" or entry.size>LIMIT or total>256*1024*1024:
			return "فایل ناسازگار یا بیش از حد بزرگ است."
		used[path.to_lower()] = true
		var data = PackedByteArray()
		var old = current.path_join(path)
		if FileAccess.file_exists(old):
			data = FileAccess.get_file_as_bytes(old)
		var file = stage.path_join(path)
		if DirAccess.make_dir_recursive_absolute(file.get_base_dir())!=OK:
			return "پوشهٔ نصب قابل نوشتن نیست."
		if digest(data)==entry.sha:
			var out = FileAccess.open(file,FileAccess.WRITE)
			if not out:
				return "ذخیرهٔ فایل ناموفق بود."
			out.store_buffer(data)
			out.close()
		else:
			var segments = PackedStringArray()
			for part in path.split("/"):
				segments.append(part.uri_encode())
			var url = RAW+sha+"/"+"/".join(segments)
			if request(url,["--max-filesize",str(LIMIT),"--output",file],[])!=0:
				return "دریافت فایل متوقف شد. دوباره تلاش کن."
		if digest(FileAccess.get_file_as_bytes(file))!=entry.sha:
			return "خطا در نوشتن فایل."
	if not used.has("project.godot") or not used.has("main.tscn"):
		return "پروژهٔ گودوت ناقص است."
	if DirAccess.rename_absolute(stage,dest)!=OK:
		return "انتقال نسخهٔ تازه ناموفق بود."
	return [dest]

func prepare(folder):
	var log_lines = []
	var code = OS.execute(engine,["--headless","--path",folder,"--import"],log_lines,true)
	if code != 0 or "ERROR:" in "".join(log_lines):
		return "آماده‌سازی بازی ناموفق بود."
	log_lines.clear()
	code = OS.execute(engine,["--headless","--path",folder,"--quit-after","5"],log_lines,true)
	if code != 0 or "ERROR:" in "".join(log_lines):
		return "آزمون اجرای بازی ناموفق بود."
	return [folder]

func connection_state() -> String:
	var sha = str(api("commits/"+BRANCH).get("sha",""))
	return "connected" if sha.length()==40 and sha.is_valid_hex_number(false) else "offline"
