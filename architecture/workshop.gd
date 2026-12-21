extends CanvasLayer

const Structure=preload("res://architecture/structure.gd")
const Draft=preload("res://architecture/draft.gd")
const Site=preload("res://architecture/site.gd")
const PATH="user://ravenhurst-v1.save"
var model=Structure.new()
var draft=Draft.new()
var site
var desk=Control.new()
var backing=ColorRect.new()
var bar=HBoxContainer.new()
var tools=VBoxContainer.new()
var stats=VBoxContainer.new()
var bottom=HBoxContainer.new()
var note=Label.new()
var summary=Label.new()
var cmd=LineEdit.new()
var mode="closed"
var player
var guide=Camera3D.new()
var paper=MeshInstance3D.new()
var page=SubViewport.new()
var print_view=Draft.new()
var previous_camera
var player_pose
var rig_pose
var arm_pose
var saved_velocity
var saved_env
var confirm=ConfirmationDialog.new()
var pending=Callable()
var choice={}
var level_button
var orth_button
var snap_button
var follow_buttons=[]
var held_clock=0.
var site_bar=HBoxContainer.new()


func _ready():
	var hint=Button.new()
	hint.text="  B   /   Floor plan  "
	hint.focus_mode=Control.FOCUS_NONE
	hint.add_theme_stylebox_override("normal",panel("20202b"))
	hint.add_theme_color_override("font_color",Color("f7ce87"))
	hint.pressed.connect(func():
		if mode=="closed":hold())
	add_child(hint)
	hint.name="Blueprint"
	hint.position=Vector2(16,16)
	player=get_parent().get_node("Player")
	model.example()
	layer=8
	add_child(desk)
	desk.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	desk.mouse_filter=Control.MOUSE_FILTER_IGNORE
	desk.add_child(backing)
	backing.color=Color("181921")
	backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for n in [bar,tools,stats,bottom,site_bar]:
		desk.add_child(n)
		n.add_theme_constant_override("separation",5)
	desk.add_child(draft)
	draft.model=model
	draft.edited.connect(review)
	draft.message.connect(say)
	desk.add_child(note)
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color",Color("ffdb91"))
	note.add_theme_font_size_override("font_size",15)
	note.add_theme_stylebox_override("normal",panel("191a21"))
	note.clip_text=true
	add_child(confirm)
	confirm.confirmed.connect(func():pending.call())
	confirm.title="Ravenhurst  /  Works"
	confirm.ok_button_text="Confirm"
	setup_table()
	setup_paper()
	get_viewport().size_changed.connect(layout)
	layout()
	desk.hide()
	if FileAccess.file_exists(PATH):restore()
	review()

func panel(color):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(color)
	s.border_color=Color("957649")
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:s.set_content_margin(side,6)
	return s

func button(row,title,fn,gold=false):
	var b=Button.new()
	b.text=title
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",15)
	for state in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(state,panel(("986027" if gold else "242532") if state=="normal" else "83532e"))
	b.add_theme_color_override("font_color",Color("ffedc5"))
	b.pressed.connect(fn)
	row.add_child(b)
	return b

func heading(row,text):
	var l=Label.new()
	l.text=text
	l.add_theme_color_override("font_color",Color("f7ce87"))
	l.add_theme_font_size_override("font_size",18)
	row.add_child(l)

