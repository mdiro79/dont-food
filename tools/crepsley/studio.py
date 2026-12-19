import bpy as b, mathutils as m, numpy as np,os
D=b.data; C=b.context;O=b.ops
O.wm.read_factory_settings(use_empty=True)
S=C.scene
parts=[]
for name in ['Body','Head']:
 O.import_scene.gltf(filepath=os.path.abspath('crepsley_sources/'+name+'.glb'),merge_vertices=True)
 o=C.selected_objects[0];o.name=name;parts.append(o)
 if name=='Head':
  o.scale=(.216,)*3;o.location=(0,-.004,1.055)
S.render.engine='CYCLES';S.cycles.samples=2;S.cycles.max_bounces=1;S.cycles.use_denoising=False
S.world=D.worlds.new('Studio');S.world.color=(.18,.18,.2)
S.view_settings.view_transform='AgX'
S.view_settings.look='AgX - Medium High Contrast'
def aim(o,z):o.rotation_euler=(m.Vector((0,0,z))-o.location).to_track_quat('-Z','Y').to_euler()
for x,y,z,p in [(-1,-1.6,2,68),(1.5,-1,1.25,44),(1,1,2,95)]:
 O.object.light_add(type='AREA',location=(x,y,z));l=C.object;l.data.energy=p;l.data.size=1.3;aim(l,.85)
O.object.camera_add();cam=C.object;S.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=1.4
S.render.resolution_percentage=100
O.wm.save_as_mainfile(filepath=os.path.abspath('Hero/Master.blend'))
