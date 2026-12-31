"""Modern bloxy building blocks for Blender. 1 unit = 1 stud, Z up, the front of a model is -Y.

The look comes from three things: squircle shapes (boxy, never sharp), details that lie on the
surface instead of floating next to it, and glowing parts only as a thin accent.

There is no theme in here: no colours and no ready-made objects. Every colour comes from the theme.json of the game.
"""
import math

import bpy
from mathutils import Matrix, Vector

MATS = {}


def srgb(hex_color):
    h = hex_color.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


def mat(name, color, rough=0.45, metal=0.0, emit=0.0, coat=0.0):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = srgb(color)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Coat Weight"].default_value = coat
    if emit:
        b.inputs["Emission Color"].default_value = srgb(color)
        b.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = srgb(color)
    MATS[name] = m
    return m


def _object(name, verts, faces, material, parent=None, smooth=40):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.validate()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(material)
    if smooth:
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(smooth))
    if parent:
        ob.parent = parent
    return ob


def empty(name, loc=(0, 0, 0), rot_z=0, scale=1, parent=None):
    e = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(e)
    e.location = loc
    e.rotation_euler = (0, 0, math.radians(rot_z))
    e.scale = (scale,) * 3
    e.parent = parent
    return e


def _bevel(ob, width, seg):
    if width <= 0:
        return
    b = ob.modifiers.new("Bevel", "BEVEL")
    b.width, b.segments, b.limit_method = width, seg, "ANGLE"
    b.angle_limit = math.radians(35)
    w = ob.modifiers.new("Normals", "WEIGHTED_NORMAL")
    w.keep_sharp = False
    ob.data.shade_smooth()


def box(name, size, at, material, bevel=0.12, seg=2, rot=(0, 0, 0), parent=None, taper=1.0):
    """A block with soft edges. taper narrows the top."""
    x, y, z = (s / 2 for s in size)
    v = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z)]
    v += [(a * taper, b * taper, z) for a, b, _ in v]
    f = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    ob = _object(name, v, f, material, parent, smooth=0)
    ob.location = at
    ob.rotation_euler = tuple(math.radians(r) for r in rot)
    _bevel(ob, min(bevel, min(size) * 0.49), seg)
    return ob


def tube(name, radius, length, at, material, axis="Y", bevel=0.08, sides=20, parent=None, end=None, rot=(0, 0, 0)):
    """A round block along an axis. end is the radius at the far side."""
    end = radius if end is None else end
    v, f = [], []
    for k, (r, d) in enumerate(((radius, -length / 2), (end, length / 2))):
        for i in range(sides):
            a = 2 * math.pi * i / sides
            v.append((r * math.cos(a), r * math.sin(a), d))
    for i in range(sides):
        j = (i + 1) % sides
        f.append((i, j, sides + j, sides + i))
    f += [tuple(reversed(range(sides))), tuple(range(sides, 2 * sides))]
    turn = {"Z": Matrix.Identity(3), "Y": Matrix.Rotation(math.radians(-90), 3, "X"), "X": Matrix.Rotation(math.radians(90), 3, "Y")}[axis]
    ob = _object(name, [turn @ Vector(p) for p in v], f, material, parent, smooth=0)
    ob.location = at
    ob.rotation_euler = tuple(math.radians(r) for r in rot)
    _bevel(ob, bevel, 2)
    return ob


def ring(name, radius, thick, at, material, axis="Y", parent=None, sides=20, rot=(0, 0, 0)):
    v, f, n = [], [], 6
    for i in range(sides):
        a = 2 * math.pi * i / sides
        for k in range(n):
            b = 2 * math.pi * k / n
            r = radius + thick * math.cos(b)
            p = (r * math.cos(a), r * math.sin(a), thick * math.sin(b))
            v.append({"Z": p, "Y": (p[0], p[2], p[1]), "X": (p[2], p[0], p[1])}[axis])
            f.append((i * n + k, ((i + 1) % sides) * n + k, ((i + 1) % sides) * n + (k + 1) % n, i * n + (k + 1) % n))
    ob = _object(name, v, f, material, parent, smooth=60)
    ob.location = at
    ob.rotation_euler = tuple(math.radians(r) for r in rot)
    return ob