func setup_table():
	heading(bar," RAVENHURST  ")
	button(bar,"New",func():ask("Replace this site and reset its budget?",reset_site))
	button(bar,"Example",func():
		if not model.committed:
			draft.record()
			model.example()
			draft.level=0
			level_button.text="Level  1 / 3"
			draft.notify_edit())
	button(bar,"Undo",func():draft.undo())
	button(bar,"Redo",func():draft.undo(true))
	button(bar,"Save",save_project)
	button(bar,"DXF",func():say(ProjectSettings.globalize_path("user://Ravenhurst.dxf") if draft.export_dxf() else "Export failed"))
	button(bar,"Load",func():ask("Replace current plan with saved site?",restore))
	button(bar,"3D site",preview,true)
	button(bar,"Close",close)
	heading(tools,"  DRAW")
	for t in ["Wall","Room","Door","Window","Post","Beam","Deck","Roof","Stair","Measure","Select","Move","Offset","Split","Trim","Erase"]:
		choice[t]=button(tools,t,select_tool.bind(t))
	heading(stats,"  ESTIMATE")
	stats.add_child(summary)
	summary.add_theme_font_size_override("font_size",15)
	summary.add_theme_color_override("font_color",Color("ffedc5"))
	summary.add_theme_stylebox_override("normal",panel("25242a"))
	summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size=Vector2(190,180)
	level_button=button(stats,"Level  1 / 3",func():
		draft.level=(draft.level+1)%3
		level_button.text="Level  %d / 3"%(draft.level+1)
		select_tool(draft.tool))
	orth_button=button(stats,"Ortho   OFF",func():
		draft.ortho=not draft.ortho
		orth_button.text="Ortho   "+("ON" if draft.ortho else "OFF"))
	snap_button=button(stats,"Snap   0.25 m",func():
		draft.grid={.25:.1,.1:.5,.5:1.,1.:.25}[draft.grid]
		snap_button.text="Snap   %s m"%draft.grid)
	button(stats,"Dimensions",func():
		draft.dims=not draft.dims
		draft.queue_redraw())
	button(stats,"Fit plan",fit)
	button(stats,"Footing   ON",func():
		if not model.committed:
			model.footing=not model.footing
			review())
	button(stats,"Load   1.5 kPa",func():
		if not model.committed:
			model.live_load=6. if model.live_load<2 else 1.5
			review())
	button(stats,"Approve plan",approve,true)
	cmd.placeholder_text="LINE -4 0 4 0    /    WIDTH 0.30    /    POLAR 5 45"
	cmd.custom_minimum_size.x=420
	cmd.text_submitted.connect(func(t):
		draft.command(t)
		cmd.clear()
		cmd.release_focus())
	bottom.add_child(cmd)
	button(bottom,"Enter",func():cmd.text_submitted.emit(cmd.text))
	heading(bottom,"  MMB pan   ·   RMB cancel")
	heading(site_bar," SITE  ")
	button(site_bar,"Plan",editor)
	button(site_bar,"Visit",visit)
	for action in ["Inspect","Dig","Fill","Break"]:
		follow_buttons.append(button(site_bar,action,choose.bind(action)))
	button(site_bar,"Stress",func():
		site.stress=not site.stress
		site.refresh())
	button(site_bar,"Roof",func():
		site.open_top=not site.open_top
		site.refresh())
	button(site_bar,"Level",func():
		site.layer=3 if site.layer==0 else site.layer-1
		site.refresh())
	button(site_bar,"Speed",func():
		site.speed=1 if site.speed==5 else 5
		status())
	button(site_bar,"Build",approve,true)
	button(site_bar,"Save",save_project)
	button(site_bar,"Exit",close)
	select_tool("Wall")

func layout():
	var sz=get_viewport().get_visible_rect().size
	var scale=minf(sz.x/1240.,sz.y/720.)
	desk.scale=Vector2.ONE*scale
	sz/=scale
	desk.size=sz
	bar.position=Vector2(16,12)
	site_bar.position=bar.position
	tools.position=Vector2(14,62)
	tools.add_theme_constant_override("separation",3)
	tools.size.x=119
	stats.position=Vector2(sz.x-211,62)
	stats.size.x=196
	draft.position=Vector2(148,59)
	draft.size=sz-Vector2(375,149)
	bottom.position=Vector2(148,sz.y-82)
	note.position=Vector2(12,sz.y-40)
	note.size=Vector2(sz.x-24,34)
	fit()

func fit():
	draft.pan=Vector2.ZERO
	draft.zoom=min(draft.size.y,draft.size.x)/21.
	draft.queue_redraw()

