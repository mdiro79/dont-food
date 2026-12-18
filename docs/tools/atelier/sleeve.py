"""Tailored sleeves and relaxed hands. Construction coordinates are in millimetres."""
from math import cos, sin, tau

from tailor import mesh, outfit


def build():
    for side in (-1, 1):
        dress_arm(side)


def dress_arm(side):
    suffix = '.L' if side == 1 else '.R'
    arm, fore, hand = ('Arm'+suffix, 'Forearm'+suffix, 'Hand'+suffix)

    def skin(x):
        if x <= 449:
            return {arm: 1.0}
        if x < 557:
            f = (x - 449) / 108
            return {arm: 1.0 - f, fore: f}
        if x <= 765:
            return {fore: 1.0}
        if x >= 798:
            return {hand: 1.0}
        f = (x - 765) / 33
        return {fore: 1.0 - f, hand: f}

    def loft(name, rows, sample, segments=20, bone=None):
        vertices, uv, faces = [], [], []
        for i, row in enumerate(rows):
            base = len(vertices)
            for j in range(segments):
                x, y, z, u, v = sample(*row, j * tau / segments)
                vertices.append((side*x/1000., y/1000., (1510+z)/1000.))
                uv.append((u, v))
                if i:
                    a, b = base+j, base+(j+1) % segments
                    faces.append((a-segments, a, b, b-segments))
        faces.extend([tuple(range(segments)), tuple(reversed(range(base, base+segments)))])
        if side < 0:
            faces = [f[::-1] for f in faces]
        weights = bone or [skin(abs(x)*1000.) for x, _, _ in vertices]
        mesh(name+suffix, vertices, faces, weights, outfit, lambda i, _: uv[i])

    # The arm rotates down from the T-pose. Its +Z edge becomes the outer seam.
    def wool(x, r, u, v, w, fold, a):
        c, s = cos(a), sin(a)
        q = s * .89 + c * .11
        radius = r * (1 + .018*cos(3*a+x*.02))
        return (x+fold*(s-.45*c), -c*radius, s*radius*.96, u+3-.64*w*q, v-.15*w*q)

    loft('Gabardine', [
        (123, 15, 154, 97,  8,  0), (131, 43, 155, 102, 11, 0),
        (149, 66, 156, 110, 15, 2), (174, 76, 156, 119, 18, 3),
        (193, 81, 155, 128, 19, 3), (227, 80, 154, 142, 20, 1),
        (268, 74, 153, 158, 23, 7), (298, 69, 150, 173, 25, 12),
        (310, 71, 150, 178, 25, 12), (332, 66, 149, 190, 27, 8),
        (361, 65, 146, 202, 25, -5), (389, 59, 143, 215, 25, -10),
        (412, 57, 141, 225, 22, -9), (425, 60, 139, 231, 21, -6),
        (443, 55, 137, 239, 21, -3), (457, 54, 134, 246, 22, 6),
        (467, 58, 131, 251, 22, 7), (479, 59, 130, 256, 21, 7),
        (489, 55, 128, 263, 21, 8), (504, 54, 126, 269, 20, 2),
        (518, 57, 125, 275, 19, -4), (528, 58, 124, 280, 20, -3),
        (550, 57, 120, 292, 20, 0), (581, 54, 116, 305, 20, 3),
        (620, 49, 110, 324, 18, 0), (662, 44, 104, 339, 17, 0),
        (695, 42, 103, 341, 16, 0)], wool, 28, None)

    def turned(x, r, v, a):
        return (x + (770-x)*.065*sin(a), -cos(a)*r, sin(a)*r*.96,
                80-19*sin(a)-.11*(v-725), v)

    loft('Folded velvet', [
        (662, 42, 755), (659, 55, 711), (658, 61, 674), (660, 63, 663),
        (665, 64, 671), (672, 62, 680), (707, 57, 728), (745, 55, 776),
        (759, 55, 793), (764, 54, 799), (766, 51, 803), (766, 41, 805)
    ], turned, 24, fore)
    loft('Linen', [(760, 44), (765, 45), (775, 44), (778, 41), (778, 32)],
         lambda x, r, a: (x, -cos(a)*r, sin(a)*r*.84, 82+18*sin(a), 818+.3*(x-769)+3*sin(a)),
         20, fore)

    # Domed gilt buttons, with their local axial direction turned away from the torso.
    for at, base in [(692, 56.0), (734, 53.0)]:
        def button(h, r, a):
            y, z = -r*cos(a), h+base
            return (at-r*sin(a), .8*y-.6*z, .6*y+.8*z, 628+3*r*cos(a), 676-3*r*sin(a))
        loft('Gilt', [(-4, 9.5), (0, 11), (3, 10.6), (4.8, 9), (6.2, 6), (7, 2)],
             button, 20, fore)

    def palm(x, width, thickness, dz, u, v, spread, a):
        y = -cos(a)
        return (x, width*y, dz + thickness*sin(a) - 5*y*y, u+spread*y, v)
    loft('Hand', [
        (754, 33, 25, 0, 1640, 821, 31), (780, 34, 24, 0, 1640, 810, 32),
        (799, 36, 24, -1, 1640, 785, 34), (819, 42, 24, -2, 1640, 752, 38),
        (844, 46, 22, -1, 1640, 707, 44), (858, 46, 19, -1, 1640, 680, 47),
        (866, 45, 16, -1, 1640, 662, 44), (874, 36, 11, -1, 1640, 648, 32)
    ], palm, 24)

    # Progressively curl the fingers in towards the palm. Sweep each cross section
    # perpendicular to the local phalanx so the tips stay rounded in profile.
    fingers = [
        (-33, 11.6, 1.00, .81, 1599, 550), (-10, 11.8, 1.07, .96, 1643, 541),
        (12, 10.9, .99, 1.1, 1680, 554), (32, 9.6, .82, 1.29, 1714, 596)]
    for i, (offset, thickness, length, curl, u, top) in enumerate(fingers):
        def digit(x, drop, tilt, radius, v, a):
            r = thickness*radius
            return (854+x*length+r*sin(a)*sin(tilt*curl),
                    offset*(1+.0018*x) - r*cos(a),
                    -drop*curl + r*sin(a)*cos(tilt*curl) - .004*offset**2,
                    u-(7 if i<3 else 5)*cos(a)*radius,
                    top+(658-top)*v)
        loft('Finger', [
            (0, 0, 0, 1, 1), (12, .5, .12, 1.07, .88), (22, 2, .22, .95, .73),
            (41, 7, .35, .89, .52), (49, 11, .56, .94, .46),
            (56, 16, .69, .84, .39), (69, 28, .83, .78, .23),
            (74, 34, .94, .8, .19), (81, 45, 1.02, .72, .07),
            (83, 49, 1.02, .57, .025), (84, 51, 1.02, .28, 0)
        ], digit, 12, hand)

    loft('Thumb', [
        (797, -21, -8, 14, 1589, 742), (811, -32, -11, 17, 1572, 719),
        (827, -44, -15, 16, 1566, 693), (844, -54, -19, 13, 1559, 678),
        (858, -57, -25, 12, 1555, 666), (876, -57, -32, 11, 1549, 655),
        (885, -56, -34, 9, 1546, 650), (890, -55, -34, 4, 1546, 648)
    ], lambda x, y, z, r, u, v, a: (x, y-r*cos(a), z+r*sin(a), u-.45*r*cos(a), v),
         16, hand)
