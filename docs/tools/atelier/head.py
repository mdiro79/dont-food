"""Model in landmark coordinates measured on the head study. Profile depth,
front width and crown section use separate scales to correct for perspective."""
from tailor import *
from math import exp,sqrt,atan2
S=.00153

def point(x,y,v):
    return (S*x,(y-406)*.00136,1.94-(v-10)*S)

def features():
    # Height down from top, half width, front plane, nose, alar width,
    # corner depth, rear, texture sample row and width.
    rows=[
    (27,20,365,0,1,399,446,37,22),
    (40,39,348,0,1,392,460,48,36),
    (55,46,338,0,1,390,465,61,41),
    (74,48,330,1,7,389,468,75,43),
    (83,47,328,2,7,390,467,83,44),
    (91,47,326,4,7,390,466,91,44),
    (96,46,329,6,6,391,466,96,44),
    (101,46,331,9,5,392,465,101,44),
    (108,47,329,12,5.6,393,464,108,44),
    (114,46,328,14,6,394,461,114,43),
    (122,44,327,17,7,395,457,122,42),
    (128,43,325,19,8,396,450,128,41),
    (132,42,324,19,8,397,444,132,40),
    (135,42,324,13,7,397,436,135,40),
    (138,41,323,3,7,397,429,138,39),
    (144,41,321,0,1,397,422,144,39),
    (148,41,319,0,1,395,416,148,39),
    (150,41,321,0,1,394,409,150,39),
    (153,41,320,0,1,392,402,153,39),
    (157,40,323,0,1,387,397,157,39),
    (161,38,326,0,1,374,390,161,37),
    (166,32,324,0,1,360,382,166,32),
    (172,25,321,0,1,348,367,172,26),
    (177,19,322,0,1,342,350,177,20),
    (181,11,325,0,1,335,342,180,13),
    (183,.3,330,0,1,331,332,181,1)]
    n=72
    verts=[]; uv=[]
    for v,r,front,nose,width,side,back,py,rx in rows:
        for i in range(n):
            a=tau*i/n
            x=r*sin(a)
            if cos(a)>0:
                y=front+(side-front)*(1-cos(a))**1.45
                y-=nose*exp(-(x/width)**2)
                def bump(px,py,w,h):
                    return exp(-((abs(x)-px)/w)**2-((v-py)/h)**2)
                y+=6*bump(22,101,13,6)-4*bump(29,113,11,8)
                y-=3*bump(18,92,14,4)+5*bump(10,132,4,4)+1.8*bump(21,101,7,3)
                y+=3*bump(29,134,9,12)-3*bump(13,147,8,9)
            else:
                y=side-(back-side)*cos(a)
            # Compress depth behind cheekbone for a clearer side profile.
            y+=3*exp(-((v-130)/7)**2-(x/9)**2)
            verts.append(point(x,y,v))
            u=rx*sin(a) if cos(a)>=0 else rx*(1 if x>0 else -1)
            # Sample identical unscarred skin on the right cheek.
            if u< -18 and 110<=py<=137:
                u=-min(abs(u),26)-.055*(abs(u)-26)
            side_start=interp([(35,355),(89,361),(101,366),(115,363),(134,365),(153,358),(170,335),(183,331)],v)[0]
            t=clamp((y-(front+12))/max(1,side-front-12))
            sx=side_start+t*(min(394,side+1)-side_start)
            uv.append(((146+u,py),(sx,py)))
    material,mapping=face_material(rows,n,uv)
    mesh('Face',verts,grid(len(rows),n,flip=True),'Head',material,mapping)
    for sign in (-1,1):
        # Elliptical sections around the helix, with recessed concha.
        verts=[]; uv=[]
        sections=[(.01,47),(.43,47),(.72,52),(.87,53),(1,51),(.92,43),(.1,31)]
        for rad,w in sections:
            for i in range(24):
                a=tau*i/24
                t=rad*sin(a)
                q=rad*cos(a)*(1-.19*t)
                verts.append(point(sign*(w+q*6+8),406+q*14-t*5,110+t*16))
                uv.append((413+q*12-t*5,110+t*16))
        mesh('Helix',verts,grid(len(sections),24,flip=sign<0),'Head',portrait,lambda i,f:uv[i])
    verts=[];coords=[];weights=[]
    rows=[(118,30,404),(145,36,400),(166,36,396),(181,36,392),(206,39,396),(222,43,398),(248,48,400),(271,50,400)]
    for v,r,c in rows:
        for i in range(40):
            a=tau*i/40
            verts.append(point(r*sin(a),c-r*1.14*cos(a),v))
            coords.append((146+32*sin(a),185+clamp((v-173)/58)*(41-26*abs(sin(a)))))
            weight=clamp((206-v)/40)
            weights.append({'Head':weight,'Neck':1-weight})
    mesh('Throat',verts,grid(len(rows),40,flip=True),weights,portrait,lambda i,f:coords[i])

