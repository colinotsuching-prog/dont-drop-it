"""Mesh kit for the `props` agent. Everything is built as plain arrays with explicit normals and UVs, so a one
segment bevel shades like a rounded edge and wood grain follows each board. Not a build script by itself."""
import math, random, sys, pathlib
import bpy
from mathutils import Matrix, Vector
from mathutils.geometry import tessellate_polygon
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "lib"))
import dd

V = Vector
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def T(x=0, y=0, z=0):
    return Matrix.Translation((x, y, z))


def R(axis, deg):
    return Matrix.Rotation(math.radians(deg), 4, axis)


def S(x, y=None, z=None):
    return Matrix.Diagonal((x, x if y is None else y, x if z is None else z, 1))


def align(p0, direction, up=None):
    """Matrix whose local +Z runs along `direction` from p0."""
    z = V(direction).normalized()
    u = V(up) if up else (Z if abs(z.z) < .95 else Y)
    x = u.cross(z)
    if x.length < 1e-6:
        x = X.copy()
    x.normalize()
    y = z.cross(x)
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = V(p0)
    return m


def smoothpath(pts, n):
    """Catmull-Rom resample to n points."""
    p = [V(a) for a in pts]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    segs = len(p) - 3
    out = []
    for i in range(n):
        u = i / (n - 1) * segs
        k = min(int(u), segs - 1)
        t = u - k
        a, b, c, d = p[k:k + 4]
        out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


PLANKS = {"wood_crate": 5}      # printed planks per texture tile (others: 4)


def balloon_profile(R=1.5, top=1.56, p=1.18, neck=.085, n_top=13, n_bot=26):
    """Bottom to top. Upper half is an ellipse, lower half cos^p: same curvature at the equator, then a drawn-out neck."""
    b = top * math.sqrt(p)
    pr = []
    for i in range(n_bot):
        u = math.pi / 2 * (1 - (i / n_bot) ** 1.45) * .994
        r = R * math.cos(u) ** p
        pr.append((math.hypot(r, neck), -b * math.sin(u) - .19 * R / 1.5 * math.exp(-(r / (.13 * R)) ** 1.2)))
    for i in range(n_top + 1):
        a = math.pi / 2 * i / n_top
        pr.append((R * math.cos(a) if i < n_top else 0, top * math.sin(a)))
    return pr


