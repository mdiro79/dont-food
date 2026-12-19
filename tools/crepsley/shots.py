import bpy as b,mathutils as m
S=b.context.scene;cam=S.camera;O=b.ops;S.cycles.use_denoising=False
def aim(o,z):o.rotation_euler=(m.Vector((0,0,z))-o.location).to_track_quat("-Z","Y").to_euler()
S.cycles.samples=48;S.cycles.max_bounces=0
S.render.resolution_x=1080;S.render.resolution_y=1920
cam.data.ortho_scale=2.1
for x,y,n in [(0,-4,'Front'),(4,0,'Side')]:
 cam.location=(x,y,.938);aim(cam,.938);S.render.filepath=b.path.abspath('//')+'Crepsley-'+n+'.png';O.render.render(write_still=True)
