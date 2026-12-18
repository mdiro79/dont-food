"""Pattern pieces fitted around the rest-pose Biped. Keep the two vents independent."""
from tailor import *
from math import sqrt

def weight(z):
    chest=clamp((z-1.235)/.18)
    hip=clamp((1.28-z)/.13)
    return {'Hips':hip,'Spine':1-hip-chest,'Chest':chest}

def vest():
    # yoke to points. Project the brocade across the curved front.
    rows=[(1.563,.072,.057,538,48),(1.536,.138,.089,552,65),
          (1.51,.19,.107,566,78),(1.44,.177,.118,610,81),
          (1.379,.163,.117,651,75),(1.32,.154,.107,697,71),
          (1.25,.148,.106,745,71),(1.18,.15,.107,790,78),
          (1.15,.152,.113,812,87),(1.108,.155,.113,840,93)]
    vs=[]; uv=[]; weights=[]
    for z,rx,ry,v,w in rows:
        for i in range(64):
            a=tau*i/64
            d=abs(sin(a))
            edge=clamp((1.18-z)/.07)
            dy=abs(d-.34)
            vs.append((rx*sin(a),-ry*cos(a)-.004,z+edge*dy*.091*(1.55 if d<.34 else 1.)))
            uv.append((1187+sin(a)*w,v-edge*dy*(136 if d<.34 else 72)))
            weights.append(weight(z))
    mesh('Brocade waistcoat',vs,grid(len(rows),64,flip=True),weights,outfit,lambda i,f:uv[i])
    # A separate linen band follows the throat. The two folded points sit
    # beneath the standing collar, above the black knot.
    linen=solid('ead4b6')
    vs=[]
    for z,rx,ry in [(1.491,.059,.079),(1.552,.062,.083),(1.59,.066,.088),
                    (1.612,.069,.086),(1.615,.065,.082),(1.597,.062,.075)]:
        for i in range(48):
            a=tau*i/48
            vs.append((rx*sin(a),-ry*cos(a),z-.025*max(0,cos(a))**4))
    mesh('Linen band',vs,grid(6,48),'Chest',linen)
    for k in (-1,1):
        panel=[(.003,-.115,1.566),(.042,-.088,1.601),(.049,-.093,1.578),
               (.045,-.128,1.533),(.019,-.128,1.55)]
        o=mesh('Shirt collar',[(k*x,y,z) for x,y,z in panel],
               [(0,1,4),(1,2,4),(4,2,3)] if k<0 else [(4,1,0),(4,2,1),(3,2,4)],
               'Chest',linen)
        thickness(o,.004)
    vs=[]; uv=[]
    for z,rx,y,v,w in [(1.417,.003,-.139,592,1),(1.44,.024,-.137,587,22),
            (1.46,.036,-.137,570,33),(1.494,.037,-.136,555,25),
            (1.52,.057,-.129,544,40),(1.539,.052,-.129,538,38),
            (1.55,.032,-.123,542,23),(1.562,.026,-.115,539,17)]:
        for i in range(29):
            s=i/14-1
            r=clamp((z-1.49)/.05)
            vs.append((s*rx,y+.018*s*s+.009*r*abs(s)**3,z+.003*r*abs(s)))
            uv.append((214+s*w*(1-.45*r),v+19*r-4*r*abs(s)))
    bib=mesh('Silk cravat',vs,grid(8,29,False),'Chest',portrait,lambda i,f:uv[i])
    thickness(bib,.009)