func select_tool(t):
	if not model.committed and draft.tool=="Select" and draft.selected>=0 and draft.selected<model.lines.size():
		var e=model.lines[draft.selected]
		if e.kind in ["Wall","Door","Window"] and t in ["Wall","Door","Window"]:
			draft.record()
			e.kind=t
			draft.notify_edit()
	draft.start=null
	draft.selected=-1
	draft.tool=t
	for key in choice:choice[key].text=("◆  " if t==key else "")+key
	draft.queue_redraw()

func say(text):
	note.text=text

func ask(text,fn):
	pending=fn
	confirm.dialog_text=text
	confirm.popup_centered()

func review():
	var parts=model.compile()
	var failed=model.analyse(parts)
	draft.risky.clear()
	for i in failed:draft.risky[parts[i].src]=true
	var state="READY" if failed.is_empty() else "RISK · "+str(failed.size())
	if model.committed:state="ORDERED"
	if model.errors.size()>0:state="INVALID"
	summary.text="%s\n\nParts    %d\nCost    %d coins\nFunds   %d coins\nPeak demand   %.0f%%\nCrew   3 builders\nThickness  %.0f mm"%[state,parts.size(),model.budget,model.supply,model.peak*100,draft.width*1000]
	for b in stats.get_children():
		if b is Button and b.text.begins_with("Footing"):b.text="Footing   "+("ON" if model.footing else "OFF")
		if b is Button and b.text.begins_with("Load"):b.text="Load   %s kPa"%model.live_load
	if model.errors.size():say(model.errors[0])
	elif failed.size():say("Risk: "+str(failed.values()[0])+"   /   red members may fail after construction")
	else:say("Two clicks to draw  ·  Floor joists span the shorter side  ·  Measurements in metres")
	draft.queue_redraw()

func setup_paper():
	player.get_node("Body").add_child(guide)
	guide.position=Vector3(.205,1.77,.075)
	guide.basis=Basis.looking_at(Vector3(0,1.41,-.43)-guide.position)
	guide.fov=64
	add_child(page)
	page.size=Vector2i(1024,640)
	page.render_target_update_mode=SubViewport.UPDATE_DISABLED
	page.add_child(print_view)
	print_view.model=model
	print_view.size=page.size
	print_view.zoom=48
	print_view.print_only=true
	player.get_node("Body").add_child(paper)
	paper.position=Vector3(0,1.414,-.43)
	paper.rotation.x=-.83
	paper.mesh=QuadMesh.new()
	paper.mesh.size=Vector2(.755,.472)
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture=page.get_texture()
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	paper.material_override=m
	paper.hide()

func hold():
	held_clock=0.
	player_pose=player.global_transform
	rig_pose=player.get_node("Rig").transform
	arm_pose=player.arm.transform
	saved_velocity=player.velocity
	saved_env=get_viewport().get_camera_3d().environment
	previous_camera=get_viewport().get_camera_3d()
	player.process_mode=Node.PROCESS_MODE_DISABLED
	var body=player.get_node("Body")
	body.show()
	body.rig.reset_bone_poses()
	body.get_node("Larten").position=Vector3.ZERO
	for side in [".L",".R"]:
		body.turn("DEF-upper_arm"+side,Quaternion(Vector3.RIGHT,-.65))
		body.turn("DEF-forearm"+side,Quaternion(Vector3.RIGHT,-.96))
	body.turn("DEF-spine.006",Quaternion(Vector3.RIGHT,.47))
	print_view.model=model
	print_view.queue_redraw()
	page.render_target_update_mode=SubViewport.UPDATE_ONCE
	paper.show()
	paper.scale.x=.08
	create_tween().tween_property(paper,"scale:x",1.,.34)
	guide.current=true
	switch("paper")
	say("E   /   Inspect plan                         Esc   /   Put away")

