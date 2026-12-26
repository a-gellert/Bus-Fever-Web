"""Small mesh kit for the game models: solids with a colour and a surface code per face, baked ambient
occlusion, GLB export. Game space: X forward, Y up, Z to the right of the vehicle.

The vertex alpha carries the surface code (alpha * 7), see assets/materials/toy.fp:
0 glow, 1 paint (takes the tint), 2 light paint, 3 dark paint, 4 glass, 5 metal, 7 plain colour.
"""
import json
import math
import os
import struct

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GLOW, PAINT, LIGHT, DARK, GLASS, METAL, _, MATTE = range(8)
WHITE = (1.0, 1.0, 1.0)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def V(x, y, z):
    return Vector((x, y, z))


def g2b(p):
    return Vector((p[0], -p[2], p[1]))


def lerp(a, b, t):
    return a + (b - a) * t


def clamp(v, a=0.0, b=1.0):
    return a if v < a else b if v > b else v


class Geo:
    def __init__(self):
        self.v = []   # Vector
        self.f = []   # (vertex indices, (r, g, b), surface code)

    def add(self, other):
        base = len(self.v)
        self.v.extend(v.copy() for v in other.v)
        self.f.extend((tuple(i + base for i in idx), c, k) for idx, c, k in other.f)
        return self

    def __iadd__(self, other):
        return self.add(other)

    def __add__(self, other):
        return Geo().add(self).add(other)

    def copy(self):
        return Geo().add(self)

    def xform(self, m):
        self.v = [m @ v for v in self.v]
        if m.determinant() < 0:
            self.f = [(tuple(reversed(idx)), c, k) for idx, c, k in self.f]
        return self

    def move(self, x=0.0, y=0.0, z=0.0):
        return self.xform(Matrix.Translation((x, y, z)))

    def rot(self, rx=0.0, ry=0.0, rz=0.0, pivot=(0, 0, 0)):
        m = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ").to_matrix().to_4x4()
        p = Matrix.Translation(pivot)
        return self.xform(p @ m @ p.inverted())

    def scale(self, sx, sy=None, sz=None, pivot=(0, 0, 0)):
        sy = sx if sy is None else sy
        sz = sx if sz is None else sz
        p = Matrix.Translation(pivot)
        return self.xform(p @ Matrix.Diagonal((sx, sy, sz, 1.0)) @ p.inverted())

    def mirror_x(self):
        g = self.copy().xform(Matrix.Diagonal((-1.0, 1.0, 1.0, 1.0)))
        return g

    def deform(self, fn):
        self.v = [fn(v) for v in self.v]
        return self

    def fc(self, idx):
        c = Vector((0, 0, 0))
        for i in idx:
            c += self.v[i]
        return c / len(idx)

    def paint(self, color, code=MATTE, where=None):
        self.f = [(idx, color, code) if (where is None or where(self.fc(idx))) else (idx, c, k)
                  for idx, c, k in self.f]
        return self

    def tris(self):
        return sum(len(idx) - 2 for idx, _, _ in self.f)


def merge(*geos):
    g = Geo()
    for x in geos:
        g.add(x)
    return g


def _weld(g, eps=1e-5):
    """Merges equal points (poles, seams) and drops degenerate faces."""
    keys, remap, verts = {}, [], []
    for v in g.v:
        k = (round(v.x / eps), round(v.y / eps), round(v.z / eps))
        j = keys.get(k)
        if j is None:
            j = keys[k] = len(verts)
            verts.append(v)
        remap.append(j)
    faces = []
    for idx, c, k in g.f:
        out = []
        for i in idx:
            j = remap[i]
            if j not in out:
                out.append(j)
        if len(out) >= 3:
            faces.append((tuple(out), c, k))
    g.v, g.f = verts, faces
    return g


