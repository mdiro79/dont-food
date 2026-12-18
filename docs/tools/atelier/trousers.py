"""Tailored breeches and hip fittings in the original Biped leg rest space."""
from math import cos, sin, tau, pi
from tailor import mesh, solid, outfit


def trousers():
    # Height, leg axis, forward offset, radii, diagonal and rear creases, shin weight.
    # Rings include a few narrower ridges where cloth gathers above the boot.
    cuts = [
        (.435, .076, -.009, .050, .055, 0, 0, 1),
        (.473, .074, -.010, .057, .061, 0, 0, .98),
        (.491, .073, -.011, .060, .067, .007, .004, .91),
        (.501, .072, -.012, .064, .071, .010, .010, .85),
        (.508, .072, -.013, .063, .070, .011, .009, .79),
        (.517, .072, -.016, .058, .061, .010, .007, .69),
        (.534, .072, -.016, .061, .064, .004, .009, .55),
        (.545, .071, -.019, .060, .064, .001, .006, .45),
        (.553, .071, -.018, .059, .061, -.001, .005, .37),
        (.568, .070, -.014, .062, .069, -.009, .005, .25),
        (.575, .070, -.011, .064, .068, -.012, .008, .18),
        (.591, .070, -.009, .060, .066, -.015, .007, .12),
        (.602, .070, -.009, .061, .066, -.013, .006, .08),
        (.620, .070, -.009, .065, .069, -.010, .005, .02),
        (.635, .070, -.010, .063, .067, -.009, .003, 0),
        (.680, .071, -.009, .064, .073, -.007, 0, 0),
        (.750, .073, -.006, .070, .085, 0, 0, 0),
        (.815, .075, -.004, .074, .091, .009, 0, 0),
        (.846, .075, -.002, .075, .096, .012, 0, 0),
        (.863, .075, -.001, .075, .093, .015, 0, 0),
        (.878, .076, 0, .076, .098, .014, 0, 0)
    ]
    verts, faces, weights = [], [], []
    seam = {}

    def put(x, y, z, shin=0, hip=0):
        # The two mirror panels share vertices along their fly and seat.
        key = (round(y, 6), round(z, 6))
        if x == 0 and key in seam:
            return seam[key]
        if x == 0:
            seam[key] = len(verts)
        verts.append((s*x, y, z))
        weights.append({'Shin'+side: shin, 'Thigh'+side: 1-shin-hip, 'Hips': hip})
        return len(verts)-1

    def stitch(lo, hi):
        for a,b,c,d in zip(lo,lo[1:],hi[1:],hi):
            faces.append((a,b,c,d) if s==1 else (d,c,b,a))

    for s, side in [(1,'.L'), (-1,'.R')]:
        prev = []
        for z, cx, cy, rx, ry, slant, wrinkle, shin in cuts:
            ring = []
            for i in range(-16,16):
                a = pi*i/16
                u,v = cos(a),sin(a)
                # Narrow front press line and shallow adjacent seam.
                r = 1 + .021*(-v)**24 - (.017 if i in [-1,1] else 0)
                ht = z+slant*u+wrinkle*sin(2*a+s*.35)
                if z>.81:
                    ht -= .039*max(0,-u)**3*(z-.81)/.068
                ring.append(put(max(.001,cx+rx*u*r), cy+ry*v*r, ht, shin))
            ring.append(ring[0])
            if prev:
                stitch(prev,ring)
            prev = ring

        # A gusset joins the last two independent leg rings to one waistband.
        ring = []
        for i in range(-16,17):
            t=abs(i)
            if t>=10:
                k=(16-t)/6
                ring.append(put(0, (-.093 if i<0 else .109)*k, .852+.070*k*k, hip=1))
            else:
                a=pi*i/20
                ring.append(put(.154*cos(a), .008+.104*sin(a), .922+.012*cos(a), hip=.43+.53*(t/10)**3))
        stitch(prev,ring)
        prev = ring[6:-6]
        for z,rx,ry,cy,hip in [
                (.949,.155,.110,.008,.61), (.967,.156,.113,.008,.73),
                (1.015,.157,.112,.006,.93), (1.060,.151,.108,.003,1),
                (1.104,.146,.105,.000,1), (1.146,.144,.103,.000,1)]:
            ring = []
            for i in range(-10,11):
                a=pi*i/20
                ring.append(put(0 if abs(i)==10 else rx*cos(a),cy+ry*sin(a),z,
                                hip=1 if abs(i)==10 else hip))
            stitch(prev,ring)
            prev=ring
    mesh('Wool trousers',verts,faces,weights,solid('321923'))


