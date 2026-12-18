"""Surface constructors. All lengths are metres in Biped rest space, UVs in image pixels."""
from pathlib import Path
import bpy
from math import sin,cos,tau,pi

objects=[]
materials={}
def solid(hexcode):
    name=hexcode.strip('#')
    if name not in materials:
        m=bpy.data.materials.new('Dye_'+name)
        m.use_nodes=True
        rgb=tuple((x/255/12.92 if x<11 else ((x/255+.055)/1.055)**2.4) for x in bytes.fromhex(name))
        m.diffuse_color=(*rgb,1)
        shader=m.node_tree.nodes.get('Principled BSDF')
        shader.inputs['Base Color'].default_value=m.diffuse_color
        shader.inputs['Roughness'].default_value=.69
        materials[name]=m
    return materials[name]

def sheet(name):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    tex=m.node_tree.nodes.new('ShaderNodeTexImage')
    tex.image=bpy.data.images.load(str(Path(__file__).with_name(name+'.png')))
    tex.image.pack()
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Roughness'].default_value=.77
    m.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
    m['dimensions']=list(tex.image.size)
    return m

outfit=sheet('outfit')
portrait=sheet('portrait')

def mesh(name,verts,faces,weights,material,uv=None,smooth=True):
    geo=bpy.data.meshes.new(name)
    geo.from_pydata(verts,[],faces)
    geo.materials.append(material)
    if uv:
        layer=geo.uv_layers.new(name='Atlas')
        w,h=material['dimensions']
        for f in geo.polygons:
            for i in f.loop_indices:
                u,v=uv(geo.loops[i].vertex_index,f.index)
                layer.data[i].uv=(u/w,1-v/h)
    if smooth:
        geo.polygons.foreach_set('use_smooth',[True]*len(faces))
    geo.update()
    o=bpy.data.objects.new(name,geo)
    bpy.context.collection.objects.link(o)
    o.parent=bpy.data.objects['Biped']
    if isinstance(weights,str):
        o.vertex_groups.new(name=weights).add(list(range(len(verts))),1,'REPLACE')
    else:
        groups={}
        assert len(weights)==len(verts)
        for i,row in enumerate(weights):
            total=sum(row.values())
            assert total>0
            for key,wt in row.items():
                if wt<=0: continue
                if key not in groups: groups[key]=o.vertex_groups.new(name=key)
                groups[key].add([i],wt/total,'REPLACE')
    o.modifiers.new('Biped','ARMATURE').object=o.parent
    objects.append(o)
    return o

def grid(rows,cols,wrap=True,flip=False):
    faces=[]
    for j in range(rows-1):
        for i in range(cols if wrap else cols-1):
            a=j*cols+i
            b=j*cols+(i+1)%cols
            f=(a,b,b+cols,a+cols)
            faces.append(f[::-1] if flip else f)
    return faces

def interp(rows,x):
    if x<=rows[0][0]:return rows[0][1:]
    for r,s in zip(rows,rows[1:]):
        if x<=s[0]:
            f=(x-r[0])/(s[0]-r[0])
            return tuple(a+(b-a)*f for a,b in zip(r[1:],s[1:]))
    return rows[-1][1:]

def clamp(x):
    return min(1,max(0,x))
