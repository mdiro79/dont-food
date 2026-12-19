"""Bake the measured sprint into Larten's local glTF bone axes. Run at project root."""
import json, sys
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.spatial.transform import Rotation

BASE = Path('actors/crepsley')
scene = json.loads((BASE/'Larten.gltf').read_text())
nodes = scene['nodes']
ids = {n['name']:i for i,n in enumerate(nodes)}
parent = {j:i for i,n in enumerate(nodes) for j in n.get('children',[])}
def matrix(n):
    m = np.eye(4)
    m[:3,:3] = Rotation.from_quat(n.get('rotation',[0,0,0,1])).as_matrix()
    m[:3,3] = n.get('translation',[0,0,0])
    return m
local = [matrix(n) for n in nodes]
def rest(i):
    return rest(parent[i]) @ local[i] if i in parent else local[i]
bind = np.array([rest(i) for i in range(len(nodes))])
def origin(name):
    return bind[ids['DEF-'+name],:3,3]
def unit(v):
    return v / np.linalg.norm(v)
def rotate(axis, angle):
    return Rotation.from_euler(axis,angle).as_matrix()
def aim(v,w):
    a,b = unit(v),unit(w)
    return Rotation.from_quat(np.r_[np.cross(a,b),1+a@b]).as_matrix()
def positions():
    a = scene['accessors'][scene['meshes'][0]['primitives'][0]['attributes']['POSITION']]
    v = scene['bufferViews'][a['bufferView']]
    return np.fromfile(BASE/scene['buffers'][v['buffer']]['uri'], '<f4',count=a['count']*3,
                       offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3)
points = positions()
sole = points[points[:,1]<.04]
# Median of three uninterrupted strides. Index 8.5 is the first left plant.
samples = np.load(sys.argv[1])
cycle = np.nanmedian(np.stack([samples[k:k+21] for k in (8,29,50)]),axis=0)
cycle = gaussian_filter1d(cycle,.75,axis=0,mode='wrap')
observed = CubicSpline(np.arange(22),np.concatenate((cycle,cycle[:1])),bc_type='periodic')
def pose(t):
    return observed((t+.5)%21)
# Distances in unscaled model space. The motor, not the clip, advances the root.
STEP = 4.2 / (24*1.46)
def curve(x,y):
    return PchipInterpolator(x,y)
# Angle and clearances digitized from profile boot silhouettes, positive toe-down.
pitch = curve([0,.9,3.3,4.4,5.6,6.6,8,9.5,11,13,14,15.5,17.5,18.75,20,21],
              [-11,0,0,9,36,64,84,101,110,104,89,61,28,2,-14,-11])
lift = curve([0,6.12,7.5,9,10.5,12,13,14.5,16,17.5,19,20,21],
             [0,0,.075,.155,.224,.24,.21,.157,.102,.069,.056,.031,0])
def shoe(u,s,side):
    angle = np.deg2rad(pitch(u))
    rot = rotate('x',angle)
    ankle = origin('foot'+side)
    samples = sole[s*sole[:,0]>0]-ankle
    floor = -(samples@rot[1]).min()+.00065
    pivot = -.04 if angle<0 else .13
    forward = .267 - u*STEP + pivot*(1-np.cos(angle)) + .065*np.sin(angle)
    if u>6.55:
        z0 = .267-6.55*STEP+.13*(1-np.cos(np.deg2rad(pitch(6.55))))+.065*np.sin(np.deg2rad(pitch(6.55)))
        forward = curve([6.55,7.7,9,10,11.5,13,14.5,16,17.5,19,20,21],
                        [z0,-.406,-.421,-.389,-.31,-.23,-.171,-.06,.105,.249,.289,.254])(u)
        # Match the closest profile ankle rather than trusting swapped labels.
        a = pose(u)[0]
        estimates = (a[27:29,0]-a[23:25,0].mean())*.00202
        residual = estimates-forward
        err = residual[np.argmin(abs(residual))]
        forward += .36*np.clip(err,-.038,.038)*np.clip(min(u-7,20-u),0,1)
    return np.array([s*(.047+.012*float(lift(u))/.207),floor+lift(u),forward]),rot

