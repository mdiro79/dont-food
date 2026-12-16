extends RefCounted
const TOON = preload("res://world/toon.gdshader")
var materials := {}
var ink := ShaderMaterial.new()

func _init():
	ink.shader = preload("res://world/ink.gdshader")

func form(parent, pos, size, tint, sides=0, taper=1.0):
	var item = MeshInstance3D.new()
	if sides:
		var mesh = CylinderMesh.new()
		mesh.height = 1.0
		mesh.radial_segments = sides
		mesh.rings = 0
		mesh.top_radius = 0.5*taper
		item.mesh = mesh
	else:
		item.mesh = BoxMesh.new()
	var outlined = not parent is StaticBody3D and size.length() < 3.0
	var key = str(tint, outlined)
	if not materials.has(key):
		var mat = ShaderMaterial.new()
		mat.shader = TOON
		if outlined:
			mat.next_pass = ink
		mat.set_shader_parameter("pigment",Color(tint))
		materials[key] = mat
	item.material_override = materials[key]
	parent.add_child(item)
	item.position = pos
	item.scale = size
	return item
