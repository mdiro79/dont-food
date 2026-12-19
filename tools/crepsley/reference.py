import bpy as b,mathutils as m
S=b.context.scene;cam=S.camera;O=b.ops;S.cycles.use_denoising=False
def aim(o,z):o.rotation_euler=(m.Vector((0,0,z))-o.location).to_track_quat("-Z","Y").to_euler()
import numpy as np
head=b.data.objects["Head"]
head.location.z=1.067
v=head.data.vertices;raw=np.empty(len(v)*3,np.float32);v.foreach_get("co",raw);xyz=raw.reshape(-1,3);xyz[:,:2]*=np.interp(xyz[:,2],[0,.15,.22],[.69,.96,1])[:,None];v.foreach_set("co",raw);head.data.update()
for obj in [head,b.data.objects["Body"]]:
 obj.location*=1.46
 obj.scale*=1.46
S.cycles.use_adaptive_sampling=False
S.cycles.samples=40;S.cycles.max_bounces=0
S.render.resolution_x=1080;S.render.resolution_y=1920
cam.data.ortho_scale=2.1
for x,y,n in [(0,-4,'Front'),(4,0,'Side')]:
 cam.location=(x,y,.938);aim(cam,.938);S.render.filepath=b.path.abspath('//')+'Reference-'+n+'.png';O.render.render(write_still=True)
