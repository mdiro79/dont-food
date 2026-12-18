"""From repo root: blender -t 3 -b -Y docs/source/Crepsley-rig.blend --python-exit-code 1 -P docs/tools/export_larten.py"""
import bpy
import os, sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent/'atelier'))
import tailor

rig=bpy.data.objects['Biped']
rig.data.pose_position='REST'
bpy.ops.object.select_all(action='DESELECT')
for o in list(bpy.data.objects):
    if o!=rig:
        bpy.data.objects.remove(o,do_unlink=True)
bpy.context.view_layer.objects.active=rig
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
bones=rig.data.edit_bones
# Retain the original leg chain and the axes used by avatar.gd.
for name,z0,z1 in [('Hips',.9499,1.145),('Spine',1.145,1.337),('Chest',1.337,1.553),
                    ('Neck',1.553,1.709),('Head',1.709,1.896)]:
    bone=bones[name]
    if name!='Hips': bone.head.z=z0
    bone.tail.z=z1
for side,k in [('.L',1),('.R',-1)]:
    for name,x,x2 in [('Clavicle',0,.197),('Arm',.197,.502),('Forearm',.502,.777),('Hand',.777,.98)]:
        bone=bones[name+side]
        bone.use_connect=False
        bone.head=(x*k,0,1.51)
        bone.tail=(x2*k,0,1.51)
    tail=bones.new('Tail'+side)
    tail.head=(k*.095,.076,1.05)
    tail.tail=(k*.095,.076,.79)
    tail.parent=bones['Hips']
bpy.ops.object.mode_set(mode='OBJECT')
rig.animation_data_clear()
for bone in rig.pose.bones: bone.matrix_basis.identity()
bpy.context.view_layer.update()
for module in ('head','coat','sleeve','trousers','boots'):
    __import__(module).build()
for obj in tailor.objects:
    for g in obj.vertex_groups:
        assert g.name in rig.data.bones,g.name
# Save the editable parts before batching them for the game. Pose only the
# arms for the first viewport. Clear transforms to return to the bind pose.
if os.getenv('SOURCE_BLEND'):
    from mathutils import Quaternion
    from math import pi
    rig.data.pose_position='POSE'
    for suffix,k in [('.L',1),('.R',-1)]:
        arm=rig.pose.bones['Arm'+suffix]
        axis=arm.bone.matrix_local.to_quaternion()
        arm.rotation_mode='QUATERNION'
        arm.rotation_quaternion=axis.inverted() @ Quaternion((0,1,0),k*1.24) @ axis
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.overlay.show_overlays=False
            space.shading.type='SOLID'
            space.shading.color_type='TEXTURE'
            space.shading.light='STUDIO'
            rv=space.region_3d
            rv.view_distance=3.45
            rv.view_location=(0,0,.98)
            rv.view_rotation=Quaternion((0,0,1),.29) @ Quaternion((1,0,0),pi/2)
            rv.view_perspective='ORTHO'
    for m in (tailor.portrait,tailor.outfit,bpy.data.materials['Complexion']):
        m.node_tree.nodes.active=next(n for n in m.node_tree.nodes if n.type=='TEX_IMAGE')
    bpy.context.view_layer.update()
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.getenv('SOURCE_BLEND'),compress=True,copy=True)
    for bone in rig.pose.bones: bone.matrix_basis.identity()
    rig.data.pose_position='REST'
    bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT')
for obj in tailor.objects: obj.select_set(True)
bpy.context.view_layer.objects.active=bpy.data.objects['Face']
bpy.ops.object.join()
rig.select_set(True)
rig.data.pose_position='POSE'
bpy.context.view_layer.update()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('actors/larten.glb'), use_selection=True, export_animations=False, export_format='GLB')