def hair():
    # Closed, scalloped shell from the widow's peak around to the nape.
    section=[(0,8,383,409),(5,30,360,431),(14,48,344,461),(26,58,333,477),
        (40,65,326,484),(56,67,326,490),(73,69,333,493),(89,68,337,493),
        (108,65,345,488),(125,60,359,480),(147,52,385,470),(166,38,403,460)]
    hairline=[(0,60),(.22,52),(.46,47),(.72,53),(.91,68),(1.02,74),(1.105,84),
        (1.18,86),(1.30,85),(1.52,78),(1.77,85),(1.91,120),(1.93,146),(2.23,160),(2.64,163),(pi,170)]
    n=128
    rings=45
    verts=[];coords=[]
    for j in range(rings+2):
        for i in range(n):
            a=tau*(i/n-.5)
            limit=interp(hairline,abs(a))[0]
            t=min(1,(j+.04)/rings)
            v=limit*t
            r,f,b=interp(section,v)
            # Lifted front wave, softer temple curls and fluted lock channels.
            ripple=(1.65*sin(17*a+v*.112+sin(v*.081)*1.8)+.82*sin(34*a+v*.2)+.55*sin(11*a-v*.14))*min(1,v/15)
            if j==rings+1: ripple-=22
            x=(r+ripple)*sin(a)*(1-.13*clamp((v-109)/32))
            y=(f+b)/2-((b-f)/2+ripple)*cos(a)
            if abs(a)<1.27:
                y+=clamp((t-.53)/.47)**2*max(0,12-abs(a)*8)
                if j==rings+1: y+=10
            if 1.17<abs(a)<1.9:
                x*=1-.18*clamp((v-65)/24)
            if j==rings+1 and abs(a)>1.92: v-=7
            xx=x-5*cos(v*.09)*exp(-v/37)
            verts.append(point(xx,y,v+10+2*sin(5*a+v*.12)*t-4*t))
            # Three measured projections meet at lock boundaries.
            cf=(146+xx*.97,16+v*.70)
            if abs(a)<1.33:
                cf=(146+xx*.935,16+t*(interp([(0,41),(.45,28),(.72,29),(.98,42),(1.14,56),(1.33,63)],abs(a))[0]))
            side=interp([(0,375),(30,363),(50,385),(82,389),(121,390),(146,439),(170,459)],v)[0]
            side_uv=(side+clamp((abs(a)-.78)/1.62)*(interp([(0,414),(17,443),(58,479),(87,478),(112,470),(166,459)],v)[0]-side),20+v*.83)
            if 396<side_uv[0]<436 and 83<side_uv[1]<132:
                side_uv=(438+(side_uv[0]-398)*.62,side_uv[1])
            rear=(1152-xx*.99,17+t*(133-52*(abs(sin(a))**7)))
            coords.append([cf,side_uv,rear])
    def hairmap(i,f):
        a=abs(tau*(((f%n)+.5)/n-.5))
        return coords[i][0 if a<.81 else 1 if a<2.31 else 2]
    mesh('Marcel waves',verts,grid(rings+2,n,flip=True),'Head',portrait,hairmap)
def build():
    features()
    hair()
    curls()

