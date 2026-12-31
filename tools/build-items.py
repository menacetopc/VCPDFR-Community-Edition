"""Render the objects a search can find, for scripts/vcpdfr/items/. Every object is modelled here, nothing is taken from elsewhere.

    pip install bpy                                  (Blender as a Python module, 5.x)
    python tools/build-items.py [--samples 96] [--out FOLDER] [--only pistol,keys]

One function per picture, named like the file. The names are the ones of scripts/lib/vcpdfr/controles/items.luau.
"""
import argparse
import math
import pathlib
import random
import sys

import bpy  # first: it makes bmesh and mathutils importable
import bmesh
from mathutils import Euler, Matrix, Vector

ROOT = pathlib.Path(__file__).resolve().parents[1]
PIXELS = 256
ITEMS = {}


def item(turn=(0, 0, 0), view=(28, 32)):
    """turn: the object, in degrees; view: how far the camera stands to the right and above."""
    def keep(fn):
        ITEMS[fn.__name__] = (fn, turn, view)
        return fn
    return keep


# ---------------------------------------------------------------- materials
def mat(color, rough=0.45, metal=0.0, coat=0.0, alpha=1.0, glow=0.0):
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    p.inputs["Coat Weight"].default_value = coat
    p.inputs["Alpha"].default_value = alpha
    if glow:
        p.inputs["Emission Color"].default_value = (*color, 1)
        p.inputs["Emission Strength"].default_value = glow
    return m


def steel(tone=0.55, rough=0.28):
    return mat((tone, tone, tone * 1.03), rough, 1.0)


def black(tone=0.03, rough=0.42):
    return mat((tone, tone, tone * 1.1), rough, 0.0, 0.25)


def foil(alpha=0.09):  # the clear plastic of a bag
    return mat((0.75, 0.85, 0.92), 0.08, 0.0, 0.25, alpha)


# ---------------------------------------------------------------- shapes
def place(ob, at=(0, 0, 0), turn=(0, 0, 0)):
    ob.location = at
    ob.rotation_euler = Euler([math.radians(a) for a in turn])
    return ob


def solid(bm, m, bevel=0.0, segments=3, smooth=True):
    mesh = bpy.data.meshes.new("o")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new("o", mesh)
    bpy.context.collection.objects.link(ob)
    mesh.materials.append(m)
    if smooth:
        for f in mesh.polygons:
            f.use_smooth = True
        mesh.set_sharp_from_angle(angle=math.radians(38))
    if bevel:
        b = ob.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = bevel, segments, "ANGLE", math.radians(35)
        b.harden_normals = True
    return ob


def box(size, m, at=(0, 0, 0), turn=(0, 0, 0), bevel=0.03):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    return place(solid(bm, m, bevel), at, turn)


def lathe(profile, m, at=(0, 0, 0), turn=(0, 0, 0), steps=64):
    """profile: (radius, height) from the bottom up."""
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        if r < 1e-4:
            rings.append([bm.verts.new((0, 0, z))])
        else:
            rings.append([bm.verts.new((r * math.cos(2 * math.pi * i / steps), r * math.sin(2 * math.pi * i / steps), z)) for i in range(steps)])
    for a, b in zip(rings, rings[1:]):
        for i in range(steps):
            k = (i + 1) % steps
            if len(a) == 1 and len(b) > 1:
                bm.faces.new((a[0], b[k], b[i]))
            elif len(b) == 1 and len(a) > 1:
                bm.faces.new((a[i], a[k], b[0]))
            elif len(a) > 1:
                bm.faces.new((a[i], a[k], b[k], b[i]))
    return place(solid(bm, m), at, turn)


def cyl(r, h, m, at=(0, 0, 0), turn=(0, 0, 0), edge=0.02):
    e = min(edge, r * 0.4, h * 0.4)
    return lathe([(0, -h / 2), (r - e, -h / 2), (r, -h / 2 + e), (r, h / 2 - e), (r - e, h / 2), (0, h / 2)], m, at, turn)


def ball(size, m, at=(0, 0, 0), turn=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=24, radius=0.5)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    return place(solid(bm, m), at, turn)


def plate(points, thick, m, at=(0, 0, 0), turn=(0, 0, 0), bevel=0.02, holes=()):
    """A flat outline (x, y), extruded along z."""
    curve = bpy.data.curves.new("c", "CURVE")
    curve.dimensions, curve.fill_mode = "2D", "BOTH"
    curve.extrude, curve.bevel_depth, curve.bevel_resolution = max(0.001, thick / 2 - bevel), bevel, 3
    for pts in (points, *holes):
        s = curve.splines.new("POLY")
        s.points.add(len(pts) - 1)
        for p, (x, y) in zip(s.points, pts):
            p.co = (x, y, 0, 1)
        s.use_cyclic_u = True
    ob = bpy.data.objects.new("c", curve)
    bpy.context.collection.objects.link(ob)
    curve.materials.append(m)
    return place(ob, at, turn)


def tube(points, r, m, at=(0, 0, 0), turn=(0, 0, 0), closed=False, radii=None):
    curve = bpy.data.curves.new("t", "CURVE")
    curve.dimensions, curve.bevel_depth, curve.bevel_resolution, curve.use_fill_caps = "3D", r, 8, True
    curve.resolution_u = 16
    s = curve.splines.new("NURBS")
    s.points.add(len(points) - 1)
    for i, p in enumerate(points):
        s.points[i].co = (*p, 1)
        s.points[i].radius = radii[i] if radii else 1
    s.use_cyclic_u, s.use_endpoint_u, s.order_u = closed, not closed, min(4, len(points))
    ob = bpy.data.objects.new("t", curve)
    bpy.context.collection.objects.link(ob)
    curve.materials.append(m)
    return place(ob, at, turn)


def words(text, size, m, at=(0, 0, 0), turn=(0, 0, 0), depth=0.004):
    curve = bpy.data.curves.new("w", "FONT")
    curve.body, curve.size, curve.extrude, curve.align_x, curve.align_y = text, size, depth, "CENTER", "CENTER"
    ob = bpy.data.objects.new("w", curve)
    bpy.context.collection.objects.link(ob)
    curve.materials.append(m)
    return place(ob, at, turn)


def rounded(w, h, r, n=8):
    pts = []
    for cx, cy, a in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        pts += [(cx + r * math.cos(math.radians(a + 90 * i / n)), cy + r * math.sin(math.radians(a + 90 * i / n))) for i in range(n + 1)]
    return pts