def loft(rings, color=WHITE, code=MATTE, closed=True, cap0=False, cap1=False, flip=False):
    """Skin over rings that go upwards; the points of a ring go counter-clockwise seen from above."""
    g = Geo()
    n = len(rings[0])
    for r in rings:
        g.v.extend(Vector(p) for p in r)
    for i in range(len(rings) - 1):
        for j in range(n if closed else n - 1):
            a = i * n + j
            b = i * n + (j + 1) % n
            g.f.append(((a, b, b + n, a + n), color, code))
    if cap0:
        g.f.append((tuple(range(n - 1, -1, -1)), color, code))
    if cap1:
        base = (len(rings) - 1) * n
        g.f.append((tuple(range(base, base + n)), color, code))
    if flip:
        g.f = [(tuple(reversed(idx)), c, k) for idx, c, k in g.f]
    return _weld(g)


def ring(cx, cy, cz, rx, rz, n, phase=0.0, power=2.0):
    """Horizontal super-ellipse; angle 0 looks along +Z and grows towards +X."""
    out = []
    e = 2.0 / power
    for i in range(n):
        a = phase + 2 * math.pi * i / n
        s, c = math.sin(a), math.cos(a)
        out.append(V(cx + rx * math.copysign(abs(s) ** e, s), cy, cz + rz * math.copysign(abs(c) ** e, c)))
    return out


def lathe(profile, n=12, color=WHITE, code=MATTE, sx=1.0, sz=1.0, phase=0.0, cap0=False, cap1=False,
          power=2.0):
    """profile = [(radius, y), ...] from bottom to top."""
    rings = [ring(0, y, 0, max(r, 0.0) * sx, max(r, 0.0) * sz, n, phase, power) for r, y in profile]
    return loft(rings, color, code, cap0=cap0, cap1=cap1)


def ellipsoid(c, r, n=14, m=9, color=WHITE, code=MATTE, lat0=-90.0, lat1=90.0, power=2.0, vpower=2.0,
              phase=0.0):
    size = max(r)
    if size < 0.05:
        n, m = min(n, 6), min(m, 3)
    elif size < 0.1:
        n, m = min(n, 8), min(m, 5)
    elif size < 0.14:
        n, m = min(n, 10), min(m, 5)
    rings = []
    for i in range(m + 1):
        lat = math.radians(lerp(lat0, lat1, i / m))
        cl, sl = math.cos(lat), math.sin(lat)
        cl = math.copysign(abs(cl) ** (2.0 / vpower), cl) if abs(cl) > 1e-6 else 0.0
        sl = math.copysign(abs(sl) ** (2.0 / vpower), sl)
        rings.append(ring(c[0], c[1] + r[1] * sl, c[2], r[0] * cl, r[2] * cl, n, phase, power))
    return loft(rings, color, code)


def tube(pts, radii, n=8, color=WHITE, code=MATTE, caps=True, flat=1.0, up=None, phase=0.0):
    """Tube along a polyline, radii: a number or a list."""
    pts = [Vector(p) for p in pts]
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * len(pts)
    rm = max(radii)
    n = min(n, 3 if rm < 0.0125 else 4 if rm < 0.02 else 5 if rm < 0.035 else 6 if rm < 0.055 else 10)
    dirs = []
    for i in range(len(pts)):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        dirs.append(d.normalized() if d.length > 1e-6 else V(0, 1, 0))
    ref = Vector(up) if up else (V(0, 0, 1) if abs(dirs[0].y) > 0.9 else V(0, 1, 0))
    nx = (ref - dirs[0] * ref.dot(dirs[0])).normalized()
    frames = []
    prev = dirs[0]
    for d in dirs:
        nx = prev.rotation_difference(d) @ nx
        nx = (nx - d * nx.dot(d)).normalized()
        frames.append((nx, d.cross(nx), d))
        prev = d

    def circle(p, fr, r):
        x, y, _ = fr
        return [p + x * (math.cos(phase + 2 * math.pi * j / n) * r) + y * (math.sin(phase + 2 * math.pi * j / n) * r * flat)
                for j in range(n)]

    rings = []
    if caps:
        d = frames[0][2]
        rings.append(circle(pts[0] - d * radii[0] * 0.45, frames[0], 0.0))
    for p, fr, r in zip(pts, frames, radii):
        rings.append(circle(p, fr, r))
    if caps:
        d = frames[-1][2]
        rings.append(circle(pts[-1] + d * radii[-1] * 0.45, frames[-1], 0.0))
    return loft(rings, color, code)