class Kit:
    def __init__(self, seed=7):
        self.v, self.n, self.f, self.uv, self.m = [], [], [], [], []
        self.mats = []
        self.rng = random.Random(seed)
        self.M = Matrix.Identity(4)
        self.stack = []
        self.log = {}

    def push(self, m):
        self.stack.append(self.M.copy())
        self.M = self.M @ m
        return self

    def pop(self):
        self.M = self.stack.pop()

    def at(self, p):
        return self.M @ V(p)

    def add(self, verts, faces, mat, M=None, uvs=None, smooth=40, normals=None, grain=None, dens=1.0, uvo=None, tag=None):
        """uvs: per-face list of per-corner (u,v). normals: per-vertex local normals (else smooth-by-angle)."""
        M = self.M @ (M or Matrix.Identity(4))
        if mat not in self.mats:
            self.mats.append(mat)
        mi = self.mats.index(mat)
        L = [V(a) for a in verts]
        if uvs is None:
            uvs = self._triplanar(L, faces, mat, grain, dens, uvo)
        W = [M @ a for a in L]
        flip = M.determinant() < 0
        N3 = M.to_3x3().inverted_safe().transposed()
        fn, ar = [], []
        for f in faces:
            nn = V((0, 0, 0))
            a = W[f[0]]
            for i in range(1, len(f) - 1):
                nn += (W[f[i]] - a).cross(W[f[i + 1]] - a)
            if flip:
                nn = -nn
            ar.append(nn.length)
            fn.append(nn.normalized() if nn.length > 1e-12 else Z.copy())
        at = {}
        for fi, f in enumerate(faces):
            for vi in f:
                at.setdefault(vi, []).append(fi)
        cosT = math.cos(math.radians(smooth))
        cache = {}
        for fi, f in enumerate(faces):
            if ar[fi] < 1e-9:
                continue
            idx = []
            for vi in f:
                if normals is not None:
                    nn = (N3 @ V(normals[vi])).normalized()
                else:
                    nn = V((0, 0, 0))
                    for g in at[vi]:
                        if fn[g].dot(fn[fi]) >= cosT:
                            nn += fn[g] * ar[g]
                    nn = nn.normalized() if nn.length > 1e-12 else fn[fi]
                key = (vi, round(nn.x, 3), round(nn.y, 3), round(nn.z, 3))
                if key not in cache:
                    cache[key] = len(self.v)
                    self.v.append(W[vi])
                    self.n.append(nn)
                idx.append(cache[key])
            uu = list(uvs[fi])
            if flip:
                idx.reverse()
                uu.reverse()
            self.f.append(idx)
            self.uv.append(uu)
            self.m.append(mi)
            if tag:
                self.log[tag] = self.log.get(tag, 0) + len(f) - 2

    def _triplanar(self, L, faces, mat, grain, dens, uvo=None):
        t = (dd.MATERIALS[mat].get("tile") or 1) / dens
        ext = [max(a[i] for a in L) - min(a[i] for a in L) for i in range(3)]
        g = grain if grain is not None else max(range(3), key=lambda i: ext[i])
        ou, ov = self.rng.random(), self.rng.random()
        if mat.startswith('wood') and g in (0, 1, 2):      # keep each board inside one printed plank (4 per tile)
            np_ = PLANKS.get(mat, 4)
            ou = (self.rng.randrange(np_) + .5) / np_
        if uvo:
            ou, ov = uvo
        out = []
        for f in faces:
            nn = V((0, 0, 0))
            a = L[f[0]]
            for i in range(1, len(f) - 1):
                nn += (L[f[i]] - a).cross(L[f[i + 1]] - a)
            ax = max(range(3), key=lambda i: abs(nn[i]))
            o = [i for i in range(3) if i != ax]
            vax = g if g != ax else (2 if ax != 2 else 1)
            uax = [i for i in o if i != vax][0]
            sg = 1 if nn[ax] >= 0 else -1
            out.append([(sg * L[i][uax] / t + ou, L[i][vax] / t + ov) for i in f])
        return out

    # ---- solids
    def box(self, size, loc=(0, 0, 0), mat="wood_warm", bevel=.05, rot=None, grain=None, dens=1.0, jitter=0, taper=None, uvo=None, tag=None):
        """44-triangle rounded box. loc = centre. taper=(tx,ty) scales the top."""
        h = [s / 2 for s in size]
        b = min(bevel, min(h) * .9)
        vs, ns = [], []
        ids = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    sg = (sx, sy, sz)
                    jit = [self.rng.uniform(-jitter, jitter) for _ in range(3)] if jitter else (0, 0, 0)
                    for ax in range(3):
                        p = [sg[i] * (h[i] - (0 if i == ax else b)) + jit[i] for i in range(3)]
                        if taper and sz > 0:
                            p[0] *= taper[0]
                            p[1] *= taper[1]
                        ids[(sg, ax)] = len(vs)
                        vs.append(p)
                        nn = [0, 0, 0]
                        nn[ax] = sg[ax]
                        ns.append(nn)
        fs = []

        def face(l):
            c = sum((V(vs[i]) for i in l), V((0, 0, 0))) / len(l)
            nn = (V(vs[l[1]]) - V(vs[l[0]])).cross(V(vs[l[2]]) - V(vs[l[0]]))
            fs.append(l if nn.dot(c) > 0 else l[::-1])
        for ax in range(3):
            o = [i for i in range(3) if i != ax]
            for s in (-1, 1):
                q = []
                for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    sg = [0, 0, 0]
                    sg[ax], sg[o[0]], sg[o[1]] = s, a, c
                    q.append(ids[(tuple(sg), ax)])
                face(q)
            for a in (-1, 1):
                for c in (-1, 1):
                    s0, s1 = [0, 0, 0], [0, 0, 0]
                    s0[ax], s1[ax] = -1, 1
                    s0[o[0]] = s1[o[0]] = a
                    s0[o[1]] = s1[o[1]] = c
                    face([ids[(tuple(s0), o[0])], ids[(tuple(s1), o[0])], ids[(tuple(s1), o[1])], ids[(tuple(s0), o[1])]])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    face([ids[((sx, sy, sz), k)] for k in range(3)])
        m = Matrix.Translation(loc)
        if rot is not None:
            m = m @ (rot if isinstance(rot, Matrix) else (R("Z", rot[2]) @ R("Y", rot[1]) @ R("X", rot[0])))
        self.add(vs, fs, mat, m, normals=ns, grain=grain, dens=dens, uvo=uvo, tag=tag)

    def lathe(self, prof, mat, seg=16, M=None, smooth=42, arc=360, dens=1.0, wob=None, ucount=None, uvat=None, tag=None):
        """prof = [(r, z)...] bottom to top for outward faces. wob(angle, i, r, z)->(r, z) deforms."""
        t = (dd.MATERIALS[mat].get("tile") or 1) / dens
        full = arc >= 360
        cols = seg if full else seg + 1
        vs, idx = [], []
        for i, (r, z) in enumerate(prof):
            if r <= 1e-6:
                idx.append([len(vs)] * cols)
                vs.append((0, 0, z))
                continue
            row = []
            for j in range(cols):
                a = math.radians(arc) * j / seg
                rr, zz = wob(a, i, r, z) if wob else (r, z)
                row.append(len(vs))
                vs.append((rr * math.cos(a), rr * math.sin(a), zz))
            idx.append(row)
        rmax = max(r for r, _ in prof)
        ln = [0]
        for a, b in zip(prof, prof[1:]):
            ln.append(ln[-1] + math.hypot(a[0] - b[0], a[1] - b[1]))
        ulen = ucount if ucount else max(1, round(math.radians(arc) * rmax / t * 2)) / 2 if rmax * 6.28 > t * .4 else math.radians(arc) * rmax / t
        ou, ov = self.rng.random(), self.rng.random()
        fs, us = [], []
        for i in range(len(prof) - 1):
            for j in range(seg):
                k = (j + 1) % cols if full else j + 1
                q = [idx[i][j], idx[i][k], idx[i + 1][k], idx[i + 1][j]]
                u = [(ou + ulen * jj / seg, ov + ln[ii] / t) for jj, ii in ((j, i), (j + 1, i), (j + 1, i + 1), (j, i + 1))]
                if q[0] == q[1]:
                    q, u = [q[0], q[2], q[3]], [u[0], u[2], u[3]]
                elif q[2] == q[3]:
                    q, u = q[:3], u[:3]
                if len(set(q)) < 3:
                    continue
                fs.append(q)
                us.append([uvat] * len(q) if uvat else u)
        self.add(vs, fs, mat, M, uvs=us, smooth=smooth, tag=tag)

    def cyl(self, p0, p1, r0, mat, r1=None, seg=12, bevel=.03, caps=(1, 1), dens=1.0, smooth=50, tag=None):
        r1 = r0 if r1 is None else r1
        d = V(p1) - V(p0)
        L = d.length
        b = min(bevel, r0 * .5, r1 * .5, L * .4)
        prof = []
        if caps[0]:
            prof += [(0, 0), (r0 - b, 0)] if b > 0 else [(0, 0)]
        prof += [(r0, b if caps[0] else 0), (r1, L - (b if caps[1] else 0))]
        if caps[1]:
            prof += [(r1 - b, L), (0, L)] if b > 0 else [(0, L)]
        self.lathe(prof, mat, seg, align(p0, d), smooth=smooth, dens=dens, tag=tag)

    def ball(self, c, r, mat, seg=12, rings=8, M=None, tag=None):
        prof = [(math.sin(math.pi * i / rings) * r if 0 < i < rings else 0, -math.cos(math.pi * i / rings) * r) for i in range(rings + 1)]
        self.lathe(prof, mat, seg, Matrix.Translation(c) @ (M or Matrix.Identity(4)), smooth=80, tag=tag)

    def torus(self, c, rad, r, mat, seg=20, sides=8, M=None, arc=360, tag=None):
        pts = [V((math.cos(a) * rad, math.sin(a) * rad, 0)) for a in (math.radians(arc) * i / seg for i in range(seg + (arc < 360)))]
        self.tube(pts, r, mat, sides, M=Matrix.Translation(c) @ (M or Matrix.Identity(4)), closed=arc >= 360, tag=tag)

    def tube(self, pts, r, mat, seg=8, M=None, closed=False, caps=True, dens=1.0, flat=1.0, uvat=None, tag=None):
        """r may be a number or a per-point list. flat squashes the second axis (ribbon)."""
        P = [V(p) for p in pts]
        n = len(P)
        rr = r if isinstance(r, (list, tuple)) else [r] * n
        tan = []
        for i in range(n):
            a = P[(i - 1) % n] if closed or i > 0 else P[0]
            b = P[(i + 1) % n] if closed or i < n - 1 else P[-1]
            tan.append((b - a).normalized())
        u = Z if abs(tan[0].z) < .9 else X
        N = (u - tan[0] * u.dot(tan[0])).normalized()
        vs, rows = [], []
        for i in range(n):
            N = (N - tan[i] * N.dot(tan[i])).normalized()
            B = tan[i].cross(N)
            row = []
            for j in range(seg):
                a = math.tau * j / seg
                row.append(len(vs))
                vs.append(P[i] + N * math.cos(a) * rr[i] + B * math.sin(a) * rr[i] * flat)
            rows.append(row)
        t = (dd.MATERIALS[mat].get("tile") or 1) / dens
        fs, us = [], []
        ln = 0
        cu = max(math.tau * max(rr) / t, .02)
        for i in range(n if closed else n - 1):
            k = (i + 1) % n
            d = (P[k] - P[i]).length
            for j in range(seg):
                jj = (j + 1) % seg
                fs.append([rows[i][j], rows[i][jj], rows[k][jj], rows[k][j]])
                us.append([(cu * j / seg, ln / t), (cu * (j + 1) / seg, ln / t), (cu * (j + 1) / seg, (ln + d) / t), (cu * j / seg, (ln + d) / t)])
            ln += d
        if caps and not closed:
            fs.append(rows[0][::-1])
            us.append([(.1, .1)] * seg)
            fs.append(rows[-1][:])
            us.append([(.1, .1)] * seg)
        if uvat:
            us = [[uvat] * len(f) for f in fs]
        self.add(vs, fs, mat, M, uvs=us, smooth=62, tag=tag)

    def plate(self, outline, th, mat, M=None, bevel=.03, grain=None, dens=1.0, smooth=35, back=True, tag=None):
        """Extruded 2D silhouette (XY outline, thickness along Z centred on 0) with a rounded edge."""
        o = [V((p[0], p[1], 0)) for p in outline]
        area = sum(o[i].x * o[(i + 1) % len(o)].y - o[(i + 1) % len(o)].x * o[i].y for i in range(len(o)))
        if area < 0:
            o.reverse()
        n = len(o)
        inner = []
        for i in range(n):
            e0, e1 = (o[i] - o[i - 1]).normalized(), (o[(i + 1) % n] - o[i]).normalized()
            n0, n1 = V((-e0.y, e0.x, 0)), V((-e1.y, e1.x, 0))
            m = n0 + n1
            m = m.normalized() if m.length > 1e-6 else n0
            k = min(1 / max(m.dot(n0), .45), 1.8)
            inner.append(o[i] + m * bevel * k)
        h = th / 2
        bz = min(bevel, h * .8)
        rings = [[p + Z * h for p in inner], [p + Z * (h - bz) for p in o], [p - Z * (h - bz) for p in o], [p - Z * h for p in inner]]
        vs = [p for r in rings for p in r]
        tri = tessellate_polygon([[V(p) for p in inner]])
        fs = []
        for a, b, c in tri:
            nn = (inner[b] - inner[a]).cross(inner[c] - inner[a])
            q = [a, b, c] if nn.z > 0 else [c, b, a]
            fs.append(q)
            if back:
                fs.append([i + 3 * n for i in q[::-1]])
        for r in range(3 if back else 2):
            for i in range(n):
                k = (i + 1) % n
                fs.append([r * n + i, (r + 1) * n + i, (r + 1) * n + k, r * n + k])
        self.add(vs, fs, mat, M, smooth=smooth + 5, grain=grain, dens=dens, tag=tag)

    # ---- foliage
    def blade(self, pts, widths, mat="leaf_broad", side=None, cup=.15, thick=.03, across=4, rim=False, twist=0, uvbox=(0, 0, 1, 1), under=True, wave=0, tag=None):
        """Curved leaf along pts. side = direction of its width at the base. cup>0 lifts the edges."""
        P = [V(p) for p in pts]
        n = len(P)
        tan = [(P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized() for i in range(n)]
        sd = V(side) if side is not None else tan[0].cross(Z)
        rows_t, rows_b, vs = [], [], []
        for i in range(n):
            sd = (sd - tan[i] * sd.dot(tan[i])).normalized()
            s2 = Matrix.Rotation(math.radians(twist) * i / (n - 1), 3, tan[i]) @ sd
            up = s2.cross(tan[i]).normalized()
            rt, rb = [], []
            tip = widths[i] < 1e-4
            for j in range(across + 1):
                s = -1 + 2 * j / across
                w = widths[i]
                p = P[i] + s2 * s * w + up * (cup * w * s * s + wave * math.sin(i * 1.9 + s * 2) * abs(s) * w)
                if tip and j:
                    rt.append(rt[0])
                    rb.append(rb[0])
                    continue
                rt.append(len(vs))
                vs.append(p)
                rb.append(len(vs))
                vs.append(p - up * thick * (1 if rim else (1 - s * s)))
            rows_t.append(rt)
            rows_b.append(rb)
        u0, v0, u1, v1 = uvbox
        fs, us = [], []

        def q(l, u):
            k = [i for i in range(len(l)) if l[i] not in l[:i]]
            if len(k) > 2:
                fs.append([l[i] for i in k])
                us.append([(u0 + (u1 - u0) * u[i][0], v0 + (v1 - v0) * u[i][1]) for i in k])
        for i in range(n - 1):
            for j in range(across):
                a, b, c, d = j / across, (j + 1) / across, i / (n - 1), (i + 1) / (n - 1)
                q([rows_t[i][j], rows_t[i][j + 1], rows_t[i + 1][j + 1], rows_t[i + 1][j]], [(a, c), (b, c), (b, d), (a, d)])
                if under:
                    q([rows_b[i][j + 1], rows_b[i][j], rows_b[i + 1][j], rows_b[i + 1][j + 1]], [(b, c), (a, c), (a, d), (b, d)])
            if rim:
                c, d = i / (n - 1), (i + 1) / (n - 1)
                q([rows_b[i][0], rows_t[i][0], rows_t[i + 1][0], rows_b[i + 1][0]], [(0, c), (.03, c), (.03, d), (0, d)])
                k = across
                q([rows_t[i][k], rows_b[i][k], rows_b[i + 1][k], rows_t[i + 1][k]], [(.97, c), (1, c), (1, d), (.97, d)])
        self.add(vs, fs, mat, uvs=us, smooth=75, tag=tag)

    # ---- output
    def tris(self):
        return sum(len(f) - 2 for f in self.f)

    def object(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in self.v], [], self.f)
        for m in self.mats:
            me.materials.append(dd.pbr(m))
        me.polygons.foreach_set("material_index", self.m)
        me.polygons.foreach_set("use_smooth", [True] * len(self.f))
        uv = me.uv_layers.new(name="UVMap")
        flat = [c for f in self.uv for p in f for c in p]
        uv.data.foreach_set("uv", flat)
        me.update()
        if len(me.polygons) != len(self.f):
            raise RuntimeError("polygons lost")
        me.normals_split_custom_set_from_vertices([tuple(n) for n in self.n])
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def export(kit, name, budget, colliders=None, extra=None, tags=None, collision="None"):
    n = kit.tris()
    print(f"[props] {name}: {n}/{budget} tris", dict(sorted(kit.log.items(), key=lambda a: -a[1])))
    if n > budget:
        raise RuntimeError(f"{name}: {n} > {budget}")
    ob = kit.object(name)
    dd.export_multi(ob, name, "building", "props", collision=collision, colliders=colliders, tags=tags, extra=extra,
                    preview=False, keep_uvs=tuple(dd.MATERIALS))
    return n


