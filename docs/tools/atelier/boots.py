"""Crepsley's riding boots. Rest-space dimensions in mm, source UVs in wardrobe pixels."""
from math import sin, cos, tau, copysign
from tailor import mesh, outfit


def build():
    for sign, side in [(1, '.L'), (-1, '.R')]:
        _boot(sign, side)


def _boot(sign, side):
    def part(label, rings, closed=False):
        verts, faces, weights, tex = [], [], [], []
        n = len(rings[0])
        for ring in rings:
            for x, y, z, u, v in ring:
                # Match original Biped ankle, tibia axis and turned-out toes.
                h = min(1., max(0., (z - 115) / 423))
                cx = 87.4 - 16.1*h
                verts.append((sign*(cx + .978*x - .208*y)*.001,
                              (.208*x + .978*y - 11.5*h)*.001, z*.001))
                shin = min(1., max(0., (z-97) / 65))
                toe = min(1., max(0., (-y-97) / 55))
                weights.append({b+side: w for b, w in (
                    ('Shin', shin), ('Foot', (1-shin)*(1-toe)),
                    ('Toe', (1-shin)*toe)) if w > 0})
                tex.append((u, v))
        m = len(rings)
        for j in range(m if closed else m-1):
            for i in range(n):
                b, t = j*n, ((j+1) % m)*n
                k = (i+1) % n
                faces.append([b+i, b+k, t+k, t+i])
        if not closed:
            faces += [list(reversed(range(n))), list(range((m-1)*n, m*n))]
        if sign < 0:
            faces = [f[::-1] for f in faces]
        mesh(label+side, verts, faces, weights, outfit, lambda i, f: tex[i])

    angles = [tau*i/32 for i in range(32)]

    def oval(a, width, front, rear, exponent=.78):
        s, c = sin(a), cos(a)
        x = width*copysign(abs(s)**exponent, s)
        y = (rear-front)*.5 - (rear+front)*.5*copysign(abs(c)**exponent, c)
        return x, y

    # Ground contact at heel and forefoot. The waist of the sole rises
    # towards the heel block. Gold-brown welt sits proud of the vamp.
    def outsole(width, front, rear, dz, v):
        row = []
        for a in angles:
            x, y = oval(a, width, front, rear, .71)
            arch = min(1., max(0., (y+111)/90))
            z = 2 + dz + 31*arch*arch*(3-2*arch) + .22*max(0., -y-166)
            u = 1440 + 13*sin(a)
            row.append((x*(1+.085*cos(a)), y, z, u, v-30*arch))
        return row

    part('Welt', [outsole(*r) for r in (
        (53, 200, 66, 0, 484), (55, 202, 68, 2, 482),
        (56, 203, 69, 10, 481), (55, 202, 69, 12, 478),
        (56, 203, 69, 13, 475), (54, 201, 67, 16, 477))])
    heel = []
    for z, w, v in [(2, 43, 485), (4, 45, 482), (33, 48, 461), (40, 47, 457)]:
        row = []
        for a in angles:
            x, y = oval(a, w, 46, 37, .56)
            row.append((x, y+28, z, 1097+y*.53, v))
        heel.append(row)
    part('Stacked heel', heel)

    leather = []
    # Height at toe and heel, half width, anterior and posterior extents,
    # UV endpoints along the corresponding photographed leather contour.
    for z0, z1, w, front, rear, u0, u1, v0, v1 in [
        (14, 40, 50, 198, 65, 923, 1126, 468, 441),
        (26, 51, 52, 199, 66, 922, 1125, 463, 438),
        (42, 63, 53, 192, 65, 926, 1124, 453, 434),
        (53, 70, 52, 175, 65, 943, 1123, 447, 429),
        (60, 76, 52, 140, 64, 977, 1122, 436, 423),
        (75, 87, 52, 114, 63, 994, 1120, 420, 416),
        (94, 98, 51, 92, 60, 1011, 1118, 402, 405),
        (113, 109, 50, 75, 58, 1026, 1118, 400, 404),
        (135, 135, 51, 61, 58, 1031, 1104, 341, 343),
    ]:
        ring = []
        for a in angles:
            x, y = oval(a, w, front, rear, .73 if z0 < 62 else .92)
            p = (y+front)/(front+rear)
            q = p*p*(3-2*p)
            ring.append((x*(1+.068*cos(a)), y, z0+(z1-z0)*q if z0>=42 else 2+(z0-4)+max(0.,-y-166)*.22 + 31*min(1,max(0,(y+111)/90))**2*(3-2*min(1,max(0,(y+111)/90))),
                         u0+(u1-u0)*p, v0+(v1-v0)*q))
        leather.append(ring)
    # Shaft creases follow the sculpted folds in the ankle section.
    for z, w, front, rear, v, fold in [
        (152, 49, 56, 56, 335, 2),
        (162, 46, 49, 55, 325, 7),
        (177, 52, 58, 58, 310, 9),
        (184, 51, 57, 57, 306, 9),
        (196, 48, 51, 53, 300, 6),
        (209, 54, 60, 61, 288, -6),
        (218, 53, 56, 57, 280, -7),
        (231, 49, 52, 55, 271, -9),
        (259, 52, 54, 58, 247, -5),
        (309, 59, 57, 69, 206, -2),
        (372, 63, 61, 74, 166, 0),
        (462, 65, 64, 72, 152, 0),
    ]:
        ring = []
        for a in angles:
            s, c = sin(a), cos(a)
            ring.append((w*s, -(front if c>0 else rear)*c, z+fold*sin(2*a+.4),
                         1453 + (29 if v>258 else 39)*s, v))
        leather.append(ring)
    part('Vamp and shaft', leather)

    # Roll-over red cuff, including return lining and a raised brass welt.
    cuff = []
    for w, z, drop, v, uv_drop, span in [
        (64, 419, 41, 126, 20, 45),
        (74, 414, 41, 144, 31, 57),
        (75, 416, 41, 141, 30, 56),
        (75, 422, 41, 140, 29, 55),
        (75, 424, 41, 134, 27, 55),
        (70, 469, 7, 86, 5, 51),
        (71, 480, 2, 77, 3, 50),
        (69, 482, 1, 73, 1, 49),
        (64, 480, 1, 81, 0, 31),
        (63, 465, 2, 90, 0, 30),
    ]:
        ring = []
        for a in angles:
            depth = max(0, 1-abs(sin(a)))**1.5 if cos(a)>0 else 0
            u = 1271 + min(span,43)*sin(a)
            # Sample continuous brass bands from the sheet's collar edge.
            if z in (414,416,422):
                u = 407 + 23*sin(a)
                uv_y = v+475
            else:
                uv_y = v + uv_drop*depth
            ring.append(((w-3)*sin(a), -1.06*w*cos(a)+4, z-drop*depth, u, uv_y))
        cuff.append(ring)
    part('Crimson turnback', cuff, True)

    strap = []
    for w, h, v in [(50,-13,736), (55,-14,744), (57,-12,739),
                    (57,12,721), (56,14,717), (50,14,726)]:
        strap.append([(w*sin(a), -1.26*w*cos(a)-4, 128+h+11*cos(a),
                       770 + 20*sin(a), v) for a in angles])
    part('Ankle strap', strap, True)

    # The outer buckle leans towards the instep. Its prong and frame
    # use a small region of the brass button to avoid a material split.
    def bar(x, y, w, d, z, h):
        rows = []
        for level, scale, v in [(z,.84,808), (z+.8,1,796),
                                (z+h-.8,1,784), (z+h,.84,766)]:
            row = []
            for a in angles[::4]:
                dx, dy = oval(a,w*scale,d*scale,d*scale,.24)
                xx, yy = x+dx,y+dy
                row.append((.83*xx+.56*yy, .83*yy-.56*xx,
                            level-.13*yy, 616+17*sin(a),v))
            rows.append(row)
        part('Brass buckle',rows)
    for z in [113,152]:
        bar(63,0,3.8,24,z,5)
    for y in [-21,21]:
        bar(63,y,3.6,3,114,42)
    bar(66,10,2,12,134,3.5)