def frame(t):
    a,f = pose(t)
    keys = {}
    delta = {}
    def set_global(name,rot):
        i = ids['DEF-'+name]
        delta[i] = rot
        k = parent[i]
        while k not in delta and k in parent:
            k = parent[k]
        m = bind[parent[i],:3,:3].T @ delta.get(k,np.eye(3)).T @ rot @ bind[i,:3,:3]
        keys[nodes[i]['name']] = Rotation.from_matrix(m).as_quat()
    # Torso tilt, shoulder opposition and vertical oscillation are camera measurements.
    lean = .092+np.arctan2(a[11:13,0].mean()-a[23:25,0].mean(),a[23:25,1].mean()-a[11:13,1].mean())
    yaw = (a[12,0]-a[11,0])*.008
    hips = rotate('y',-.83*yaw)
    sway = (f[23:25,0].mean()-260)*.0019
    center = np.array([sway,.595+(365-a[23:25,1].mean())*.00212,-.008])
    legs = []
    for s,side in [(1,'.L'),(-1,'.R')]:
        u = (t+(0 if s==1 else 10.5))%21
        target,rot = shoe(u,s,side)
        hip = hips@(origin('thigh'+side)-origin('spine'))
        thigh = origin('shin'+side)-origin('thigh'+side)
        shin = origin('foot'+side)-origin('shin'+side)
        l1,l2 = np.linalg.norm(thigh),np.linalg.norm(shin)
        horizontal = (center+hip-target)[[0,2]]
        cap = target[1]-hip[1]+np.sqrt((l1+l2-.001)**2-horizontal@horizontal)
        center[1] = -np.logaddexp(-62*center[1],-62*cap)/62
        legs.append((s,side,hip,target,rot,thigh,shin,l1,l2))
    if heights is None:
        return center[1]
    center[1] = heights[round(t*4)]
    set_global('spine',hips)
    keys['position'] = bind[ids['root'],:3,:3].T@center
    for s,side,hip,target,rot,thigh,shin,l1,l2 in legs:
        start = center+hip
        leg = target-start
        length = min(np.linalg.norm(leg),l1+l2-.00065)
        axis = unit(leg)
        pole = np.array([s*.105,0,1.])
        along = (l1*l1+length*length-l2*l2)/(2*length)
        knee = axis*along+unit(pole-axis*(axis@pole))*np.sqrt(max(0,l1*l1-along*along))
        set_global('thigh'+side,aim(thigh,knee))
        set_global('shin'+side,aim(shin,axis*length-knee))
        set_global('foot'+side,rot)
    roll = (f[12,1]-f[11,1])*.004
    for i,b in enumerate((.5,.82,1.),1):
        set_global('spine.%03d'%i,rotate('z',roll*b)@rotate('x',lean*b)@rotate('y',yaw*b))
    set_global('spine.004',rotate('x',lean*.90)@rotate('y',yaw*.4))
    set_global('spine.006',rotate('x',.04+(a[0,1]-a[8,1]-6)*.006)@rotate('y',yaw*.15))
    # Near elbow and wrist remain visible. Use opposite phase for the hidden far arm.
    for s,side,j in [(1,'.L',11),(-1,'.R',12)]:
        near = pose(t+(10.5 if s==1 else 0))[0]
        dirs = []
        for k,r in [(12,j),(14,j+2)]:
            dz,down = near[k+2,:2]-near[k,:2]
            dx = f[r+2,0]-f[r,0]
            if k==12:
                dx = s*max(19,abs(dx))
            dirs.append(np.array([dx,-down,dz]))
        upper = aim(origin('forearm'+side)-origin('upper_arm'+side),dirs[0])
        lower = rotate('x',-.17) @ aim(origin('hand'+side)-origin('forearm'+side),dirs[1])
        set_global('upper_arm'+side,upper)
        set_global('forearm'+side,lower)
        set_global('hand'+side,rotate('x',.15)@lower)
    return keys
heights = None
bounds = np.array([frame(i/4) for i in range(84)])
heights = np.minimum(bounds,gaussian_filter1d(bounds,2.,mode='wrap'))
frames = [frame(i/4) for i in range(84)]
for n in frames[0]:
    for k in range(1,len(frames)):
        if n!='position' and frames[k][n]@frames[k-1][n]<0:
            frames[k][n]*=-1
json.dump({k:[v[k].tolist() for v in frames] for k in frames[0]},open(sys.argv[2],'w'))