def coat():
    # Each entry: height, widths, neckline azimuth, front and rear pattern landmarks.
    rows=[
      (1.59,.081,.076,.44,68,38,47,63,40),
      (1.583,.141,.099,.46,78,40,83,72,78),
      (1.558,.201,.117,.42,94,37,110,87,108),
      (1.488,.207,.132,.43,117,39,104,111,102),
      (1.440,.194,.136,.435,144,40,97,135,94),
      (1.375,.184,.129,.403,178,39,91,170,89),
      (1.313,.164,.122,.406,213,39,85,205,83),
      (1.234,.163,.121,.46,252,42,78,244,71),
      (1.178,.167,.123,.53,280,47,79,274,72),
      (1.148,.172,.124,.57,301,50,82,290,74),
      (1.099,.181,.128,.594,329,56,89,320,78),
      (1.046,.191,.132,.67,355,58,95,348,85),
      (.978,.206,.137,.745,397,62,102,395,93),
      (.914,.221,.142,.835,428,65,112,432,102),
      (.853,.237,.154,1.,451,69,117,474,112),
      (.773,.244,.16,1.12,459,71,120,501,118)]
    for sign,leg in [(1,'Tail.L'),(-1,'Tail.R')]:
        vs=[]; uv=[]; weights=[]
        n=32
        for z,r,h,opening,y,u,umax,v,w in rows:
            flare=clamp((1.066-z)/.28)
            for i in range(2*n+1):
                t=i/n
                a=opening+(pi/2-opening)*t if t<1 else pi/2+(pi/2-.155*flare)*(t-1)
                x=r*sin(a)
                depth=-h*cos(a)+.054*flare**2+.013*flare
                cut=clamp((.974-z)/.19)
                high=z+cut*(.19-.058*t if t<1 else .15*(2-t)-.018)
                # Front facing rolled edge. Side seams lead into the two vents.
                if i<3: depth-=.007*(1-i/3)
                if z>1.5: high+=.022*clamp((z-1.5)/.042)*(sin(a)**2-.48)
                if t<=1:
                    start=u+clamp((z-1.25)/.15)*(.72*(umax-u))
                    px=start+(umax-start)*sin(t*pi/2)
                    py=max(y+cut*t*31,110+px*.11)
                    uv.append((281+sign*px,py))
                else:
                    px=sin(a)*w
                    py=max(v+cut*(73*(t-1)-22*(2-t)),58+px*.32)
                    uv.append((697-sign*px,py))
                vs.append((sign*x,depth,high))
                skin=weight(z)
                if z<1.06:
                    move=clamp((1.045-z)/.115)
                    skin={leg:move,'Hips':1-move}
                weights.append(skin)
        # Separate the front and back UV islands without splitting the side seam.
        def coords(i,f):
            if i%(2*n+1)==n and f%(2*n)>=n:
                z,_,_,_,_,_,_,v,w=rows[i//(2*n+1)]
                return (697-sign*w,max(v-clamp((.974-z)/.19)*22,58+w*.32))
            return uv[i]
        o=mesh('Embroidered coat',vs,grid(len(rows),2*n+1,False,sign==1),weights,outfit,coords)
        thickness(o,.004)
        lapel(sign)

def thickness(obj,d):
    import bpy
    mod=obj.modifiers.new('Facing','SOLIDIFY')
    mod.thickness=d
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.modifier_move_up(modifier=mod.name)
    bpy.ops.object.modifier_apply(modifier=mod.name)

def lapel(sign):
    vs=[];uv=[];weights=[]
    for z,x,x2,y,u,u2,v in [(1.245,.075,.078,-.118,43,45,245),
         (1.33,.061,.084,-.132,39,51,202),(1.405,.076,.121,-.139,36,68,158),
         (1.48,.079,.153,-.14,36,89,108),(1.505,.071,.156,-.129,35,94,99),
         (1.535,.062,.091,-.116,34,41,81),(1.594,.046,.076,-.099,38,43,78)]:
        for i in range(12):
            t=i/11
            x0=x+(x2-x)*t
            vs.append((sign*x0,y+(x0*x0-x*x)*1.79-.008*sin(pi*t),z))
            uv.append((281+sign*(u+(u2-u)*t),v))
            weights.append(weight(z))
    o=mesh('Notched lapel',vs,grid(7,12,False,sign<0),weights,outfit,lambda i,f:uv[i])
    thickness(o,.005)

def collar():
    verts=[];uv=[]
    for r,h,z,k,v in [(.084,.093,1.535,.44,760),(.089,.09,1.578,.47,748),
                      (.107,.097,1.637,.52,702),(.124,.107,1.667,.55,682),
                      (.124,.107,1.672,.55,661),(.12,.103,1.674,.55,651),
                      (.116,.1,1.669,.55,644),(.093,.085,1.605,.55,680),
                      (.074,.078,1.557,.48,715)]:
        for j in range(57):
            t=j/28-1
            a=t*(pi-k)
            verts.append((r*sin(a),h*cos(a),z+.018*cos(a)))
            uv.append((695-r*430*sin(a),29 if v<670 and v>=651 else 40+19*clamp((v-680)/80)))
    # Use the narrow gold rim from the fastener on the welt.
    def mapping(i,f):
        if f//56 in (3,4,5):return (614,779+(i//57-3)*7)
        return uv[i]
    mesh('Standing collar',verts,grid(9,57,False,True),'Chest',outfit,mapping)

def build():
    vest()
    coat()
    collar()
