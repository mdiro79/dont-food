"""Render each separated component in an independent cell, without saving pose changes."""

import bpy as b
from mathutils import Vector

s = b.context.scene
pieces = [p for p in s.objects if p.type == "MESH"]
order = "Hair Face Neck Collar Shoulder UpperArm Forearm Cuff Hand Jacket Waistcoat Belt Pelvis Coattail Thigh Knee BootCuff Shin AnkleHeel Toe".split()
pieces.sort(key=lambda p: (order.index(p.name[5:].split(".")[0]), p.name))
assert len(pieces) == 32 and sum(len(p.data.polygons) for p in pieces) == 181445
for j, p in enumerate(pieces):
    assert p.find_armature() and p.active_material
    p.parent = None
    p.modifiers.clear()
    p.rotation_euler = (0, 0, 0)
    box = [Vector(c) for c in p.bound_box]
    center = sum(box, Vector()) / 8
    scale = 0.186 / max(
        (max(v[i] for v in box) - min(v[i] for v in box)) for i in [0, 2]
    )
    p.scale = (scale,) * 3
    p.location = (
        Vector(((j % 8 - 3.5) * 0.25, 0, 1.35 - (j // 8) * 0.25)) - center * scale
    )
    print(j, p.name)
s.camera.location = (0, -4, 0.975)
s.camera.rotation_euler = (1.570796327, 0, 0)
s.camera.data.ortho_scale = 2
s.cycles.samples = 12
s.cycles.max_bounces = 0
s.cycles.use_denoising = False
s.render.resolution_x = 1920
s.render.resolution_y = 960
s.render.filepath = b.path.abspath("//Parts.png")
b.ops.render.render(write_still=True)