def face_material(rows,n,uv):
    """Bake the overlap of two projectors in linear space for standard glTF.
    Give each strip of the face grid the same texel budget (nose and eyelids)."""
    import numpy as np
    import bpy
    src=next(k for k in portrait.node_tree.nodes if k.type=='TEX_IMAGE').image
    px=np.empty(src.size[0]*src.size[1]*4,dtype=np.float32)
    src.pixels.foreach_get(px)
    px=px.reshape(src.size[1],src.size[0],4)[::-1]
    def bilinear(data,x,y):
        x=np.clip(x,0,data.shape[1]-1.001)
        y=np.clip(y,0,data.shape[0]-1.001)
        i=x.astype(int)
        j=y.astype(int)
        a=(x-i)[...,None]
        b=(y-j)[...,None]
        return (data[j,i]*(1-a)+data[j,i+1]*a)*(1-b)+(data[j+1,i]*(1-a)+data[j+1,i+1]*a)*b
    w,h=768,384
    grid_uv=np.asarray(uv).reshape(len(rows),n,4)
    grid_uv=np.roll(grid_uv,n//2,axis=1)
    grid_uv=np.concatenate([grid_uv,grid_uv[:,:1]],axis=1)
    tx,ty=np.meshgrid(np.linspace(0,1,w),np.linspace(0,1,h))
    fx,fy,sx,sy=bilinear(grid_uv,tx*n,ty*(len(rows)-1)).transpose(2,0,1)
    mask=np.clip((abs(tx-.5)-.121)*15.,0,1)
    blend=(mask**2*(3-2*mask))[...,None]
    # The larger neutral expression shares the same feature landmarks.
    hx=215+(fx-146)*1.266
    hy=np.interp(fy,[37,60,90,101,114,132,138,150,161,181],
                     [296,329,369,382,397,419,426,441,456,481])
    primary=bilinear(px,hx-.5,hy-.5)
    # Restrict projection to skin between the eye and the sideburn.
    cut= np.interp(sy,[40,75,97,111,125,133,145,151,166,183],
                    [358,364,366,366,365,364,360,360,340,330])
    sx=cut + .39*(sx-cut)
    sx=np.minimum(sx,np.interp(sy,[40,70,95,124,134,147,165,183],[358,366,375,373,378,392,361,334]))
    secondary=bilinear(px,sx-.5,sy-.5)
    mix=primary*(1-blend)+secondary*blend
    tex=bpy.data.images.new('HeadUV',width=w,height=h,alpha=False)
    tex.pixels.foreach_set(np.ascontiguousarray(mix[::-1],dtype=np.float32).ravel())
    tex.update()
    tex.pack()
    material=portrait.copy()
    material.name='Complexion'
    next(k for k in material.node_tree.nodes if k.type=='TEX_IMAGE').image=tex
    material['dimensions']=[w,h]
    def uv_map(i,f):
        k=(i+n//2)%n
        if k==0 and f%n==n//2-1: k=n
        return (.5+k*(w-1)/n,.5+(i//n)*(h-1)/(len(rows)-1))
    return material,uv_map

def curls():
    from mathutils import Vector
    def lock(side,knots,out):
        pts=[Vector((x*side,y,z,r)) for x,y,z,r in knots]
        nodes=[]
        for j in range(len(pts)-1):
            a,b,c,d=pts[max(j-1,0)],pts[j],pts[j+1],pts[min(j+2,len(pts)-1)]
            for k in range(5):
                t=k/5
                nodes.append(b+.5*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*(b-c)+d-a))))
        nodes.append(pts[-1])
        vs=[];uv=[]
        aim=Vector((out[0]*side,out[1],out[2]))
        for j,p in enumerate(nodes):
            v=(nodes[min(j+1,len(nodes)-1)]-nodes[max(0,j-1)]).xyz.normalized()
            width=v.cross(aim).normalized()
            normal=width.cross(v).normalized()
            for i in range(12):
                a=tau*i/12
                s=sin(a)
                q=p.xyz+p.w*(s*width+cos(a)*.67*normal)
                vs.append(point(*q))
                f=j/(len(nodes)-1)
                # Same copper highlight ramp along the whole sculpted lock.
                uv.append((115+17*f,22+10*f+6*abs(s)+6*(1-cos(a))))
        mesh('Copper lock',vs,grid(len(nodes),12),'Head',portrait,lambda i,f:uv[i])
    for s in (-1,1):
        for i in range(3):
            y=336+i*9
            x=1+16*i
            lock(s,[(x,y+13,60-i*5,2),(x+5+s*2,y-6,36+i*2,11),
                    (x+11+s*3,y+10,18+i*5+s*2,14-i),(x+9,y+40,15+i*4,11),
                    (x+19,y+70,32+i*4,7),(x+19,y+85,53,1)],(.36,-.71,-.86))
        for i in range(3):
            d=i*14+3*s
            lock(s,[(35+i*4,351+i*6,39+d*1.35,1),(48+i*3,359+i*5,37+d*1.13,9-i),(59+i*2,383,51+d*1.22,14-i*2),
                    (66,408+i*4,53+d,12-i),(64+i,436,51+d,6-i),(61+i*4,446+i*5,39+d*1.42, .35)],(1,-.28,-.35))
        for i in range(3):
            d=i*20
            lock(s,[(37,382,20+d,1),(59,419,39+d,10),(58-i,448,63+d,12-i),
                    (48-i*4,466,77+d,11-i),(35-i*4,476,84+d,7-i),(21-i*2,482-i*4,80+d,.5)],(1,.53,-.25))
        lock(s,[(46,364,61,3),(51,371,80,9),(48,381,99,7),(41,391,125,.4)],(1,-.28,0))
        lock(s,[(46,425,82,2),(51,438,107,10),(45,444,128,9),(35,437,151,.5)],(1,.33,-.1))
        lock(s,[(54,431,83,3),(58,449,112,9),(45,451,143,9),(38,455,159,.5)],(1,.38,0))