def torus(c, R, r, n=16, m=6, color=WHITE, code=MATTE, sx=1.0, sz=1.0, arc=(0, 360), flat=1.0):
    """Ring around the Y axis; arc: a part of the circle in degrees."""
    full = arc[1] - arc[0] >= 359.9
    n = min(n, 5 if R < 0.04 else 7 if R < 0.085 else 9 if R < 0.13 else 12 if R < 0.2 else 16)
    m = min(m, 3 if r < 0.0185 else 4 if r < 0.035 else 6)
    rings = []
    for i in range(n + 1):
        a = math.radians(arc[0] + (arc[1] - arc[0]) * i / n)
        base = Vector(c) + V(math.sin(a) * sx * R, 0, math.cos(a) * sz * R)
        dn = V(math.sin(a) / sx, 0, math.cos(a) / sz).normalized()
        rings.append([base + dn * (math.cos(2 * math.pi * j / m) * r)
                      + V(0, math.sin(2 * math.pi * j / m) * r * flat, 0) for j in range(m)])
    return loft(rings, color, code, cap0=not full, cap1=not full, flip=True)


def rbox(c, size, bevel=0.02, color=WHITE, code=MATTE, taper=1.0):
    """Box with bevelled edges."""
    hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
    b = min(bevel, hx * 0.9, hy * 0.9, hz * 0.9)
    bm = bmesh.new()
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                t = taper if sy > 0 else 1.0
                for p in ((sx * (hx - b) * t, sy * hy, sz * (hz - b) * t),
                          (sx * hx * t, sy * (hy - b), sz * (hz - b) * t),
                          (sx * (hx - b) * t, sy * (hy - b), sz * hz * t)):
                    bm.verts.new(Vector(c) + Vector(p))
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.02, verts=bm.verts, edges=bm.edges)
    bm.verts.index_update()
    g = Geo()
    bm.verts.ensure_lookup_table()
    g.v = [v.co.copy() for v in bm.verts]
    g.f = [(tuple(v.index for v in f.verts), color, code) for f in bm.faces]
    bm.free()
    return g


def cone(base, tip, r, n=6, color=WHITE, code=METAL):
    base, tip = Vector(base), Vector(tip)
    d = (tip - base).normalized()
    ref = V(0, 0, 1) if abs(d.y) > 0.9 else V(0, 1, 0)
    x = (ref - d * ref.dot(d)).normalized()
    y = d.cross(x)
    ring0 = [base + (x * math.cos(2 * math.pi * j / n) + y * math.sin(2 * math.pi * j / n)) * r for j in range(n)]
    return loft([ring0, [tip] * n], color, code, cap0=True)


def bvh_of(geos):
    verts, polys = [], []
    for g in geos:
        base = len(verts)
        verts.extend(g.v)
        polys.extend([tuple(i + base for i in idx) for idx, _, _ in g.f])
    return BVHTree.FromPolygons(verts, polys) if polys else None


def vertex_normals(g):
    nrm = [Vector((0, 0, 0)) for _ in g.v]
    for idx, _, _ in g.f:
        n = Vector((0, 0, 0))
        for k in range(len(idx)):
            a, b = g.v[idx[k]], g.v[idx[(k + 1) % len(idx)]]
            n.x += (a.y - b.y) * (a.z + b.z)
            n.y += (a.z - b.z) * (a.x + b.x)
            n.z += (a.x - b.x) * (a.y + b.y)
        for i in idx:
            nrm[i] += n
    return [n.normalized() if n.length > 1e-12 else V(0, 1, 0) for n in nrm]