def ring(r, n=32, x=0.0, y=0.0):
    return [(x + r * math.cos(2 * math.pi * i / n), y + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def cushion(w, h, thick, m, at=(0, 0, 0), turn=(0, 0, 0), wild=0.0, seed=1):
    """A filled bag: flat at the edges, thick in the middle, with creases."""
    rnd = random.Random(seed)
    waves = [(rnd.uniform(2, 7), rnd.uniform(2, 7), rnd.uniform(0, 6), rnd.uniform(0.3, 1)) for _ in range(6)]
    bm = bmesh.new()
    n = 48
    for side in (1, -1):
        grid = []
        for j in range(n + 1):
            row = []
            for i in range(n + 1):
                u, v = i / n * 2 - 1, j / n * 2 - 1
                body = (max(0, 1 - abs(u) ** 3.2) * max(0, 1 - abs(v) ** 3.2)) ** 0.6
                crease = sum(k * math.sin(a * u + b * v + c) for a, b, c, k in waves) * wild * body
                row.append(bm.verts.new((u * w / 2, v * h / 2, side * (thick / 2 * body + 0.006) + crease)))
            grid.append(row)
        for j in range(n):
            for i in range(n):
                q = (grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i])
                bm.faces.new(q if side > 0 else q[::-1])
    return place(solid(bm, m), at, turn)


def zip_bag(fill):
    """A small clear bag with a zip; fill(rnd) puts in what it holds."""
    fill(random.Random(7))
    cushion(1.5, 1.7, 0.5, foil(), wild=0.012, seed=3)
    box((1.5, 0.16, 0.03), foil(0.35), (0, 0.9, 0), bevel=0.01)
    tube([(x, y, 0) for x, y in rounded(1.48, 1.68, 0.05, 3)], 0.012, foil(0.5), closed=True)
    box((1.5, 0.035, 0.05), mat((0.85, 0.08, 0.1), 0.3), (0, 0.86, 0), bevel=0.01)


# ---------------------------------------------------------------- weapons
@item((90, 0, 0), (18, 12))
def pistol():
    frame, slide, grip = black(0.05, 0.5), steel(0.16, 0.3), mat((0.035, 0.035, 0.04), 0.75)
    plate([(-1.02, 0.12), (1.0, 0.12), (1.0, 0.42), (0.96, 0.5), (-0.98, 0.5), (-1.05, 0.42)], 0.3, slide, bevel=0.03)
    plate([(-1.0, 0.12), (0.96, 0.12), (0.96, -0.04), (0.2, -0.06), (-0.34, -0.08), (-0.56, -1.0), (-1.12, -0.98), (-0.9, -0.1), (-1.12, 0.06)], 0.27, frame, bevel=0.04)
    plate([(-0.42, -0.16), (-0.62, -0.92), (-1.05, -0.9), (-0.86, -0.18)], 0.32, grip, bevel=0.04)
    tube([(-0.3, -0.08, 0), (-0.28, -0.34, 0), (-0.1, -0.42, 0), (0.16, -0.38, 0), (0.2, -0.06, 0)], 0.035, frame)
    tube([(-0.12, -0.05, 0), (-0.06, -0.18, 0), (-0.12, -0.3, 0)], 0.035, steel(0.3))
    for i in range(6):
        box((0.025, 0.3, 0.32), black(0.02), (-0.92 + i * 0.07, 0.31, 0), bevel=0.005)
    box((0.42, 0.14, 0.31), steel(0.42, 0.25), (0.02, 0.4, 0), bevel=0.01)
    cyl(0.075, 0.03, black(0.005), (1.0, 0.33, 0), (0, 90, 0))
    box((0.08, 0.07, 0.05), black(), (0.88, 0.53, 0), bevel=0.01)
    box((0.1, 0.08, 0.16), black(), (-0.92, 0.53, 0), bevel=0.01)


@item((90, 0, 0), (18, 14))
def shotgun():
    metal, wood = steel(0.2, 0.3), mat((0.2, 0.075, 0.025), 0.35, 0, 0.5)
    for z in (-0.1, 0.1):
        cyl(0.095, 1.5, metal, (0.62, 0.2, z), (0, 90, 0))
        cyl(0.065, 0.02, black(0.004), (1.375, 0.2, z), (0, 90, 0))
    box((1.2, 0.03, 0.06), metal, (0.7, 0.29, 0), bevel=0.01)
    plate([(-0.62, 0.3), (-0.1, 0.32), (-0.02, 0.08), (-0.1, -0.06), (-0.6, -0.04)], 0.34, steel(0.38, 0.28), bevel=0.04)
    plate([(-0.05, 0.12), (0.85, 0.12), (0.8, -0.06), (0.0, -0.08)], 0.32, wood, bevel=0.07)
    plate([(-0.6, 0.3), (-0.9, 0.22), (-1.3, -0.22), (-1.38, -0.5), (-1.12, -0.6), (-0.86, -0.26), (-0.58, -0.02)], 0.28, wood, bevel=0.09)
    tube([(-0.55, -0.04, 0), (-0.52, -0.28, 0), (-0.25, -0.3, 0), (-0.16, -0.05, 0)], 0.03, metal)
    tube([(-0.38, -0.04, 0), (-0.34, -0.14, 0), (-0.4, -0.22, 0)], 0.028, metal)


@item((70, 0, 14), (20, 22))
def knife():
    blade = [(0.0, -0.13), (1.0, -0.12), (1.28, -0.02), (1.42, 0.12), (0.7, 0.15), (0.0, 0.13)]
    plate(blade, 0.045, steel(0.75, 0.18), bevel=0.018)
    plate([(0.05, -0.17), (0.02, 0.16), (-0.5, 0.2), (-1.1, 0.14), (-1.2, -0.02), (-1.1, -0.2), (-0.7, -0.14), (-0.35, -0.2)], 0.2, mat((0.05, 0.055, 0.06), 0.6), bevel=0.06)
    for x in (-0.12, -0.55, -0.98):
        cyl(0.045, 0.22, steel(0.6), (x, 0.0, 0))
    box((0.3, 0.05, 0.05), steel(0.5), (-0.95, 0.17, 0.09), (0, 0, 5), 0.01)


# ---------------------------------------------------------------- drugs
@item((52, 0, 8), (10, 18))
def cocaine():
    def fill(rnd):
        powder = mat((0.95, 0.95, 0.93), 1.0)
        for i in range(260):  # a loose heap, higher in the middle
            x = rnd.uniform(-0.62, 0.62)
            s = rnd.uniform(0.1, 0.24)
            ball((s, s, s * 0.9), powder, (x, rnd.uniform(-0.72, 0.12 - 0.6 * x * x + 0.05 * math.sin(9 * x)), rnd.uniform(-0.1, 0.1)))
    zip_bag(fill)


@item((52, 0, 8), (10, 18))
def weed():
    def fill(rnd):
        greens = [mat((0.07, 0.17, 0.025), 0.9), mat((0.13, 0.25, 0.04), 0.9), mat((0.2, 0.15, 0.04), 0.9)]
        for _ in range(120):
            s = rnd.uniform(0.13, 0.26)
            ball((s, s * rnd.uniform(0.6, 1), s), rnd.choice(greens), (rnd.uniform(-0.5, 0.5), rnd.uniform(-0.65, 0.3), rnd.uniform(-0.1, 0.12)),
                 [rnd.uniform(0, 180) for _ in range(3)])
    zip_bag(fill)


@item((52, 0, 8), (10, 18))
def meth():
    def fill(rnd):
        ice = [mat((0.3, 0.68, 0.92), 0.1, 0, 0.8, 0.9), mat((0.55, 0.85, 1.0), 0.1, 0, 0.8, 0.9)]
        for _ in range(75):
            box((rnd.uniform(0.09, 0.2), rnd.uniform(0.12, 0.34), rnd.uniform(0.07, 0.14)), rnd.choice(ice),
                (rnd.uniform(-0.48, 0.48), rnd.uniform(-0.62, 0.2), rnd.uniform(-0.08, 0.1)), [rnd.uniform(0, 180) for _ in range(3)], 0.015)
    zip_bag(fill)


def pill(at, turn, a, b, r=0.07):
    lathe([(0, 0), (r, 0), (r, r * 1.5), (r * 0.75, r * 2.2), (0, r * 2.5)], a, at, turn)
    e = Euler([math.radians(x) for x in turn]).to_matrix() @ Matrix.Rotation(math.pi, 3, "X")
    ob = lathe([(0, 0), (r, 0), (r, r * 1.5), (r * 0.75, r * 2.2), (0, r * 2.5)], b, at)
    ob.rotation_euler = e.to_euler()


@item((52, 0, 8), (10, 18))
def pills():
    def fill(rnd):
        pairs = [(mat((0.85, 0.1, 0.1), 0.25, 0, 0.6), mat((0.95, 0.93, 0.85), 0.25, 0, 0.6)),
                 (mat((0.1, 0.35, 0.85), 0.25, 0, 0.6), mat((0.95, 0.8, 0.2), 0.25, 0, 0.6))]
        for _ in range(46):
            a, b = rnd.choice(pairs)
            pill((rnd.uniform(-0.48, 0.48), rnd.uniform(-0.64, 0.25), rnd.uniform(-0.06, 0.12)), [rnd.uniform(0, 180) for _ in range(3)], a, b)
    zip_bag(fill)


# ---------------------------------------------------------------- money and papers
def bill(at, turn, tone=1.0):
    paper, ink = mat((0.42 * tone, 0.55 * tone, 0.38 * tone), 0.8), mat((0.08, 0.2, 0.1), 0.8)
    o = Matrix.Translation(at) @ Euler([math.radians(a) for a in turn]).to_matrix().to_4x4()
    for ob in (box((1.5, 0.64, 0.02), paper, bevel=0.004), plate(rounded(1.38, 0.52, 0.03), 0.006, ink, (0, 0, 0.011), bevel=0.001,
               holes=[rounded(1.32, 0.46, 0.03)]), cyl(0.17, 0.006, ink, (0, 0, 0.012)), words("100", 0.16, ink, (-0.52, 0.13, 0.014)),
               words("100", 0.16, ink, (0.52, -0.13, 0.014)), words("$", 0.24, paper, (0, 0, 0.017))):
        ob.matrix_world = o @ ob.matrix_basis


@item((0, 0, 0), (24, 48))
def cash():
    for i in range(3):
        bill((i * 0.13 - 0.1, i * 0.1 - 0.1, i * 0.03), (0, 0, -16 + i * 15), 0.9 + i * 0.06)


@item((0, 0, 0), (26, 36))
def deal():  # a roll of money and a scale
    dark = black(0.05, 0.35)
    box((1.15, 1.35, 0.16), dark, (0.5, 0, 0.08), bevel=0.05)
    box((0.95, 0.85, 0.04), steel(0.7, 0.22), (0.5, 0.18, 0.19), bevel=0.015)
    box((0.62, 0.22, 0.02), mat((0.25, 0.75, 0.9), 0.4, glow=0.6), (0.4, -0.47, 0.165), bevel=0.005)
    words("28.0", 0.17, black(0.0), (0.4, -0.47, 0.18))
    green, edge = mat((0.33, 0.47, 0.3), 0.8), mat((0.5, 0.62, 0.45), 0.8)
    cyl(0.27, 0.72, green, (-0.55, 0.1, 0.27), (90, 0, 35))
    d = Vector((math.sin(math.radians(35)), -math.cos(math.radians(35)), 0)) * 0.362
    for k in range(5):
        c = Vector((-0.55, 0.1, 0.27)) + d
        tube([c + Matrix.Rotation(math.radians(35), 3, "Z") @ Vector((math.cos(a / 6 * math.pi) * (0.05 + k * 0.045), 0, math.sin(a / 6 * math.pi) * (0.05 + k * 0.045)))
              for a in range(12)], 0.009, edge if k % 2 else mat((0.15, 0.25, 0.15), 0.8), closed=True)
    tube([Vector((-0.55, 0.1, 0.27)) + Matrix.Rotation(math.radians(35), 3, "Z") @ Vector((math.cos(a / 6 * math.pi) * 0.285, 0, math.sin(a / 6 * math.pi) * 0.285))
          for a in range(12)], 0.028, mat((0.8, 0.1, 0.1), 0.5), closed=True)


def card(at, turn, color, stripe=None, photo=False, chip=False):
    o = Matrix.Translation(at) @ Euler([math.radians(a) for a in turn]).to_matrix().to_4x4()
    dark = mat((0.1, 0.12, 0.16), 0.5)
    parts = [plate(rounded(1.5, 0.95, 0.09), 0.035, mat(color, 0.3, 0, 0.5), bevel=0.01)]
    if stripe:
        parts.append(box((1.5, 0.17, 0.004), mat(stripe, 0.35), (0, 0.3, 0.019), bevel=0.001))
    if photo:
        parts += [box((0.4, 0.5, 0.006), mat((0.55, 0.68, 0.8), 0.5), (-0.46, -0.12, 0.02), bevel=0.002),
                  ball((0.19, 0.22, 0.02), mat((0.7, 0.45, 0.32), 0.6), (-0.46, -0.03, 0.022)), ball((0.33, 0.24, 0.02), dark, (-0.46, -0.29, 0.022))]
        parts += [box((w, 0.045, 0.006), dark, (-0.13 + w / 2, y, 0.02), bevel=0.001) for w, y in ((0.7, 0.07), (0.52, -0.05), (0.6, -0.17), (0.36, -0.29))]
    if chip:
        parts += [plate(rounded(0.24, 0.18, 0.03), 0.01, mat((0.85, 0.62, 0.22), 0.25, 1.0), (-0.45, 0.06, 0.02), bevel=0.002)]
        parts += [box((0.24, 0.05, 0.006), mat((0.9, 0.9, 0.92), 0.4), (-0.46 + i * 0.3, -0.17, 0.02), bevel=0.001) for i in range(4)]
    for ob in parts:
        ob.matrix_world = o @ ob.matrix_basis


@item((0, 0, 0), (16, 52))
def fake_ids():
    card((-0.2, 0.28, 0), (0, 0, 22), (0.75, 0.55, 0.62), (0.45, 0.08, 0.2), photo=True)
    card((0.0, 0.05, 0.06), (0, 0, 4), (0.62, 0.75, 0.62), (0.08, 0.3, 0.14), photo=True)
    card((0.22, -0.2, 0.12), (0, 0, -14), (0.7, 0.8, 0.88), (0.06, 0.2, 0.5), photo=True)


@item((0, 0, 0), (16, 52))
def bank_cards():
    card((-0.25, 0.3, 0), (0, 0, 28), (0.75, 0.55, 0.12), chip=True)
    card((0.0, 0.06, 0.06), (0, 0, 7), (0.03, 0.035, 0.045), chip=True)
    card((0.24, -0.2, 0.12), (0, 0, -13), (0.62, 0.05, 0.1), chip=True)


@item((0, 0, 0), (14, 52))
def plates():
    for i, (tag, a) in enumerate((("ABD C21", 17), ("KLM D07", 0), ("GTR E94", -14))):
        o = Matrix.Translation((i * 0.12 - 0.12, 0.3 - i * 0.28, i * 0.06)) @ Matrix.Rotation(math.radians(a), 4, "Z")
        dark = mat((0.02, 0.12, 0.3), 0.4)
        for ob in (plate(rounded(1.9, 0.95, 0.09), 0.04, mat((0.86, 0.87, 0.85), 0.35, 0.1, 0.3), bevel=0.012,
                         holes=[ring(0.035, 16, x, 0.37) for x in (-0.55, 0.55)]),
                   plate(rounded(1.84, 0.89, 0.07), 0.012, dark, (0, 0, 0.018), bevel=0.003, holes=[rounded(1.78, 0.83, 0.06)]),
                   words(tag, 0.42, dark, (0, -0.06, 0.03), depth=0.012), words("LEONIDA", 0.14, mat((0.9, 0.35, 0.1), 0.4), (0, 0.32, 0.028))):
            ob.matrix_world = o @ ob.matrix_basis


@item((0, 0, 0), (20, 46))
def tickets():
    white, ink, red = mat((0.88, 0.87, 0.82), 0.9), mat((0.15, 0.16, 0.2), 0.9), mat((0.75, 0.08, 0.08), 0.8)
    for i, a in enumerate((20, 8, -5, -18)):
        o = Matrix.Translation((i * 0.1 - 0.15, 0, i * 0.03)) @ Matrix.Rotation(math.radians(a), 4, "Z")
        parts = [box((0.85, 1.35, 0.015), white, bevel=0.003), box((0.85, 0.2, 0.018), red, (0, 0.57, 0), bevel=0.003)]
        parts += [box((w, 0.035, 0.006), ink, (-0.33 + w / 2, 0.34 - k * 0.13, 0.009), bevel=0.001) for k, w in enumerate((0.6, 0.45, 0.62, 0.5, 0.3, 0.55))]
        for ob in parts:
            ob.matrix_world = o @ ob.matrix_basis


# ---------------------------------------------------------------- stolen goods and tools
@item((0, 0, 0), (32, 28))
def electronics():
    card_, dark = mat((0.42, 0.26, 0.13), 0.9), black(0.03, 0.3)
    for size, at in (((1.7, 0.05, 0.8), (0, -0.6, 0.4)), ((1.7, 0.05, 0.8), (0, 0.6, 0.4)), ((0.05, 1.2, 0.8), (-0.83, 0, 0.4)), ((0.05, 1.2, 0.8), (0.83, 0, 0.4)), ((1.7, 1.2, 0.05), (0, 0, 0.02))):
        box(size, card_, at, bevel=0.01)
    box((1.7, 0.5, 0.04), card_, (0, -0.82, 0.7), (38, 0, 0), 0.01)
    box((0.5, 0.04, 0.95), dark, (-0.42, 0.2, 0.82), (-8, 0, 0), 0.02)
    box((0.44, 0.02, 0.86), mat((0.1, 0.4, 0.75), 0.1, 0, 1, glow=0.25), (-0.42, 0.172, 0.82), (-8, 0, 0), 0.005)
    box((0.95, 0.06, 0.65), steel(0.6), (0.25, 0.38, 0.85), (-6, 8, 0), 0.03)
    cyl(0.2, 0.22, dark, (0.42, -0.18, 0.92), (90, 0, 0))
    cyl(0.14, 0.03, mat((0.12, 0.16, 0.35), 0.05, 0, 1), (0.42, -0.3, 0.92), (90, 0, 0))
    box((0.72, 0.24, 0.5), dark, (0.42, -0.02, 0.88), bevel=0.05)
    tube([(-0.1, -0.35, 0.8), (-0.3, -0.5, 1.0), (-0.55, -0.66, 0.75), (-0.5, -0.72, 0.4), (-0.35, -0.7, 0.3)], 0.022, mat((0.9, 0.9, 0.9), 0.5))


@item((0, 0, 0), (30, 24))
def stolen_bag():
    cloth, strap = mat((0.05, 0.07, 0.11), 0.95), mat((0.02, 0.02, 0.025), 0.8)
    ob = cushion(2.2, 1.15, 1.15, cloth, (0, 0, 0.5), wild=0.02, seed=5)
    ob.rotation_euler = (math.radians(90), 0, 0)
    for x in (-0.45, 0.45):
        tube([(x, -0.42, 0.1), (x, -0.62, 0.5), (x, -0.5, 0.95), (x, -0.2, 1.1)], 0.045, strap)
    tube([(-0.45, -0.3, 1.0), (-0.42, -0.34, 1.35), (0, -0.38, 1.5), (0.42, -0.34, 1.35), (0.45, -0.3, 1.0)], 0.045, strap)
    box((1.6, 0.03, 0.03), steel(0.7), (0, 0.0, 1.075), bevel=0.01)
    bill((0.32, -0.02, 1.12), (70, 15, 20))


@item((0, 0, 0), (28, 22))
def shop_goods():
    paper, tag = mat((0.85, 0.2, 0.45), 0.5, 0, 0.3), mat((0.95, 0.95, 0.95), 0.6)
    box((1.1, 0.55, 1.3), paper, (0, 0, 0.65), bevel=0.015)
    box((1.02, 0.47, 0.02), black(0.01), (0, 0, 1.3), bevel=0.002)
    for y in (-0.27, 0.27):
        tube([(-0.28, y, 1.25), (-0.27, y, 1.65), (0, y, 1.8), (0.27, y, 1.65), (0.28, y, 1.25)], 0.022, tag)
    box((0.42, 0.3, 0.5), mat((0.1, 0.5, 0.8), 0.4), (-0.22, 0, 1.3), (0, -8, 5), 0.02)
    cyl(0.12, 0.6, mat((0.95, 0.75, 0.15), 0.3, 0, 0.5), (0.26, 0.02, 1.33), (0, 10, 0))
    plate(ring(0.24), 0.02, tag, (0.12, -0.29, 0.72), (90, 0, 0), 0.004)
    words("SALE", 0.16, mat((0.8, 0.05, 0.1), 0.5), (0.12, -0.305, 0.72), (90, 0, 0))


@item((0, 0, 0), (20, 50))
def burglar_tools():
    grip, red = mat((0.85, 0.5, 0.05), 0.4, 0, 0.4), mat((0.7, 0.05, 0.04), 0.4, 0, 0.4)
    lathe([(0, 0), (0.12, 0), (0.17, 0.08), (0.15, 0.4), (0.17, 0.62), (0.1, 0.72), (0, 0.72)], grip, (-0.95, -0.55, 0.15), (0, 90, 38))
    a = math.radians(38)
    cyl(0.045, 1.15, steel(0.75, 0.2), (-0.95 + math.cos(a) * 1.27, -0.55 + math.sin(a) * 1.27, 0.15), (0, 90, 38))
    box((0.16, 0.12, 0.025), steel(0.75, 0.2), (-0.95 + math.cos(a) * 1.88, -0.55 + math.sin(a) * 1.88, 0.15), (0, 0, 38), 0.008)
    plate([(-1.1, -0.07), (0.85, -0.07), (0.95, -0.13), (1.05, -0.02), (0.93, 0.0), (0.98, 0.09), (0.8, 0.07), (-1.1, 0.07)], 0.03, steel(0.6, 0.3), (0, 0.05, 0.05), (0, 0, -32), 0.008)
    box((0.42, 0.2, 0.07), red, (-0.78, 0.55, 0.05), (0, 0, -32), 0.03)


# ---------------------------------------------------------------- alcohol
def bottle(glass, drink, label, cap, level=0.8, name="RUM"):
    shape = [(0, 0), (0.36, 0), (0.4, 0.05), (0.4, 1.15), (0.34, 1.35), (0.16, 1.6), (0.14, 1.95), (0.16, 1.97), (0.16, 2.05), (0.13, 2.05)]
    lathe([(r * 0.92, max(0.03, z)) for r, z in shape if z <= level * 1.5] + [(0, min(1.15, level * 1.5))], drink)
    lathe(shape, glass)
    lathe([(0.405, 0.32), (0.41, 0.33), (0.41, 0.97), (0.405, 0.98)], label)
    words(name, 0.2, mat((0.1, 0.05, 0.02), 0.6), (0, -0.418, 0.68), (90, 0, 0))
    if cap:
        cyl(0.17, 0.2, cap, (0.72, -0.2, 0.17), (90, 0, 25))


@item((0, 0, 0), (0, 14))
def rum():
    bottle(mat((0.35, 0.13, 0.03), 0.05, 0, 1, 0.55), mat((0.45, 0.14, 0.02), 0.1, 0, 1), mat((0.9, 0.82, 0.62), 0.7), mat((0.75, 0.55, 0.2), 0.3, 1.0), 0.72, "RON")


@item((0, 0, 0), (0, 14))
def vodka():
    bottle(mat((0.75, 0.88, 0.95), 0.03, 0, 1, 0.33), mat((0.7, 0.83, 0.92), 0.05, 0, 1, 0.55), mat((0.85, 0.88, 0.92), 0.5), steel(0.7), 0.42, "VODKA")


def beer_can(at=(0, 0, 0), turn=(0, 0, 0), s=1.0):
    alu, paint = steel(0.8, 0.2), mat((0.9, 0.55, 0.05), 0.25, 0.5, 0.5)
    o = Matrix.Translation(at) @ Euler([math.radians(a) for a in turn]).to_matrix().to_4x4() @ Matrix.Scale(s, 4)
    for ob in (lathe([(0, 0), (0.3, 0), (0.38, 0.1), (0.38, 0.14)], alu), lathe([(0.38, 0.14), (0.381, 1.12)], paint),
               lathe([(0.38, 1.12), (0.32, 1.25), (0.33, 1.29), (0.3, 1.29), (0.29, 1.23), (0, 1.23)], alu),
               lathe([(0.383, 0.42), (0.386, 0.43), (0.386, 0.82), (0.383, 0.83)], mat((0.92, 0.92, 0.9), 0.4)),
               words("BEER", 0.2, mat((0.55, 0.05, 0.05), 0.4), (0, -0.395, 0.63), (90, 0, 0)),
               ball((0.17, 0.12, 0.02), black(0.0), (0, -0.14, 1.235)), plate(rounded(0.13, 0.26, 0.06), 0.015, alu, (0, 0.03, 1.26), (12, 0, 0), 0.004)):
        ob.matrix_world = o @ ob.matrix_basis


@item((0, 0, 0), (0, 24))
def beer():
    beer_can()


@item((0, 0, 0), (30, 32))
def cooler():
    blue, white = mat((0.03, 0.2, 0.6), 0.35, 0, 0.4), mat((0.9, 0.92, 0.94), 0.4, 0, 0.3)
    for size, at in (((1.7, 0.08, 0.85), (0, -0.5, 0.43)), ((1.7, 0.08, 0.85), (0, 0.5, 0.43)), ((0.08, 1.08, 0.85), (-0.81, 0, 0.43)), ((0.08, 1.08, 0.85), (0.81, 0, 0.43))):
        box(size, blue, at, bevel=0.03)
    box((1.76, 1.14, 0.1), white, (0, 0.62, 1.2), (75, 0, 0), 0.04)
    rnd = random.Random(4)
    box((1.5, 0.9, 0.5), mat((0.8, 0.9, 0.97), 0.2, 0, 1), (0, 0, 0.42), bevel=0.05)
    ice = mat((0.86, 0.95, 1.0), 0.08, 0, 1, 0.85)
    for _ in range(70):
        s = rnd.uniform(0.09, 0.17)
        box((s, s, s), ice, (rnd.uniform(-0.7, 0.7), rnd.uniform(-0.4, 0.4), rnd.uniform(0.66, 0.78)), [rnd.uniform(0, 90) for _ in range(3)], 0.02)
    for x, y, a in ((-0.45, -0.1, 12), (0.02, 0.1, -8), (0.48, -0.08, 9)):
        beer_can((x, y, 0.35), (0, a, 0), 0.62)


# ---------------------------------------------------------------- everyday things
@item((0, 0, -14), (20, 46))
def wallet():
    leather, inside = mat((0.2, 0.085, 0.035), 0.55, 0, 0.25), mat((0.3, 0.14, 0.06), 0.6)
    plate(rounded(1.5, 1.1, 0.1), 0.1, leather, (0, 0, 0.05), bevel=0.04)
    bill((0.05, 0.22, 0.13), (0, 0, 3))
    plate(rounded(1.5, 1.0, 0.1), 0.1, inside, (0, -0.05, 0.19), (3, 0, 0), 0.04)
    tube([(x, y, 0.245) for x, y in rounded(1.38, 0.88, 0.06, 3)], 0.008, mat((0.75, 0.55, 0.3), 0.7), closed=True)
    plate(rounded(0.4, 0.3, 0.08), 0.05, leather, (0.6, -0.05, 0.25), bevel=0.02)
    cyl(0.07, 0.05, mat((0.8, 0.6, 0.25), 0.25, 1.0), (0.55, -0.05, 0.28))


@item((58, 0, 16), (8, 14))
def phone():
    plate(rounded(0.95, 1.95, 0.16), 0.13, steel(0.3, 0.25), bevel=0.04)
    plate(rounded(0.88, 1.88, 0.13), 0.02, mat((0.01, 0.01, 0.015), 0.05, 0, 1), (0, 0, 0.062), bevel=0.004)
    glow = [(0.95, 0.25, 0.55), (0.98, 0.5, 0.3), (0.2, 0.75, 0.85), (0.45, 0.25, 0.85), (0.3, 0.8, 0.4), (0.95, 0.75, 0.2)]
    plate(rounded(0.82, 1.82, 0.1), 0.01, mat((0.12, 0.06, 0.25), 0.1, 0, 1, glow=0.6), (0, 0, 0.074), bevel=0.002)
    for i in range(12):
        plate(rounded(0.18, 0.18, 0.045), 0.012, mat(glow[(i * 5) % 6], 0.3, glow=0.5), (-0.26 + i % 3 * 0.26, 0.32 - i // 3 * 0.27, 0.082), bevel=0.003)
    words("12:47", 0.24, mat((1, 1, 1), 0.4, glow=0.8), (0, 0.62, 0.082))
    cyl(0.035, 0.01, black(0.0), (0, 0.84, 0.084))


@item((0, 0, 0), (12, 55))
def keys():
    tube([(0.34 * math.cos(a / 6 * math.pi) - 0.45, 0.34 * math.sin(a / 6 * math.pi) + 0.5, 0.05) for a in range(12)], 0.03, steel(0.75, 0.15), closed=True)
    for turn, tone, z in ((-62, (0.75, 0.55, 0.2), 0.04), (-28, (0.7, 0.7, 0.72), 0.1)):
        m = mat(tone, 0.25, 1.0)
        o = Matrix.Translation((-0.45, 0.5, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Translation((0.3, 0, 0))
        blade = [(0.45, 0.07), (1.35, 0.07), (1.42, 0.0), (1.35, -0.06), (1.25, -0.02), (1.15, -0.08), (1.05, -0.03), (0.95, -0.08), (0.85, -0.03), (0.75, -0.07), (0.45, -0.07)]
        for ob in (plate(ring(0.26, 32, 0.24), 0.05, m, bevel=0.012, holes=[ring(0.07, 16, 0.08)]), plate(blade, 0.045, m, bevel=0.01)):
            ob.matrix_world = o @ ob.matrix_basis
    fob = Matrix.Translation((-0.45, 0.5, 0.1)) @ Matrix.Rotation(math.radians(-118), 4, "Z")
    parts = [plate(rounded(0.95, 0.5, 0.2), 0.2, black(0.03, 0.35), (0.85, 0, 0), bevel=0.06), tube([(0.3, 0, 0), (0.45, 0, 0)], 0.03, steel(0.7))]
    parts += [plate(rounded(0.2, 0.26, 0.05), 0.03, mat(c, 0.4), (0.62 + i * 0.25, 0, 0.1), bevel=0.01) for i, c in enumerate(((0.12, 0.12, 0.14), (0.12, 0.12, 0.14), (0.75, 0.08, 0.08)))]
    for ob in parts:
        ob.matrix_world = fob @ ob.matrix_basis


@item((0, 0, 0), (26, 20))
def cigarettes():
    red, white, tan = mat((0.75, 0.04, 0.05), 0.3, 0, 0.5), mat((0.93, 0.93, 0.9), 0.5), mat((0.85, 0.5, 0.2), 0.7)
    box((0.95, 0.42, 1.2), white, (0, 0, 0.6), bevel=0.02)
    plate([(-0.485, 0.62), (0.485, 0.62), (0.485, 1.21), (-0.485, 1.21)], 0.44, red, bevel=0.012).rotation_euler = (math.radians(90), 0, 0)
    words("LEONIDA", 0.18, white, (0, -0.235, 0.9), (90, 0, 0))
    words("LIGHTS", 0.12, red, (0, -0.222, 0.4), (90, 0, 0))
    box((0.95, 0.06, 0.42), red, (0, 0.3, 1.36), (-35, 0, 0), 0.015)
    for i in range(6):
        for y in (-0.1, 0.06):
            up = 0.28 if (i, y) == (3, -0.1) else 0.0
            cyl(0.062, 0.3, tan, (-0.36 + i * 0.145, y, 1.24 + up))
            cyl(0.06, 0.5, white, (-0.36 + i * 0.145, y, 0.95 + up))


@item((0, 0, 0), (24, 20))
def lighter():
    plate(rounded(0.55, 0.32, 0.15), 1.25, mat((0.05, 0.6, 0.55), 0.12, 0, 1, 0.92), (0, 0, 0.62), bevel=0.03)
    box((0.5, 0.29, 0.32), steel(0.75, 0.2), (0.0, 0, 1.4), bevel=0.05)
    cyl(0.14, 0.13, steel(0.4), (-0.1, 0, 1.6), (90, 0, 0))
    box((0.2, 0.24, 0.1), mat((0.75, 0.06, 0.06), 0.4), (0.17, 0, 1.6), (0, 18, 0), 0.03)
    flame = [(0, 0), (0.05, 0.03), (0.095, 0.16), (0.075, 0.32), (0.03, 0.5), (0, 0.6)]
    lathe(flame, mat((1.0, 0.55, 0.1), 0.5, glow=2.4), (-0.05, 0, 1.72))
    lathe([(r * 0.5, z * 0.55) for r, z in flame], mat((1.0, 0.9, 0.5), 0.5, glow=3), (-0.05, -0.05, 1.73))


@item((0, 0, 0), (22, 42))
def gum():
    foil_, mint = steel(0.85, 0.35), mat((0.1, 0.6, 0.75), 0.35, 0, 0.5)
    box((0.62, 1.25, 0.22), mint, (-0.15, 0, 0.11), (0, 0, 24), 0.03)
    words("MINT", 0.27, mat((0.96, 0.96, 0.96), 0.5), (-0.15, 0, 0.225), (0, 0, 114))
    for i in range(3):
        box((0.17, 0.72, 0.045), foil_, (-0.52 + i * 0.18, 0.62 + i * 0.09, 0.11), (0, 0, 24), 0.01)
    box((0.2, 0.95, 0.045), mat((0.85, 0.9, 0.85), 0.8), (0.72, -0.1, 0.03), (0, 0, -8), 0.012)
    box((0.22, 0.45, 0.055), foil_, (0.76, -0.36, 0.03), (0, 0, -8), 0.012)


@item((0, 0, 18), (18, 26))
def sunglasses():
    frame, lens = black(0.02, 0.2), mat((0.1, 0.03, 0.16), 0.04, 0.2, 1, 0.93)
    for x in (-0.55, 0.55):
        pts = [(0.44 * abs(math.cos(a)) ** 0.75 * math.copysign(1, math.cos(a)), 0.34 * abs(math.sin(a)) ** 0.75 * math.copysign(1, math.sin(a)))
               for a in (2 * math.pi * i / 40 + 0.01 for i in range(40))]
        plate([(px * 1.18, py * 1.18) for px, py in pts], 0.09, frame, (x, 0, 0.42), (90, 0, 0), 0.03, holes=[pts])
        plate(pts, 0.03, lens, (x, 0, 0.42), (90, 0, 0), 0.008)
        s = math.copysign(1, x)
        tube([(s * 1.05, 0.02, 0.6), (s * 1.08, 0.5, 0.6), (s * 1.04, 1.1, 0.56), (s * 0.98, 1.4, 0.3)], 0.045, frame)
    tube([(-0.12, 0, 0.5), (0, -0.02, 0.6), (0.12, 0, 0.5)], 0.045, frame)


@item((0, 0, 0), (24, 34))
def earbuds():
    white, inside = mat((0.92, 0.92, 0.93), 0.18, 0, 0.8), mat((0.75, 0.76, 0.78), 0.4)
    plate(rounded(1.35, 0.55, 0.26), 0.75, white, (0, 0, 0.38), bevel=0.12)
    plate(rounded(1.2, 0.42, 0.2), 0.02, inside, (0, 0, 0.755), bevel=0.004)
    plate(rounded(1.35, 0.55, 0.26), 0.3, white, (0, 0.42, 1.05), (-78, 0, 0), 0.12)
    for x in (-0.32, 0.32):
        ball((0.36, 0.34, 0.34), white, (x, -0.02, 0.98))
        cyl(0.075, 0.45, white, (x, 0.02, 0.78))
        ball((0.17, 0.12, 0.17), black(0.02), (x, -0.17, 1.0))
    cyl(0.028, 0.02, mat((0.1, 0.9, 0.3), 0.4, glow=2), (0, -0.277, 0.45), (90, 0, 0))


@item((0, 0, 0), (0, 20))
def medicine():
    amber = mat((0.9, 0.3, 0.02), 0.08, 0, 1, 0.55)
    lathe([(0, 0), (0.45, 0), (0.5, 0.05), (0.5, 1.15), (0.44, 1.2)], amber)
    rnd = random.Random(2)
    for _ in range(45):
        cyl(0.1, 0.06, mat((0.95, 0.95, 0.92), 0.5), (rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), rnd.uniform(0.08, 0.85)), [rnd.uniform(0, 180) for _ in range(3)])
    lathe([(0.505, 0.22), (0.51, 0.23), (0.51, 0.9), (0.505, 0.91)], mat((0.95, 0.95, 0.95), 0.6))
    ink = mat((0.05, 0.25, 0.6), 0.6)
    words("Rx", 0.3, ink, (-0.1, -0.52, 0.68), (90, 0, -8))
    words("PHARMACY", 0.1, ink, (0, -0.52, 0.42), (90, 0, 0))
    white = mat((0.95, 0.95, 0.95), 0.35, 0, 0.4)
    cyl(0.54, 0.32, white, (0, 0, 1.34), edge=0.05)
    for i in range(36):
        a = 2 * math.pi * i / 36
        box((0.03, 0.04, 0.24), white, (0.54 * math.cos(a), 0.54 * math.sin(a), 1.34), (0, 0, math.degrees(a)), 0.01)


@item((0, 0, 0), (26, 22))
def fast_food():
    red, yellow = mat((0.8, 0.06, 0.05), 0.4, 0, 0.3), mat((0.98, 0.72, 0.12), 0.6)
    lathe([(0, 0), (0.26, 0), (0.37, 1.05), (0.4, 1.05), (0.4, 1.12), (0, 1.14)], mat((0.93, 0.93, 0.93), 0.4), (0.62, 0.15, 0))
    lathe([(0.29, 0.25), (0.345, 0.78)], red, (0.62, 0.15, 0))
    cyl(0.025, 0.75, red, (0.66, 0.15, 1.4), (0, 10, 0))
    plate([(-0.35, 0), (0.35, 0), (0.45, 0.72), (0.2, 0.6), (0, 0.57), (-0.2, 0.6), (-0.45, 0.72)], 0.3, red, (-0.3, -0.1, 0), (90, 0, 0), 0.02)
    rnd = random.Random(5)
    for i in range(18):
        box((0.075, 0.075, 0.75), yellow, (-0.63 + i % 9 * 0.083, -0.03 - (i // 9) * 0.12, 0.62 + rnd.uniform(-0.05, 0.16)), (rnd.uniform(-6, 6), rnd.uniform(-9, 9), 0), 0.012)


@item((0, 0, 24), (18, 30))
def sandwich():
    bread, crust = mat((0.9, 0.7, 0.42), 0.95), mat((0.45, 0.22, 0.07), 0.9)
    tri = [(-0.85, -0.45), (0.85, -0.45), (0.0, 0.62)]
    for z, m, s, t in ((0.12, bread, 1, 0.2), (0.27, mat((0.25, 0.55, 0.1), 0.7), 1.08, 0.05), (0.33, mat((0.85, 0.12, 0.06), 0.4, 0, 0.5), 0.98, 0.07), (0.4, mat((0.98, 0.7, 0.1), 0.5), 1.05, 0.05), (0.47, mat((0.85, 0.45, 0.4), 0.6), 1.0, 0.07), (0.61, bread, 1, 0.2)):
        plate([(x * s, y * s) for x, y in tri], t, m, (0, 0, z), bevel=min(0.02, t * 0.35))
    for z in (0.12, 0.61):
        for a, b in ((tri[0], tri[2]), (tri[1], tri[2])):
            tube([(a[0], a[1], z), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z), (b[0], b[1], z)], 0.1, crust)


@item((0, 0, 0), (24, 18))
def laundry():
    sack = mat((0.75, 0.78, 0.82), 0.95)
    lathe([(0, 0), (0.55, 0.02), (0.78, 0.25), (0.8, 0.6), (0.62, 0.98), (0.3, 1.2), (0.2, 1.3), (0.34, 1.48), (0.4, 1.56), (0.3, 1.5), (0, 1.42)], sack)
    tube([(0.23 * math.cos(a / 6 * math.pi), 0.23 * math.sin(a / 6 * math.pi), 1.3) for a in range(12)], 0.035, mat((0.1, 0.25, 0.6), 0.8), closed=True)
    tube([(0.2, -0.12, 1.3), (0.4, -0.4, 1.2), (0.45, -0.62, 0.95)], 0.028, mat((0.1, 0.25, 0.6), 0.8))
    sock = mat((0.85, 0.25, 0.3), 0.95)
    tube([(0.12, -0.1, 1.4), (0.42, -0.28, 1.62), (0.62, -0.42, 1.4), (0.82, -0.5, 1.36)], 0.12, sock)
    box((0.6, 0.03, 0.5), mat((0.15, 0.4, 0.3), 0.95), (-0.35, -0.35, 1.4), (-40, 25, -25), 0.012)


@item((0, 0, 0), (18, 44))
def flip_flop():
    sole = [(0.0, -1.0), (0.28, -0.92), (0.36, -0.62), (0.3, -0.15), (0.38, 0.3), (0.42, 0.66), (0.28, 0.95), (0.0, 1.02), (-0.24, 0.92), (-0.34, 0.6), (-0.3, 0.2), (-0.24, -0.2), (-0.3, -0.65), (-0.24, -0.92)]
    fine = []
    for i in range(len(sole)):
        a, b, c, d = (Vector(sole[(i + k - 1) % len(sole)]) for k in range(4))
        for t in (0, 0.25, 0.5, 0.75):
            fine.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    plate(fine, 0.12, mat((0.95, 0.35, 0.55), 0.7), (0, 0, 0.06), (0, 0, -28), 0.03)
    plate([(x * 0.93, y * 0.95) for x, y in fine], 0.05, mat((0.1, 0.65, 0.7), 0.8), (0, 0, 0.14), (0, 0, -28), 0.015)
    r = Matrix.Rotation(math.radians(-28), 3, "Z")
    strap = mat((0.98, 0.8, 0.15), 0.4, 0, 0.3)
    for x in (-0.33, 0.35):
        tube([r @ Vector(p) for p in ((0.02, 0.6, 0.12), (0.02, 0.58, 0.32), (x * 0.6, 0.3, 0.42), (x, -0.02, 0.28), (x * 1.0, -0.1, 0.1))], 0.055, strap)


@item((0, 0, 0), (28, 24))
def flamingo():
    pink, deep = mat((0.98, 0.25, 0.5), 0.22, 0, 0.9), mat((0.85, 0.12, 0.35), 0.3, 0, 0.6)
    tube([(0.75 * math.cos(a / 6 * math.pi), 0.62 * math.sin(a / 6 * math.pi), 0.3) for a in range(12)], 0.3, pink, closed=True)
    tube([(-0.75, -0.1, 0.35), (-0.98, -0.12, 0.85), (-0.72, -0.14, 1.3), (-0.62, -0.15, 1.65), (-0.95, -0.17, 1.8), (-1.12, -0.18, 1.62)], 0.17, pink, radii=[1.3, 1, 0.8, 0.8, 1, 1])
    ball((0.42, 0.34, 0.36), pink, (-1.05, -0.17, 1.66))
    tube([(-1.2, -0.18, 1.62), (-1.42, -0.19, 1.55), (-1.46, -0.19, 1.38)], 0.09, black(0.02), radii=[1.2, 1, 0.4])
    for y in (-0.345, 0.0):
        ball((0.08, 0.04, 0.09), black(0.0, 0.1), (-1.1, y, 1.72))
    for s in (-1, 1):
        ball((0.75, 0.18, 0.5), deep, (0.15, s * 0.82, 0.5), (0, 20, 0))
    ball((0.5, 0.35, 0.3), deep, (1.0, 0, 0.62), (0, -40, 0))


@item((0, 0, -20), (24, 28))
def gator():
    skin, belly, white = mat((0.1, 0.45, 0.1), 0.35, 0, 0.5), mat((0.7, 0.8, 0.3), 0.4, 0, 0.4), mat((0.96, 0.96, 0.92), 0.3)
    tube([(-0.5, 0, 0.3), (0, 0, 0.36), (0.55, 0, 0.32), (1.05, 0.12, 0.2), (1.5, 0.42, 0.12)], 0.3, skin, radii=[0.95, 1.15, 0.95, 0.5, 0.1])
    ball((1.0, 0.45, 0.3), belly, (0, 0, 0.16))
    ball((0.62, 0.5, 0.42), skin, (-0.72, 0, 0.42))
    ball((0.95, 0.38, 0.17), skin, (-1.15, 0, 0.5), (0, 12, 0))
    ball((0.9, 0.36, 0.14), belly, (-1.1, 0, 0.28), (0, -8, 0))
    for s in (-1, 1):
        ball((0.17, 0.17, 0.2), white, (-0.78, s * 0.14, 0.66))
        ball((0.08, 0.08, 0.11), black(0.0, 0.1), (-0.85, s * 0.17, 0.69))
        for i in range(5):
            lathe([(0.03, 0), (0, 0.09)], white, (-1.45 + i * 0.13, s * 0.15, 0.42), (180, 0, 0), 12)
        for x in (-0.3, 0.45):
            tube([(x, s * 0.2, 0.25), (x - 0.03, s * 0.42, 0.18), (x - 0.12, s * 0.48, 0.05)], 0.09, skin)
    for i in range(8):
        lathe([(0.085, 0), (0, 0.17)], skin, (-0.45 + i * 0.17, 0, 0.62 - abs(i - 2.5) * 0.022), (0, 0, 0), 12)


@item((0, 0, 0), (16, 44))
def fishing_rod():
    cork, rod = mat((0.65, 0.42, 0.22), 0.9), black(0.02, 0.2)
    cyl(0.09, 0.75, cork, (-1.0, -0.6, 0.12), (0, 90, 30))
    tube([(-0.7, -0.43, 0.12), (0.05, 0.0, 0.12)], 0.04, rod)
    tube([(0.18, -0.12, 0.1), (0.65, 0.35, 0.12), (1.0, 0.85, 0.1)], 0.028, rod, radii=[1.2, 0.8, 0.4])
    for a in (0, 50, -40):
        tube([(0.05, 0.0, 0.12), (0.05 + 0.13 * math.cos(math.radians(30 + a)), 0.13 * math.sin(math.radians(30 + a)), 0.13)], 0.014, mat((0.75, 0.6, 0.4), 0.8))
    cyl(0.2, 0.22, steel(0.6), (-0.52, -0.5, 0.1), (90, 0, 30))
    cyl(0.14, 0.24, mat((0.2, 0.6, 0.85), 0.5), (-0.52, -0.5, 0.1), (90, 0, 30))
    tube([(-0.44, -0.62, 0.14), (-0.3, -0.8, 0.2), (-0.18, -0.78, 0.2)], 0.025, rod)
    ball((0.12, 0.12, 0.12), rod, (-0.16, -0.78, 0.2))
    tube([(0.05, 0.02, 0.15), (0.0, 0.45, 0.1), (0.45, 0.7, 0.05), (0.9, 0.2, 0.05), (1.15, -0.2, 0.06)], 0.009, mat((0.9, 0.95, 1.0), 0.3))
    ball((0.24, 0.24, 0.24), mat((0.9, 0.08, 0.06), 0.25, 0, 0.6), (1.15, -0.2, 0.14))


@item((62, 0, 6), (8, 12))
def evidence():  # anything without a picture of its own
    cushion(1.4, 1.75, 0.38, foil(0.16), wild=0.02, seed=12)
    box((0.7, 0.5, 0.28), mat((0.5, 0.35, 0.2), 0.9), (0, -0.35, 0), (0, 0, 12), 0.03)
    box((1.4, 0.36, 0.03), mat((0.85, 0.08, 0.08), 0.5), (0, 0.72, 0.02), bevel=0.008)
    words("EVIDENCE", 0.2, mat((0.97, 0.97, 0.97), 0.5), (0, 0.72, 0.037))
    box((0.95, 0.42, 0.01), mat((0.95, 0.95, 0.92), 0.7), (0, 0.27, 0.19), (-6, 0, 0), 0.003)
    for i, w in enumerate((0.75, 0.55, 0.65)):
        box((w, 0.03, 0.006), mat((0.2, 0.2, 0.25), 0.8), (-0.38 + w / 2, 0.38 - i * 0.11, 0.2), (-6, 0, 0), 0.001)


# ---------------------------------------------------------------- crime scene
@item((0, 0, 0), (22, 38))
def casings():
    brass, rim, primer = mat((0.86, 0.6, 0.2), 0.2, 1.0), mat((0.7, 0.45, 0.13), 0.25, 1.0), mat((0.55, 0.5, 0.42), 0.35, 1.0)
    for x, y, a, up in ((-0.75, -0.2, 24, False), (0.45, -0.45, -38, False), (0.1, 0.5, 75, False), (0.85, 0.35, 0, True), (-0.35, 0.15, 0, True)):
        turn, z = ((0, 0, 0), 0.0) if up else ((0, 90, a), 0.17)
        shape = [(0, 0), (0.15, 0), (0.17, 0.02), (0.17, 0.07), (0.14, 0.09), (0.165, 0.13), (0.16, 0.78), (0.135, 0.78), (0.135, 0.2), (0, 0.2)]
        o = Matrix.Translation((x, y, z)) @ Euler([math.radians(k) for k in turn]).to_matrix().to_4x4()
        for ob in (lathe(shape, brass), lathe([(0.151, -0.003), (0.172, 0.018), (0.172, 0.072)], rim), cyl(0.06, 0.012, primer, (0, 0, -0.001))):
            ob.matrix_world = o @ ob.matrix_basis


@item((0, 0, 0), (12, 52))
def photo():  # the print of a crime scene photo
    white = mat((0.93, 0.93, 0.91), 0.45, 0, 0.3)
    for i, a in enumerate((14, -7)):
        o = Matrix.Translation((i * 0.16 - 0.1, 0.1 - i * 0.12, i * 0.04)) @ Matrix.Rotation(math.radians(a), 4, "Z")
        parts = [box((1.35, 1.6, 0.025), white, bevel=0.006), box((1.15, 1.12, 0.006), mat((0.16, 0.17, 0.2), 0.25, 0, 0.8), (0, 0.13, 0.013), bevel=0.001),
                 box((1.15, 0.42, 0.006), mat((0.42, 0.3, 0.38), 0.3, 0, 0.8), (0, 0.48, 0.016), bevel=0.001),
                 plate(ring(0.3, 40), 0.004, mat((0.9, 0.9, 0.9), 0.5), (0, 0.0, 0.02), (0, 0, 0), 0.001, holes=[ring(0.27, 40)]),
                 plate([(-0.17, -0.28), (0.17, -0.28), (0.02, 0.05), (-0.02, 0.05)], 0.006, mat((0.98, 0.78, 0.05), 0.4), (0.3, -0.02, 0.02), bevel=0.001)]
        for ob in parts:
            ob.matrix_world = o @ ob.matrix_basis


@item((0, 0, 0), (24, 24))
def bag():  # the evidence bag the officer carries to the trunk
    cloth, strap, red = mat((0.045, 0.05, 0.06), 0.9), mat((0.02, 0.02, 0.025), 0.8), mat((0.85, 0.07, 0.07), 0.5)
    cushion(2.3, 1.1, 1.1, cloth, (0, 0, 0.5), wild=0.015, seed=8).rotation_euler = (math.radians(90), 0, 0)
    for x in (-0.5, 0.5):
        tube([(x, -0.4, 0.1), (x, -0.6, 0.48), (x, -0.48, 0.92), (x, -0.2, 1.06)], 0.045, strap)
    tube([(-0.5, -0.3, 0.98), (-0.46, -0.34, 1.32), (0, -0.38, 1.46), (0.46, -0.34, 1.32), (0.5, -0.3, 0.98)], 0.045, strap)
    box((1.7, 0.03, 0.03), steel(0.7), (0, 0, 1.045), bevel=0.01)
    box((0.86, 0.02, 0.34), red, (0, -0.585, 0.5), (-4, 0, 0), 0.01)
    words("EVIDENCE", 0.155, mat((0.97, 0.97, 0.97), 0.5), (0, -0.605, 0.5), (86, 0, 0))


@item((0, 0, 0), (24, 20))
def marker():  # the numbered tent beside a trace; the mod writes the number on it
    yellow = mat((1.0, 0.72, 0.02), 0.4, 0, 0.4)
    for s in (-1, 1):
        box((1.3, 0.035, 1.35), yellow, (0, s * 0.3, 0.63), (s * 25, 0, 0), 0.01)
    box((1.3, 0.09, 0.05), yellow, (0, 0, 1.23), bevel=0.02)


# ---------------------------------------------------------------- light, camera, picture
def light(at, size, power, color=(1, 1, 1)):
    data = bpy.data.lights.new("l", "AREA")
    data.size, data.energy, data.color = size, power, color
    ob = bpy.data.objects.new("l", data)
    ob.location = at
    ob.rotation_euler = (-Vector(at)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(ob)


def shoot(name, samples, folder):
    fn, turn, (right, up) = ITEMS[name]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    fn()
    bpy.context.view_layer.update()
    around = Euler([math.radians(a) for a in turn]).to_matrix().to_4x4()
    objects = [o for o in scene.objects]
    for ob in objects:
        ob.matrix_world = around @ ob.matrix_world
    a, b = math.radians(right), math.radians(up)
    look = Vector((math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)))
    turned = look.to_track_quat("Z", "Y").to_matrix()
    bpy.context.view_layer.update()
    points = []
    for ob in objects:
        done = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        mesh = done.to_mesh()
        points += [turned.transposed() @ (ob.matrix_world @ v.co) for v in mesh.vertices]
        done.to_mesh_clear()
    lo, hi = [min(p[i] for p in points) for i in range(3)], [max(p[i] for p in points) for i in range(3)]
    middle = turned @ Vector([(l + h) / 2 for l, h in zip(lo, hi)])
    size = max(hi[0] - lo[0], hi[1] - lo[1])
    for ob in objects:  # every object fills the picture the same way
        ob.matrix_world = Matrix.Scale(2 / size, 4) @ Matrix.Translation(-middle) @ ob.matrix_world
    cam = bpy.data.cameras.new("c")
    cam.type, cam.ortho_scale = "ORTHO", 2.12
    eye = bpy.data.objects.new("c", cam)
    eye.location, eye.rotation_euler = look * 10, turned.to_euler()
    bpy.context.collection.objects.link(eye)
    scene.camera = eye
    light(turned @ Vector((-3.2, 3.6, 4)), 3, 330, (1, 0.96, 0.9))
    light(turned @ Vector((4, 0.5, 2.5)), 3, 130, (0.75, 0.88, 1))
    light(turned @ Vector((1.5, 3, -4)), 2, 260, (0.6, 0.85, 1))
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.62, 0.75, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.55
    scene.world = world
    r = scene.render
    r.engine, r.film_transparent, r.resolution_x, r.resolution_y = "CYCLES", True, PIXELS, PIXELS
    scene.cycles.samples, scene.cycles.use_denoising, scene.cycles.device = samples, True, "CPU"
    scene.cycles.transparent_max_bounces = 16
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = -0.25
    r.image_settings.file_format, r.image_settings.color_mode = "PNG", "RGBA"
    r.filepath = str(pathlib.Path(folder) / f"{name}.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--samples", type=int, default=96)
    ap.add_argument("--out", default=str(ROOT / "scripts/vcpdfr/items"))
    ap.add_argument("--only", default="")
    args = ap.parse_args()
    pathlib.Path(args.out).mkdir(parents=True, exist_ok=True)
    wanted = [n for n in args.only.split(",") if n] or list(ITEMS)
    for name in wanted:
        shoot(name, args.samples, args.out)
        print("rendered", name, file=sys.stderr)