def plate(name, outline, thick, at, material, bevel=0.06, rot=(0, 0, 0), parent=None, seg=2):
    """A flat shape drawn in X and Z, thick along Y. Give the outline counter-clockwise from the front."""
    n = len(outline)
    v = [(x, -thick / 2, z) for x, z in outline] + [(x, thick / 2, z) for x, z in outline]
    f = [tuple(range(n)), tuple(reversed(range(n, 2 * n)))]
    f += [((i + 1) % n, i, n + i, n + (i + 1) % n) for i in range(n)]
    ob = _object(name, v, f, material, parent, smooth=0)
    ob.location = at
    ob.rotation_euler = tuple(math.radians(r) for r in rot)
    _bevel(ob, bevel, seg)
    return ob


def rounded(w, h, r, n=5):
    """The outline of a rounded rectangle."""
    r = min(r, w / 2, h / 2)
    out = []
    for cx, cz, start in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1):
            a = math.radians(start + 90 * i / n)
            out.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    return out


def smooth_outline(points, steps=4):
    """Rounds a hand-drawn closed outline."""
    out, n = [], len(points)
    for i in range(n):
        p0, p1, p2, p3 = (Vector(points[(i + k) % n]) for k in (-1, 0, 1, 2))
        for s in range(steps):
            t = s / steps
            out.append(tuple(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)))
    return out


def pipe(name, points, radii, material, sides=12, parent=None):
    """A round tube through points, for rails, hoses and handles."""
    pts, rad = [], []
    n = len(points)
    for i in range(n - 1):
        p0, p1, p2, p3 = (Vector(points[min(max(i + k, 0), n - 1)]) for k in (-1, 0, 1, 2))
        for s in range(3):
            t = s / 3
            pts.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
            rad.append(radii[i] * (1 - t) + radii[i + 1] * t)
    pts.append(Vector(points[-1]))
    rad.append(radii[-1])
    v, f = [], []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = d.cross(Vector((1, 0, 0))).normalized()
        other = d.cross(side)
        for k in range(sides):
            a = 2 * math.pi * k / sides
            v.append(p + (side * math.cos(a) + other * math.sin(a)) * rad[i])
    for i in range(len(pts) - 1):
        for k in range(sides):
            j = (k + 1) % sides
            f.append((i * sides + k, i * sides + j, (i + 1) * sides + j, (i + 1) * sides + k))
    f += [tuple(reversed(range(sides))), tuple(range((len(pts) - 1) * sides, len(pts) * sides))]
    ob = _object(name, v, f, material, parent, smooth=60)
    ob.data.update()
    return ob