_DIRS = []
for _i in range(40):
    _u = (_i + 0.5) / 40
    _r = math.sqrt(_u)
    _a = _i * 2.399963
    _DIRS.append(Vector((_r * math.cos(_a), _r * math.sin(_a), math.sqrt(1 - _u))))


def bake_ao(g, dist=0.3, strength=0.6, ground=0.0):
    """Ambient occlusion per vertex, a list of multipliers."""
    bvh = bvh_of([g])
    out = []
    for p, n in zip(g.v, vertex_normals(g)):
        q = V(0, 0, 1).rotation_difference(n)
        o = p + n * 0.006
        hit = 0.0
        for d in _DIRS:
            w = q @ d
            loc, _, _, dd = bvh.ray_cast(o, w, dist)
            if loc is not None:
                hit += 1.0 - (dd / dist) ** 2 * 0.6
            elif ground is not None and w.y < -0.05:
                t = (o.y - ground) / -w.y
                if 0 <= t < dist:
                    hit += 1.0 - (t / dist) ** 2 * 0.6
        out.append(1.0 - strength * hit / len(_DIRS))
    return out


def quantize(g, ao, pos=1.0 / 128, col=1.0 / 48):
    """Rounds positions and colours: the archive compresses much better."""
    def q(x, s):
        return round(x / s) * s

    g.v = [V(q(v.x, pos), q(v.y, pos), q(v.z, pos)) for v in g.v]
    g.f = [(idx, [tuple(q(x, col) for x in cc) for cc in c] if isinstance(c, list) else tuple(q(x, col) for x in c), k)
           for idx, c, k in g.f]
    return g, None if ao is None else [q(a, 1.0 / 24) for a in ao]


def make_object(name, g, ao=None, mat=None, sharp=48.0):
    me = bpy.data.meshes.new(name)
    me.from_pydata([g2b(v) for v in g.v], [], [idx for idx, _, _ in g.f])
    me.update()
    if len(me.polygons) != len(g.f):
        raise RuntimeError("%s: faces lost %d/%d" % (name, len(me.polygons), len(g.f)))
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    data = [0.0] * (len(me.loops) * 4)
    for poly, (idx, c, code) in zip(me.polygons, g.f):
        for n, li in enumerate(poly.loop_indices):
            vi = me.loops[li].vertex_index
            cc = c[n] if isinstance(c, list) else c
            k = 1.0 if (ao is None or code == GLOW) else ao[vi]
            data[li * 4 + 0] = clamp(cc[0] * (k ** 1.08))
            data[li * 4 + 1] = clamp(cc[1] * (k ** 1.02))
            data[li * 4 + 2] = clamp(cc[2] * (k ** 0.92))
            data[li * 4 + 3] = code / 7.0
    col.data.foreach_set("color", data)
    me.color_attributes.active_color = col
    for p in me.polygons:
        p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(sharp))
    if mat:
        me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def vc_material(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    nt.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.8
    return m


def export_glb(filepath, objects):
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    kw = dict(
        filepath=filepath, export_format="GLB", use_selection=True, export_yup=True,
        export_apply=False, export_texcoords=False, export_normals=True, export_tangents=False,
        export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        export_active_vertex_color_when_no_material=True,
        export_skins=False, export_morph=False, export_cameras=False, export_lights=False,
        export_extras=False, export_animations=False,
    )
    props = bpy.ops.export_scene.gltf.get_rna_type().properties.keys()
    bpy.ops.export_scene.gltf(**{k: v for k, v in kw.items() if k in props})


def glb_json(filepath):
    with open(filepath, "rb") as f:
        data = f.read()
    n = struct.unpack("<I", data[12:16])[0]
    return json.loads(data[20:20 + n])

