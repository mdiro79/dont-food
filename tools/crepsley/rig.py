import os
import bpy as b, numpy as np
O=b.ops;C=b.context;D=b.data
head=D.objects['Head'];body=D.objects['Body']
head.location.z=1.067
v=head.data.vertices;raw=np.empty(len(v)*3,np.float32);v.foreach_get("co",raw);xyz=raw.reshape(-1,3);xyz[:,:2]*=np.interp(xyz[:,2],[0,.15,.22],[.69,.96,1])[:,None];v.foreach_set("co",raw);head.data.update()
O.object.select_all(action='DESELECT')
for o in [head,body]:
 o.select_set(True);C.view_layer.objects.active=o
 O.object.transform_apply(location=True,rotation=True,scale=True)
 o.select_set(False)
O.object.armature_add(enter_editmode=True);rig=C.object;rig.name='Biped';bones=rig.data.edit_bones;bones.remove(bones[0])
def chain(parent,names,points,s=''):
 for nm,a,c in zip(names.split(),points,points[1:]):
  t=bones.new(nm+s);t.head=a;t.tail=c
  if parent:t.parent=bones[parent]
  parent=t.name
chain(None,'Hips Spine Chest Neck Head',[(0,0,z) for z in (.61,.72,.89,1.055,1.12,1.265)])
chain('Head','Jaw',[(0,0,1.16),(0,-.077,1.137)])
for k,s in [(1,'.L'),(-1,'.R')]:
 chain('Chest','Arm Forearm Hand',[(k*x,0,z) for x,z in [(.127,1.014),(.205,.84),(.259,.681),(.272,.562)]],s)
 chain('Hips','Thigh Shin Foot Toe',[(k*x,y,z) for x,y,z in [(.068,.005,.62),(.093,-.012,.347),(.115,.015,.08),(.12,-.055,.03),(.12,-.104,.023)]],s)
 chain('Hips','Tail',[(k*.062,.068,.72),(k*.093,.111,.463)],s)
O.object.mode_set(mode='OBJECT')
def smooth(x,a,w):
 t=np.clip((x-a)/w+.5,0,1);return t*t*(3-2*t)
for o in [body,head]:
 v=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',v);X,y,z=v.reshape(-1,3).T;x=abs(X)
 def weight(n,w):
  g=o.vertex_groups.new(name=n);q=np.rint(w*255).astype(int)
  for i in np.unique(q):
   if i>0:g.add(np.flatnonzero(q==i).tolist(),float(i/255),'REPLACE')
 if o==head:
  h=smooth(z,1.11,.048);j=smooth(-y,.053,.025)*(1-smooth(z,1.149,.012))*h
  weight('Head',h-j);weight('Neck',1-h);weight('Jaw',j)
 else:
  boundary=np.interp(z,[.55,.7,.8,.85,.9,.98,1.04],[.196,.177,.125,.116,.116,.124,.135])
  # Local, continuous edits to the dressed rest mesh. Keep the rig and UVs intact.
  # Cup the fingers below each cuff and preserve the wrist anchor.
  curl=(1-smooth(z,.611,.094))*smooth(x,.205,.03)*smooth(z,.51,.035)
  X-=np.sign(X)*.011*curl
  y+=.013*curl
  # The rear coat points drape lower and flare slightly outside the thighs.
  hem=smooth(y,.081,.029)*smooth(z,.44,.03)*(1-smooth(z,.60,.16))
  z-=.023*hem
  X+=np.sign(X)*.004*hem
  # A little more leather volume around the toe box and ankle.
  boot=1-smooth(z,.116,.07)
  X+=(X-np.sign(X)*.116)*.08*boot
  y-=.006*boot*smooth(-y,.068,.04)
  o.data.vertices.foreach_set('co',v);o.data.update()
  arm=smooth(x,boundary,np.interp(z,[.85,.94,1.04],[.018,.04,.08]))*smooth(z,.52,.04)*(1-smooth(z,1.026,.092))
  leg=1-smooth(z,.635,.114);tail=smooth(z,.415,.04)*smooth(y,.064,.023)*(1-smooth(z,.675,.108))
  trunk=(1-arm)*(1-leg)*(1-tail)
  spine=smooth(z,.745,.112);ch=smooth(z,.886,.13)
  weight('Hips',trunk*(1-spine));weight('Spine',trunk*(spine-ch));weight('Chest',trunk*ch)
  for k,s in [(1,'.L'),(-1,'.R')]:
   side=smooth(k*X,0,.025);a=arm*side;l=(1-arm)*leg*(1-tail)*side
   elbow=smooth(z,.84,.098);wrist=smooth(z,.682,.05)
   knee=smooth(z,.347,.102);ankle=smooth(z,.078,.055);toe=smooth(-y,.057,.046)
   for n,w in [('Arm',a*elbow),('Forearm',a*(wrist-elbow)),('Hand',a*(1-wrist)),('Tail',(1-arm)*tail*side),('Thigh',l*knee),('Shin',l*(ankle-knee)),('Foot',l*(1-ankle)*(1-toe)),('Toe',l*(1-ankle)*toe)]:weight(n+s,w)
 o.parent=rig;o.modifiers.new('Skin','ARMATURE').object=rig;o.select_set(True)
head.name='Face'
rig.scale=(1.46,)*3
O.wm.save_as_mainfile(filepath=os.path.abspath('Hero/Crepsley.blend'),compress=True)
O.export_scene.gltf(filepath=os.path.abspath('Hero/Crepsley.glb'),use_selection=True,export_animations=False)
