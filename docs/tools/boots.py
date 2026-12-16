"""Replacement footwear for the runtime export, in Blender's Z-up rest space."""
from math import sin, cos, tau
import bpy

def fit_boots(rig):
    for obj in list(bpy.data.objects):
        if obj.name.startswith(('Boot', 'Sole')):
            bpy.data.objects.remove(obj, do_unlink=True)
    colors = [(0.064,0.028,0.052),(0.032,0.015,0.029),(0.29,0.018,0.034),
              (0.014,0.008,0.014),(0.93,0.51,0.095),(0.12,0.053,0.089)]
    mats = []
    for i, color in enumerate(colors):
        mat = bpy.data.materials.new('Leather_%02d'%i)
        mat.use_nodes = True
        mat.diffuse_color = (*color,1)
        mats.append(mat)
    for sign, side in [(1,'.L'),(-1,'.R')]:
        verts, faces, palette, weights = [],[],[],[]
        def loft(rows, color, shaft=False, count=10):
            base = len(verts)
            for z,cx,cy,rx,ry in rows:
                for i in range(count):
                    angle = tau*(i+0.5)/count
                    x,y = cx+rx*cos(angle),cy+ry*sin(angle)
                    lift = max(0,-y-0.155)*0.32 if z<0.09 else 0
                    verts.append((sign*0.0874+x-0.18*sign*y,y,z+lift))
                    weights.append(min(1,max(0,(z-.10)/.06)) if shaft else 0)
            def face(ids, index):
                faces.append(ids)
                palette.append(index)
            face(list(reversed(range(base,base+count))),color)
            for j in range(len(rows)-1):
                for i in range(count):
                    a=base+j*count+i
                    b=base+j*count+(i+1)%count
                    tint = (5 if i==8 else 1 if i in (2,3,4) else 0) if color==0 else color
                    face([a,b,b+count,a+count],tint)
            face(list(range(len(verts)-count,len(verts))),color)
        loft([(.004,0,.026,.057,.044),(.044,0,.026,.061,.045)],3)
        loft([(.003,0,-.139,.067,.088),(.022,0,-.137,.07,.092)],3)
        loft([(.018,0,-.077,.071,.151),(.042,0,-.077,.071,.151)],3)
        loft([(.036,0,-.077,.07,.151),(.07,0,-.077,.07,.151),(.086,0,-.035,.066,.104),
              (.123,0,0,.063,.071),(.174,0,0,.058,.061),(.205,0,0,.063,.065),
              (.226,0,0,.057,.062),(.365,0,0,.074,.078)],0,True)
        loft([(.328,0,0,.077,.081),(.362,0,0,.082,.086),(.377,0,0,.078,.082)],2,True)
        loft([(.327,0,0,.078,.082),(.333,0,0,.078,.082)],3,True)
        loft([(.126,0,0,.068,.074),(.151,0,0,.068,.074)],1,True)
        for z,y,h,w in [(.12,-.014,.006,.034),(.153,-.014,.006,.034),(.12,-.035,.039,.005),(.12,.007,.039,.005)]:
            loft([(z,.066*sign,y,.009,w),(z+h,.066*sign,y,.009,w)],4,True,4)
        mesh = bpy.data.meshes.new('Riding boot'+side)
        mesh.from_pydata(verts,[],faces)
        for m in mats:
            mesh.materials.append(m)
        for poly,index in zip(mesh.polygons,palette):
            poly.material_index=index
        obj=bpy.data.objects.new(mesh.name,mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent=rig
        shin=obj.vertex_groups.new(name='Shin'+side)
        foot=obj.vertex_groups.new(name='Foot'+side)
        for i,w in enumerate(weights):
            foot.add([i],1-w,'REPLACE')
            shin.add([i],w,'REPLACE')
        obj.modifiers.new('Rig','ARMATURE').object=rig