# ------------------------------------------------------------------ preview through the shared dd_look scene
def _tune(name, tint):
    """Preview-only overrides that mirror what the manifest tells the runtime to do (glass, recoloured balloon)."""
    import dd_look
    m = dd_look.material(name)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")

    def plain(sock):
        for l in list(b.inputs[sock].links):
            m.node_tree.links.remove(l)
    if name == "glass_window":
        for s in ("Base Color", "Roughness", "Metallic", "Normal"):
            plain(s)
        b.inputs["Base Color"].default_value = (.70, .92, 1, 1)
        b.inputs["Roughness"].default_value = .05
        b.inputs["Metallic"].default_value = 0
        b.inputs["Alpha"].default_value = .17
        m.surface_render_method = "BLENDED"
    if tint:
        for s in ("Base Color", "Roughness", "Metallic", "Normal"):
            plain(s)
        b.inputs["Base Color"].default_value = (*dd_look._lin(tint), 1)
        b.inputs["Roughness"].default_value = .16
        b.inputs["Metallic"].default_value = 0
        b.inputs["Coat Weight"].default_value = .5
        b.inputs["Coat Roughness"].default_value = .03


def look(name, views, tint=None, center=None, dist=None, res=(1200, 900), lens=45, lights=(), ground="concrete", fit=1.0, suffix="", mood="sun", **kw):
    """views = [(azimuth deg from +Y front towards +X, elevation deg)...] -> <name>_look.png, <name>_2_look.png ..."""
    import dd_look
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    pts = [o.matrix_world @ v.co for o in obs for v in o.data.vertices]
    lo, hi = V([min(p[i] for p in pts) for i in range(3)]), V([max(p[i] for p in pts) for i in range(3)])
    c = V(center) if center else (lo + hi) / 2
    rad = max((p - c).length for p in pts)
    half = math.atan(18 / lens) * min(1, res[1] / res[0])
    d0 = dist or rad / math.sin(half) * .97 / fit
    for m in {m.name.split(".")[0][4:] for o in obs for m in o.data.materials}:
        _tune(m, (tint or {}).get(m))
    for i, (az, el) in enumerate(views):
        a, b = math.radians(az), math.radians(el)
        cam = c + V((math.sin(a) * math.cos(b), math.cos(a) * math.cos(b), math.sin(b))) * d0
        cam.z = max(cam.z, lo.z + .3) if ground else cam.z
        dd_look.render(obs, name + suffix + ("" if i == 0 else f"_{i + 1}"), cam_from=tuple(cam), cam_to=tuple(c), lens=lens, res=res,
                       keep_uvs=tuple(dd.MATERIALS), ground=ground, lights=lights, mood=mood, **kw)