func switch(next):
	mode=next
	$Blueprint.visible=mode=="closed"
	desk.visible=mode!="closed"
	for n in [backing,draft,bar,bottom,stats,tools]:n.visible=mode=="editor"
	site_bar.visible=mode=="site"
	if site:
		site.visible=mode=="site"
		site.closed=mode!="site" and not (mode=="closed" and model.committed and model.built<site.pieces.size())
		site.process_mode=Node.PROCESS_MODE_INHERIT if not site.closed else Node.PROCESS_MODE_DISABLED
	if mode!="paper":paper.hide()
	guide.cull_mask=0 if mode=="editor" else 1048575
	if mode in ["site","editor"]:player.get_node("Body").hide()
	else:player.get_node("Body").show()

func close():
	if model.committed:save_project()
	switch("closed")
	previous_camera.current=true
	player.process_mode=Node.PROCESS_MODE_INHERIT
	player.get_node("Body").step(0.,0.)

func editor():
	switch("editor")
	guide.current=true
	review()

func preview():
	review()
	if model.errors.size():return
	if site and not model.committed:
		site.free()
		site=null
	if not site:
		site=Site.new()
		site.model=model
		site.position=Vector3(500,0,500)
		get_parent().add_child(site)
		site.changed.connect(status)
	switch("site")
	site.cam.current=true
	choose(site.tool)

func choose(action):
	site.tool=action
	for b in follow_buttons:b.text=b.text.trim_prefix("◆ ")
	for b in follow_buttons:
		if b.text==action:b.text="◆ "+action
	site.report=""
	status()

func status():
	if mode=="closed" and model.committed and model.built==site.pieces.size():
		save_project()
		return
	if mode!="site":return
	var info=site.report if site.report!="" else "RMB orbit · MMB pan · Wheel zoom · LMB "+site.tool
	say("%s   |   %d / %d   ·   %sx   ·   %d failed   |   %s"%["BUILD" if model.committed else "PREVIEW",model.built,site.pieces.size(),site.speed,model.removed.size(),info])

func approve():
	if model.committed:
		preview()
		return
	review()
	if model.errors.size() or model.lines.is_empty() or model.budget==0:return
	if model.budget>model.supply:
		say("Insufficient funds")
		return
	var msg="Order construction for %d coins? The plan will be locked."%model.budget
	if draft.risky.size():msg+="\nWARNING: overloaded or unsupported members may collapse."
	ask(msg,order)

func order():
	if not model.approve():return
	if site:
		site.free()
		site=null
	preview()
	save_project()

func reset_site():
	if site:
		site.free()
		site=null
	model=Structure.new()
	draft.model=model
	draft.level=0
	level_button.text="Level  1 / 3"
	draft.history.clear()
	draft.future.clear()
	select_tool("Wall")
	editor()

func save_project():
	var data={"version":1}
	for key in ["lines","soil","damage","removed","footing","live_load","supply","committed","built","spoil"]:data[key]=model.get(key)
	var file=FileAccess.open(PATH+".tmp",FileAccess.WRITE)
	if not file:
		say("Save failed")
		return
	file.store_var(data)
	file.flush()
	var ok=file.get_error()==OK
	file.close()
	if ok and DirAccess.rename_absolute(PATH+".tmp",PATH)==OK:say("Site saved")
	else:say("Save failed")

