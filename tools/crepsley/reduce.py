import os
import bpy as b
for name,r in [('Head',.034),('Body',.057)]:
 o=b.data.objects[name];b.context.view_layer.objects.active=o
 d=o.modifiers.new('LOD','DECIMATE');d.ratio=r
 b.ops.object.modifier_apply(modifier=d.name)
 print(name,len(o.data.polygons),flush=True)
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('Hero/Base.blend'))
