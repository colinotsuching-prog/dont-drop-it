"""Balloon Plaza booths. Run build() in the active Blender scene.
All positions below are booth-local Roblox studs (x, height, front).
"""
from math import sin, cos, pi, radians
import bpy
import bmesh
from mathutils import Vector, Matrix

INK, BLUE, SKY = "243A7A", "2D81E2", "66CAFF"
MINT, WHITE, CREAM = "4DD6BD", "FFFDF6", "FFF1CB"
RED, CORAL, GOLD, LEMON, LILAC = "FF4356", "D83351", "FFC132", "FFDC51", "9771F6"


def material(code):
    mat = bpy.data.materials.get(code)
    if mat is None:
        mat = bpy.data.materials.new(code)
        def linear(value):
            v = int(value, 16) / 255
            return v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4
        mat.diffuse_color = (*[linear(code[i:i+2]) for i in (0, 2, 4)], 1)
        mat.roughness = .42
    return mat


class Booth:
    def __init__(self, vendor):
        self.label = "Pip" if vendor else "Ability"
        x, z, yaw = (41, -8.3, -60) if vendor else (-41, -6.3, 60)
        self.transform = (Matrix.Translation((x, -z, 0)) @ Matrix.Rotation(radians(yaw), 4, 'Z')
                          @ Matrix.Rotation(pi / 2, 4, 'X'))
        self.objects = []

    def shape(self, title, verts, faces, color, bevel=0, smooth=False):
        name = self.label + " • " + title
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(verts, [], faces)
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        if bevel:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2,
                            affect='EDGES', clamp_overlap=True)
        for face in bm.faces:
            face.smooth = smooth and len(face.verts) < 6
        bm.to_mesh(mesh)
        bm.free()
        mesh.transform(self.transform)
        mesh.update()
        mesh.materials.append(material(color))
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        self.objects.append(obj)
        return obj

    def extrusion(self, title, path, front, depth, color, bevel=0):
        return self.rings(title, [[(x, y, z) for x, y in path] for z in (front-depth, front)],
                          color, bevel)

    def rings(self, title, rings, color, bevel=0, smooth=False):
        n = len(rings[0])
        verts = [p for row in rings for p in row]
        faces = [tuple(range(n-1, -1, -1)), tuple(range(len(verts)-n, len(verts)))]
        for offset in range(0, len(verts)-n, n):
            for i in range(n):
                a, b = offset + i, offset + (i+1) % n
                faces.append((a, b, b+n, a+n))
        return self.shape(title, verts, faces, color, bevel, smooth)

    def box(self, title, x, y, z, w, h, d, color, bevel=.08):
        path = [(x + a*w*.5, y + b*h*.5) for a, b in ((-1,-1),(1,-1),(1,1),(-1,1))]
        self.extrusion(title, path, z+d/2, d, color, bevel)

    def pill(self, title, y, w, h, front, depth, color):
        # Parallel outlines give a rolled enamel edge without a face fan.
        sides = []
        for z, pad in ((front-depth,.11), (front-depth+.11,0), (front-.09,0), (front,.09)):
            row = []
            for sign in (1,-1):
                for i in range(13):
                    a = i*pi/12 - sign*pi/2
                    row.append((sign*(w-h)/2 + (h/2-pad)*cos(a), y+(h/2-pad)*sin(a), z))
            sides.append(row)
        self.rings(title, sides, color, smooth=True)

    def lathe(self, title, center, section, color, n=16, tilt=0, forward=False):
        axis = Matrix.Rotation(tilt, 3, 'Z')
        rings = []
        for h, radius in section:
            row = []
            for j in range(n):
                a = 2*pi*j/n
                v = Vector((radius*cos(a), h, radius*sin(a)))
                if forward:
                    v = Vector((v.x, v.z, v.y))
                row.append(tuple(axis @ v + Vector(center)))
            rings.append(row)
        self.rings(title, rings, color, smooth=True)

    def spark(self, x, y, z, size, color=WHITE):
        path = [(x + size*a, y + size*b) for a,b in
                ((0,1),(.23,.26),(.82,0),(.23,-.26),(0,-1),(-.23,-.26),(-.82,0),(-.23,.26))]
        self.extrusion("Sugar star", path, z, .07, color)

    def awning(self, stripe):
        # Quarter-round candy canvas. Each panel has a gentle puff across the width,
        # a piped lip and its own scallop cut into the hanging front.
        for i in range(-4, 5):
            x = 1.8*i
            color = stripe if i % 2 == 0 else WHITE
            sections = []
            for j in range(9):
                angle = j*pi/8 - pi/2
                u, v = sin(angle), cos(angle)
                side = [(10.18,-3.52),(10.18,-2.4),(10.03,-.26),(9.79,1.9),
                        (9.54,2.93),(9.16,3.58),(8.69,3.86),(8.4,3.9),
                        (8.23-.81*v,3.9),(8.16-.81*v,3.83),(8.16-.81*v,3.63),
                        (8.23-.81*v,3.56),(8.59,3.54),(8.98,3.28),(9.24,2.71),
                        (9.57,.47),(9.78,-2.4),(9.78,-3.52)]
                sections.append([(x+.9*u, y+.09*v*(1 if k < 7 else 0), z)
                                 for k,(y,z) in enumerate(side)])
            self.rings("Scalloped awning", sections, color, smooth=True)

    def prize(self, i):
        x, y, s = i*4.08, (5.88 if not i else 5.39), (.76 if i else 1)
        base = (x,y,-.7)
        for title, color, profile in (
            ("Medal bezel", INK, [(-.34,2.13),(-.24,2.35),(.14,2.35),(.25,2.26)]),
            ("Coin rim", GOLD if not i else SKY, [(.22,2.2),(.31,2.19),(.39,2.08)]),
            ("Enamel", LILAC if not i else BLUE, [(.38,1.93),(.44,1.86)])):
            self.lathe(title, base, [(h*s,r*s) for h,r in profile], color, 24, forward=True)
        bolt = [(-.07,1.54),(1.04,1.54),(.28,.32),(1.16,.32),(-.8,-1.68),
                (-.31,-.32),(-1.09,-.32)]
        self.extrusion("Lightning", [(x+a*s,y+b*s) for a,b in bolt], -.7+.65*s, .24*s,
                       LEMON, .04*s)
        self.spark(x-1.15*s, y+.72*s, -.7+.5*s, .3*s)
        self.spark(x+1.12*s, y-.68*s, -.7+.5*s, .21*s)

    def balloon(self, center, r, color, tilt, tie):
        profile = [(-1.17,.09),(-1.08,.22),(-.89,.46),(-.62,.72),(-.31,.91),
                   (.06,1),(.42,.96),(.73,.81),(.98,.58),(1.12,.31),(1.16,.11)]
        self.lathe("Pear balloon", center, [(h*r,w*r) for h,w in profile], color, 16, tilt)
        rot = Matrix.Rotation(tilt,3,'Z')
        def pt(x,y,z):
            return tuple(rot @ (Vector((x,y,z))*r) + Vector(center))
        self.lathe("Folded knot", pt(0,-1.17,0),
                   [(-.23,.16),(-.19,.17),(-.08,.08),(-.04,.125),(.04,.12)], color, 9, tilt)
        for h, w, z, length in ((.61,-.42,.754,.236),(.29,-.62,.76,.08)):
            self.lathe("Gloss", pt(w,h,z), [(a*length*r, b*min(length,.126)*r)
                        for a,b in ((-1,.2),(-.64,.78),(0,1),(.64,.78),(1,.2))], WHITE, 9, tilt-.52)
        start = Vector(pt(0,-1.24,0))
        rows = []
        for i in range(7):
            t = i/6
            p = start.lerp(Vector(tie), t)
            p.x += .12*sin(t*pi*2)
            rows.append([tuple(p + Vector((.037*cos(j*pi/3),0,.037*sin(j*pi/3)))) for j in range(6)])
        self.rings("Silk ribbon", rows, INK, smooth=True)

    def construct(self, vendor):
        stripe, trim, header = (RED, CORAL, GOLD) if vendor else (BLUE, INK, LILAC)
        self.box("Cabinet back", 0,4.6,-2.7,14,9.2,.55,trim,.22)
        self.box("Velvet recess", 0,5.8,-2.34,12.65,6.3,.23,stripe,.1)
        self.box("Candy counter", 0,1.38,-.55,14,2.76,4.4,stripe,.31)
        self.box("Skirting", 0,.41,-.48,14.2,.38,4.55,trim,.135)
        self.box("Gold piping", 0,2.64,-.55,14.24,.23,4.57,GOLD,.09)
        self.box("Porcelain top", 0,2.94,-.55,14.46,.48,4.8,WHITE,.2)
        for i in range(-3,4):
            self.spark(1.9*i,1.56,1.73,.52 if i%2 == 0 else .29, LEMON if i%2 == 0 else WHITE)
        for side in (-1,1):
            center = (6.53*side,3.1,1.14)
            self.lathe("Column",center,[(0,.34),(5.56,.34)],WHITE,12)
            for h in (.06,4.74):
                self.lathe("Column collar",center,[(h,.43),(h+.09,.51),(h+.4,.51),(h+.52,.37)],GOLD,12)
                self.lathe("Enamel pinstripe",center,[(h+.16,.518),(h+.31,.518)],trim,12)
        self.awning(stripe)
        self.pill("Marquee case",10.96,15.9,4.36,1.99,.7,INK)
        self.pill("Blank label",11.16,15.4,3.94,2.125,.65,header)
        for sign in (-1,1):
            self.spark(sign*6.91,11.16,2.16,.38)
        if vendor:
            for side in (-1,1):
                self.balloon((side*4.75,5.85,-.5),1.39,GOLD if side<0 else SKY,-.16*side,(side*4.1,3.16,-.5))
                self.balloon((side*2.48,6.58,-.8),1.22,LILAC if side<0 else MINT,.11*side,(side*3,3.16,-.5))
        else:
            for i in (-1,0,1):
                self.prize(i)
        return self.objects


def build():
    """Add both kiosks, already positioned in world space. Return the new objects."""
    return Booth(False).construct(False) + Booth(True).construct(True)
