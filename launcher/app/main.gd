extends Control

const Updater = preload("res://updater.gd")
const OPENING_SCENE = "res://wilderness/valley.tscn"
const FONT = preload("res://fa.ttf")
var worker := Thread.new()
var updater
var active: String
var previous := ""
var bundled: String
var notice: Label
var progress: ProgressBar
var download_bytes := 0
var completed_bytes := 0
var active_batch := []
var progress_tick := 0.0
var version: Label
var buttons := []
var auth_check := Thread.new()
var connection := "checking"
var game_pid := -1
var operation := ""
var state_file := "user://versions.cfg"

func place(item,x,y,w,h):
	add_child(item)
	item.position = Vector2(x,y)
	item.size = Vector2(w,h)
	return item

func caption(value,x,y,w,sz,ink,rtl=true):
	var label = Label.new()
	label.text = value
	if rtl:
		label.add_theme_font_override("font",FONT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.text_direction = TEXT_DIRECTION_RTL
	label.add_theme_font_size_override("font_size",sz)
	label.add_theme_color_override("font_color",Color(ink))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return place(label,x,y,w,52)

func action(title,x,w,callback,primary=false):
	var b = Button.new()
	b.text = title
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_color_override("font_color",Color("182134" if primary else "ffeac6"))
	b.add_theme_color_override("font_hover_color",Color("152034"))
	for key in ["normal","hover","pressed","disabled"]:
		var panel = StyleBoxFlat.new()
		panel.set_corner_radius_all(10)
		panel.bg_color = Color("ffbe68" if primary else "28374a")
		if key=="hover" or key=="pressed":
			panel.bg_color = Color("ffdb9c")
		if key=="disabled":
			panel.bg_color = Color("233043")
		b.add_theme_stylebox_override(key,panel)
	b.pressed.connect(callback)
	buttons.append(place(b,x,431,w,61))

func _ready():
	var folder = OS.get_executable_path().get_base_dir()
	if OS.has_feature("editor"):
		folder = ProjectSettings.globalize_path("res://../../..").simplify_path().path_join("preview-kit")
	var storage = ProjectSettings.globalize_path("user://builds")
	updater = Updater.new(folder.path_join("tools/Godot.exe"),storage)
	if OS.has_feature("editor") and OS.has_environment("TEST_CURL_BIN"):
		updater.client = OS.get_environment("TEST_CURL_BIN")
	var rev = FileAccess.get_file_as_string(folder.path_join("version.txt")).strip_edges()
	bundled = folder.path_join("game").path_join(rev)
	var config = ConfigFile.new()
	config.load(state_file)
	if config.get_value("game","channel","") != "main":
		config.clear()
	active = config.get_value("game","active",bundled)
	previous = config.get_value("game","previous","")
	if not opens_in_forest(active):
		active = bundled
	var background = ColorRect.new()
	background.color = Color("111b2b")
	place(background,0,0,960,610)
	var picture = TextureRect.new()
	picture.texture = preload("res://valley.jpg")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	place(picture,0,0,960,292)
	caption("DONT FOOD",38,306,330,31,"ffcb81",false)
	version = caption("",40,351,365,16,"9ac7c4",false)
	caption("نخستین قدم‌ها",450,301,470,28,"fff2da")
	caption("جنگل و پناهگاه سنگی را کاوش کن.",382,353,538,17,"c2d5d9")
	action("اجرای بازی",698,222,play,true)
	action("به‌روزرسانی",465,217,update)
	action("بررسی اتصال",235,214,check_session)
	action("نسخهٔ قبلی",40,179,rollback)
	notice = caption("برای اجرای نسخهٔ همراه به اینترنت نیاز نداری.",36,499,880,16,"ffd18a")
	caption("WASD   Move      Shift   Run      Right mouse   Look      E   Interact      R   Return",40,561,880,15,"b1c6d6",false)
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.hide()
	place(progress,40,550,880,8)
	check_session()

func opens_in_forest(folder: String) -> bool:
	if folder.is_empty():
		return false
	var settings = ConfigFile.new()
	return settings.load(folder.path_join("project.godot")) == OK \
		and settings.get_value("application", "run/main_scene", "") == OPENING_SCENE \
		and FileAccess.file_exists(folder.path_join("wilderness/valley.tscn"))

func check_session():
	if auth_check.is_started():
		return
	connection = "checking"
	if auth_check.start(updater.connection_state) != OK:
		connection = "offline"
	refresh()

func refresh():
	version.text = "WINDOWS   /   "+active.get_file().left(8)+"   /   GODOT 4.8"
	var busy = worker.is_started() or game_pid>0
	for b in buttons:
		b.disabled = busy
	buttons[2].text = {"checking":"بررسی اتصال…","connected":"متصل به گیت‌هاب","offline":"بررسی دوباره"}[connection]
	buttons[2].disabled = busy or connection in ["connected","checking"]
	buttons[3].disabled = busy or not opens_in_forest(previous)

func begin(mode,job):
	operation = mode
	notice.text = "در حال آماده‌سازی بازی…" if mode=="play" else "در حال بررسی نسخهٔ تازه و صحت فایل‌ها…"
	if worker.start(job)!=OK:
		notice.text = "شروع عملیات ناموفق بود."
	refresh()

func play():
	if not opens_in_forest(active):
		notice.text = "نسخهٔ جنگل پیدا نشد. بستهٔ نصب را دوباره نصب کن."
		return
	begin("play",updater.prepare.bind(active))

func update():
	download_bytes = 0
	completed_bytes = 0
	active_batch = []
	progress.hide()
	begin("download",updater.install.bind(active, update_transfer))

func update_transfer(total: int, completed: int, batch: Array):
	if operation == "download" and worker.is_started():
		download_bytes = total
		completed_bytes = completed
		active_batch = batch

func refresh_transfer(delta: float):
	progress_tick += delta
	if progress_tick < 0.15 or download_bytes == 0:
		return
	progress_tick = 0.0
	var received = completed_bytes
	for job in active_batch:
		var file = FileAccess.open(job.file, FileAccess.READ)
		if file:
			received += mini(file.get_length(), int(job.entry.size))
	var percent = 100.0 * received / download_bytes
	progress.show()
	progress.value = percent
	notice.text = "%d%%    دریافت %.2f از %.2f MiB    |    باقی‌مانده %.2f MiB" % [
		floori(percent), received / 1048576.0, download_bytes / 1048576.0,
		(download_bytes - received) / 1048576.0]

func select_build(folder):
	if not opens_in_forest(folder):
		notice.text = "این نسخه صحنهٔ شروع جنگل را ندارد."
		return
	var config = ConfigFile.new()
	config.set_value("game","channel","main")
	config.set_value("game","active",folder)
	config.set_value("game","previous",active)
	if config.save(state_file)!=OK:
		notice.text = "ثبت نسخه ناموفق بود."
		return
	previous = active
	active = folder
	notice.text = "نسخهٔ انتخابی آمادهٔ اجراست."
	refresh()

func rollback():
	select_build(previous)

func _process(delta):
	if operation == "download" and worker.is_started():
		refresh_transfer(delta)
	if auth_check.is_started() and not auth_check.is_alive():
		connection = auth_check.wait_to_finish()
		if not worker.is_started() and game_pid <= 0:
			notice.text = {
				"connected":"اتصال برقرار است. برای دریافت نسخهٔ جدید به‌روزرسانی را بزن.",
				"offline":"اتصال بررسی نشد. بازی آفلاین در دسترس است.",
			}[connection]
		refresh()
	if game_pid>0 and not OS.is_process_running(game_pid):
		game_pid = -1
		notice.text = "بازی بسته شد. می‌توانی نسخه را تغییر بدهی."
		refresh()
	if not worker.is_started() or worker.is_alive():
		return
	var result = worker.wait_to_finish()
	progress.hide()
	if result is Array:
		if operation=="download":
			begin("check",updater.prepare.bind(result[0]))
		elif operation=="check":
			select_build(result[0])
		else:
			game_pid = OS.create_process(updater.engine,["--path",active,OPENING_SCENE])
			notice.text = "بازی در پنجرهٔ جدا اجرا می‌شود." if game_pid>0 else "اجرای بازی ناموفق بود."
	else:
		if operation == "download":
			check_session()
		notice.text = result if result is String else "عملیات ناموفق بود."
	refresh()

func _exit_tree():
	if auth_check.is_started():
		auth_check.wait_to_finish()
	if worker.is_started():
		worker.wait_to_finish()