def belt():
    # Wrap the unadorned segment of leather between the keeper and punched holes.
    pts, faces, uv = [], [], []
    n=48
    for z,rx,ry,v in [(1.100,.147,.106,743),(1.102,.150,.1095,742),
                      (1.145,.150,.1095,712),(1.147,.147,.106,711)]:
        for i in range(n):
            t=tau*i/n
            pts.append((rx*sin(t),-ry*cos(t),z))
            uv.append((779+25*(i%2),v))
            if len(pts)>n:
                a=len(pts)-1-n
                b=a+1 if i<n-1 else a+1-n
                faces.append((a,b,b+n,a+n))
    mesh('Oiled belt',pts,faces,'Hips',outfit,lambda i,f:uv[i])

    # Rounded rectangular brass section with a small beveled rim.
    pts,faces,uv=[],[],[]
    for w,h,y in [(.036,.031,-.108),(.037,.032,-.114),(.035,.030,-.117),
                  (.030,.025,-.117),(.028,.023,-.114),(.028,.023,-.108)]:
        for c in range(4):
            for j in range(5):
                a=pi*(c+j/4)/2
                x=(w-.004)*(1 if c in [0,3] else -1)+.004*cos(a)
                z=(h-.004)*(1 if c<2 else -1)+.004*sin(a)
                pts.append((x,y,1.125+z))
                uv.append((845+x*1000,733-z*1000))
    for k in range(6):
        for i in range(20):
            j=(i+1)%20
            b=(k+1)%6
            faces.append((20*k+i,20*k+j,20*b+j,20*b+i))
    mesh('Buckle',pts,faces,'Hips',outfit,lambda i,f:uv[i])

    pts,faces=[],[]
    for x,r in [(-.038,.002),(-.035,.004),(-.013,.003),(-.010,.0008)]:
        for i in range(8):
            t=tau*i/8
            pts.append((x,-.116+r*cos(t),1.125+r*sin(t)))
            if len(pts)>8:
                a=len(pts)-9
                b=a+1 if i<7 else a-7
                faces.append((a,b,b+8,a+8))
    mesh('Buckle pin',pts,faces,'Hips',solid('d6a261'))


def sheath():
    # Perspective-free UV strips fitted to the blade housing, keeper and hilt.
    pts,faces,uv,weights=[],[],[],[]
    n=20
    for v,u,r in [(850,1027,2),(837,1024,6),(820,1023,10),(790,1022,15),
                  (715,1020,19),(664,1019,21),(658,1019,21),(656,1019,25),
                  (629,1018,26),(626,1018,25),(623,1015,16),(580,1013,13),
                  (575,1013,13),(573,1013,18),(565,1012,18),(559,1012,10),
                  (557,1012,2)]:
        z=1.177-(v-557)*.00082
        x=.106+.014*(v-557)/293
        thigh=max(0,min(.90,(1.104-z)*5.35))
        for i in range(n):
            a=tau*i/n
            pts.append((x+.001*r*sin(a),-.111-.00069*r*cos(a),z))
            uv.append((u+.90*r*sin(a),v))
            weights.append({'Hips':1-thigh,'Thigh.L':thigh})
            if len(pts)>n:
                b=len(pts)-1-n
                c=b+1 if i<n-1 else b+1-n
                faces.append((b,c,c+n,b+n))
    faces.extend([tuple(reversed(range(n))),tuple(range(len(pts)-n,len(pts)))])
    mesh('Sheathed knife',pts,faces,weights,outfit,lambda i,f:uv[i])


def build():
    trousers()
    belt()
    sheath()
