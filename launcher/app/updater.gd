extends RefCounted

const API = "repos/mdiro79/dont-food/"
const BRANCH = "main"
const LIMIT = 32 * 1024 * 1024
var gh: String
var engine: String
var home: String

func _init(client, binary, storage):
	gh = client
	engine = binary
	home = storage

func api(endpoint):
	var output = []
	var result = OS.execute(gh, ["api","--hostname","github.com",API+endpoint],output)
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
		return "اتصال برقرار نشد. اینترنت و دسترسی حساب به مخزن را بررسی کن."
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
		if digest(data)!=entry.sha:
			var blob = api("git/blobs/"+entry.sha)
			if blob.get("encoding")!="base64":
				return "دریافت فایل متوقف شد. دوباره تلاش کن."
			data = Marshalls.base64_to_raw(blob.content.replace("\n",""))
		if digest(data)!=entry.sha:
			return "بررسی صحت فایل ناموفق بود."
		var file = stage.path_join(path)
		if DirAccess.make_dir_recursive_absolute(file.get_base_dir())!=OK:
			return "پوشهٔ نصب قابل نوشتن نیست."
		var out = FileAccess.open(file,FileAccess.WRITE)
		if not out:
			return "ذخیرهٔ فایل ناموفق بود."
		out.store_buffer(data)
		out.close()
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

# gh owns the OS credential store. Never read or persist a token in the game.
func connection_state() -> String:
	var messages := []
	var status := OS.execute(gh, ["api","--hostname","github.com","--silent",API+"branches/"+BRANCH],messages,true)
	if status == 0:
		return "connected"
	var error_text := "".join(messages)
	if "HTTP 401" in error_text or "gh auth login" in error_text or "GH_TOKEN" in error_text:
		return "login"
	if "HTTP 404" in error_text:
		return "denied"
	return "offline"