class Hull:
    """A body from cross-sections (y, half width, bottom, top), with round ends.

    boxy: 2 is an ellipse, 4 is a soft box, 8 is nearly a block.
    """

    def __init__(self, sections, boxy=4.5, front=0.8, back=0.8):
        self.s, self.boxy, self.front, self.back = sections, boxy, front, back
        self.y0, self.y1 = sections[0][0], sections[-1][0]

    def _at(self, y):
        s = self.s
        i = max(0, min(len(s) - 2, next((k for k in range(len(s) - 1) if y <= s[k + 1][0]), len(s) - 2)))
        t = (y - s[i][0]) / (s[i + 1][0] - s[i][0])
        out = []
        for c in (1, 2, 3):
            a, b = s[i][c], s[i + 1][c]
            ma = (s[i + 1][c] - s[i - 1][c]) / (s[i + 1][0] - s[i - 1][0]) if i > 0 else 0
            mb = (s[i + 2][c] - s[i][c]) / (s[i + 2][0] - s[i][0]) if i + 2 < len(s) else 0
            h = s[i + 1][0] - s[i][0]
            out.append((2 * t ** 3 - 3 * t * t + 1) * a + (t ** 3 - 2 * t * t + t) * h * ma + (3 * t * t - 2 * t ** 3) * b + (t ** 3 - t * t) * h * mb)
        return out

    def point(self, y, deg, lift=0.0):
        """A point on the skin. deg 0 is the right side, 90 is the top."""
        w, lo, hi = self._at(y)
        shrink = 0.0
        for dist, r in ((y - self.y0, self.front), (self.y1 - y, self.back)):
            if r > 0 and dist < r:
                t = max(0.0, dist / r)
                shrink = max(shrink, r * (1 - (1 - (1 - t) ** 2.6) ** (1 / 2.6)))
        c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
        e = 2 / self.boxy
        half = (hi - lo) / 2
        return Vector((math.copysign(abs(c) ** e, c) * (max(0.02, w - shrink) + lift), y,
                       (lo + hi) / 2 + math.copysign(abs(s) ** e, s) * (max(0.02, half - shrink) + lift)))

    def build(self, name, material, rows=9, sides=24, parent=None):
        ys = []
        for i in range(5):
            ys.append(self.y0 + self.front * (1 - math.cos(math.pi / 2 * i / 5)))
        for i in range(rows):
            ys.append(self.y0 + self.front + (self.y1 - self.back - self.y0 - self.front) * i / rows)
        for i in range(6):
            ys.append(self.y1 - self.back + self.back * math.sin(math.pi / 2 * i / 5))
        v, f = [], []
        # More points where the corners are.
        angles = []
        for q in range(4):
            for i in range(sides // 4):
                t = i / (sides // 4)
                angles.append(90 * (q + 0.5 + 0.5 * math.copysign(abs(2 * t - 1) ** 1.6, 2 * t - 1)))
        n = len(angles)
        for y in ys:
            v += [self.point(y, a) for a in angles]
        for i in range(len(ys) - 1):
            for k in range(n):
                j = (k + 1) % n
                f.append((i * n + k, i * n + j, (i + 1) * n + j, (i + 1) * n + k))
        f += [tuple(reversed(range(n))), tuple(range((len(ys) - 1) * n, len(ys) * n))]
        return _object(name, v, f, material, parent, smooth=50)

    def patch(self, name, material, line, width, lift=0.035, steps=10, parent=None):
        """A painted shape that hugs the skin: line gives (y, deg), width gives half the width at t = 0..1."""
        v, f = [], []
        for i in range(steps + 1):
            t = i / steps
            y, deg = line(t)
            w = width(t)
            for k in range(5):
                v.append(self.point(min(max(y + w * (k / 2 - 1), self.y0), self.y1), deg, lift if 0 < k < 4 and 0 < i < steps else -0.02))
        for i in range(steps):
            for k in range(4):
                f.append((i * 5 + k, i * 5 + k + 1, (i + 1) * 5 + k + 1, (i + 1) * 5 + k))
        ob = _object(name, v, f, material, parent, smooth=80)
        # Both directions of travel are allowed, so make sure the outside shows.
        middle = Vector((0, ob.data.vertices[2].co.y, sum(self._at(ob.data.vertices[2].co.y)[1:]) / 2))
        p = ob.data.polygons[len(ob.data.polygons) // 2]
        if p.normal.dot(p.center - middle) < 0:
            ob.data.flip_normals()
        return ob


def cut(target, cutter):
    m = target.modifiers.new("Cut", "BOOLEAN")
    m.object, m.operation, m.solver = cutter, "DIFFERENCE", "EXACT"
    m.material_mode = "TRANSFER"
    cutter.hide_render = True
    cutter.hide_set(True)


def triangles(objects):
    graph = bpy.context.evaluated_depsgraph_get()
    total = 0
    for ob in objects:
        if ob.type != "MESH" or ob.hide_render:
            continue
        e = ob.evaluated_get(graph)
        me = e.to_mesh()
        me.calc_loop_triangles()
        total += len(me.loop_triangles)
        e.to_mesh_clear()
    return total
