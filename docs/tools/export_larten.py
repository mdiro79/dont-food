"""From repo root: blender -b -Y docs/source/Crepsley-rig.blend -P docs/tools/export_larten.py"""
import bpy
import os
from collections import Counter

objects = bpy.data.objects
rig = objects['Biped']
rig.data.pose_position = 'REST'
import sys
sys.path.insert(0,os.path.dirname(__file__))
from boots import fit_boots
fit_boots(rig)
bpy.context.view_layer.update()
print(Counter((o.parent_type,o.parent_bone) for o in objects if o.type=='CURVE'))
# Turn ink curves into weighted geometry before glTF export.
bpy.ops.object.select_all(action='DESELECT')
curves = [o for o in objects if o.type=='CURVE']
for obj in curves:
    obj.select_set(True)
bpy.context.view_layer.objects.active = curves[0]
bpy.ops.object.convert(target='MESH')
for obj in curves:
    bone = obj.parent_bone
    matrix = obj.matrix_world.copy()
    obj.parent_type = 'OBJECT'
    obj.parent = rig
    obj.matrix_world = matrix
    obj.vertex_groups.new(name=bone).add(list(range(len(obj.data.vertices))),1.0,'REPLACE')
    obj.modifiers.new('Rig','ARMATURE').object = rig
for m in bpy.data.materials:
    tree = m.node_tree
    if not tree:
        continue
    bs = tree.nodes.get('Principled BSDF')
    if not bs:
        bs = tree.nodes.new('ShaderNodeBsdfPrincipled')
    bs.inputs['Base Color'].default_value = m.diffuse_color
    bs.inputs['Roughness'].default_value = 1.0
    if m.name=='Portrait':
        tex = next(n for n in tree.nodes if n.type=='TEX_IMAGE')
        tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
    tree.links.new(bs.outputs[0],next(n for n in tree.nodes if n.type=='OUTPUT_MATERIAL').inputs[0])
bpy.ops.object.select_all(action='DESELECT')
meshes=[o for o in objects if o.type=='MESH']
for obj in meshes:
    obj.select_set(True)
bpy.context.view_layer.objects.active=objects['Face']
bpy.ops.object.join()
rig.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('actors/larten.glb'), use_selection=True, export_animations=False, export_format='GLB')