func restore():
	var file=FileAccess.open(PATH,FileAccess.READ)
	if not file:
		say("No saved plan")
		return
	var data=file.get_var(false)
	if not data is Dictionary or data.get("version")!=1:
		say("Invalid save")
		return
	var fresh=Structure.new()
	for key in ["lines","soil","damage","removed","footing","live_load","supply","committed","built","spoil"]:
		if not data.has(key) or typeof(data[key])!=typeof(fresh.get(key)):return
		fresh.set(key,data[key])
	if fresh.lines.size()>124 or fresh.built<0 or fresh.soil.size()>400:return
	for e in fresh.lines:
		if not e is Dictionary or not e.has_all(["a","b","width","level","kind"]):return
		if not e.a is Vector2 or not e.b is Vector2 or not e.a.is_finite() or not e.b.is_finite():return
		if not e.width is float or not is_finite(e.width) or e.width<.10 or e.width>.75:return
		if not e.level in [0,1,2] or not e.kind in fresh.KINDS:return
	for c in fresh.soil:
		if not c is Vector2i or not fresh.soil[c] is int or fresh.soil[c]<-8 or fresh.soil[c]>0:return
	for d in fresh.damage:
		if not d is int or not fresh.damage[d] is float or not is_finite(fresh.damage[d]):return
	if not fresh.live_load in [1.5,6.0] or fresh.supply<0 or fresh.spoil<0:return
	if fresh.built>fresh.compile().size() or (fresh.committed and fresh.errors.size()>0):return
	if site:
		site.free()
		site=null
	model=fresh
	draft.model=model
	draft.selected=-1
	draft.history.clear()
	draft.future.clear()
	select_tool("Wall")
	review()

func visit():
	if not model.committed:
		say("Approve construction before visiting")
		return
	site.layer=3
	site.open_top=false
	site.refresh()
	mode="visit"
	site_bar.hide()
	previous_camera.environment=site.cam.environment
	previous_camera.current=true
	player.global_position=site.global_position+Vector3(0,.35,9.45)
	player.get_node("Rig").rotation.y=0
	player.get_node("Body").show()
	player.velocity=Vector3.ZERO
	player.process_mode=Node.PROCESS_MODE_INHERIT
	say("WASD   Walk the site     ·     B   Return to works")

func leave_visit():
	player.process_mode=Node.PROCESS_MODE_DISABLED
	player.global_transform=player_pose
	player.get_node("Rig").transform=rig_pose
	player.arm.transform=arm_pose
	player.velocity=saved_velocity
	previous_camera.environment=saved_env
	preview()

func _process(_delta):
	if site and model.committed and mode=="closed" and not site.closed:
		held_clock+=_delta
		if held_clock>=20.:
			held_clock=0.
			save_project()
	if mode=="visit" and (player.global_position-site.global_position).length()>16:
		leave_visit()

func _input(e):
	if confirm.visible:return
	if e is InputEventKey and e.pressed and not e.echo:
		if mode=="visit":
			if e.keycode in [KEY_ESCAPE,KEY_B,KEY_R]:
				leave_visit()
				get_viewport().set_input_as_handled()
			elif e.keycode==KEY_F2:
				get_viewport().set_input_as_handled()
			return
		if mode=="closed":
			if e.physical_keycode==KEY_B or e.keycode==KEY_B:
				hold()
				get_viewport().set_input_as_handled()
			return
		if e.keycode==KEY_ESCAPE:
			if cmd.has_focus():cmd.release_focus()
			elif mode=="site":editor()
			else:close()
		elif cmd.has_focus():return
		elif mode=="paper" and e.keycode==KEY_E:editor()
		elif mode=="editor" and e.ctrl_pressed and e.keycode==KEY_Z:draft.undo(e.shift_pressed)
		elif mode=="editor" and e.keycode==KEY_F3:preview()
		elif mode=="editor" and e.keycode==KEY_F8:orth_button.pressed.emit()
		get_viewport().set_input_as_handled()

func _unhandled_input(e):
	if mode=="paper" and e is InputEventMouseButton and e.pressed:editor()
	elif mode=="site":
		if e is InputEventMouseMotion:
			if e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
				site.bearing-=e.relative.x*.008
				site.pitch=clampf(site.pitch+e.relative.y*.008,.12,1.54)
			if e.button_mask&MOUSE_BUTTON_MASK_MIDDLE:
				site.focus+=Vector3(-e.relative.x,0,-e.relative.y).rotated(Vector3.UP,site.bearing)*site.radius*.001
			site.orbit()
		if e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT:site.pick(e.position)
			if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				site.radius=clampf(site.radius*(.88 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.14),3,46)
				site.orbit()
