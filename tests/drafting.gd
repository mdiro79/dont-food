extends SceneTree
func _initialize():
	var canvas=preload("res://architecture/draft.gd").new()
	root.add_child(canvas)
	var m=preload("res://architecture/structure.gd").new()
	canvas.model=m
	canvas.command("LINE -3 0 3 0")
	canvas.command("LINE 1 -2 1 2")
	canvas.tool="Trim"
	canvas.click(Vector2(2.9,0))
	assert(m.lines[0].b.is_equal_approx(Vector2(1,0)))
	canvas.undo()
	assert(m.lines[0].b==Vector2(3,0))
	canvas.tool="Offset"
	canvas.click(Vector2(0,0))
	canvas.click(Vector2(0,1))
	assert(m.lines.size()==3 and m.lines[2].a==Vector2(-3,1))
	canvas.command("post 2 2")
	canvas.command("stair 4 -3 4 3")
	canvas.command("room -8 -8 -6 -6")
	assert(m.compile().size()>36 and m.errors.is_empty())
	canvas.tool="Wall"
	canvas.click(Vector2(4,4))
	canvas.command("polar 2 90")
	assert(m.lines.back().b.is_equal_approx(Vector2(4,6)))
	print("PASS: trim, undo, offset, post, stairs, room, polar")
	quit()
