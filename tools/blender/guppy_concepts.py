"""Guppy design directions (concept stage). Run: python3 build_guppy.py A|B|C OUT.glb

Shared: a hand-sized newt Grub with its own creature skeleton, a big wide
head, huge eyes, four short legs and a thick tail. Obsidian-black skin.
Fire (ember orange) and water (cool blue) live in his body, and where they
meet they glow Guppy purple.

Meshes: "Body" (always), "Calm" (normal-form only: smile), "Obsidian"
(powered-form only: brows, snarl, grown crystals/flames).
Faces -Y, Z up. About 1.3 units nose to tail; the game scales him down.
"""
import sys
import os
import math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import kit
from kit import ball, cyl, tube, box, torus

DIR = (sys.argv[1] if len(sys.argv) > 1 else "A").upper()
OUT = sys.argv[2] if len(sys.argv) > 2 else "/tmp/guppy_%s.glb" % DIR.lower()

OBS = (0.085, 0.075, 0.115, 0.25)
OBS_HI = (0.17, 0.15, 0.24, 0.25)
OBS_DK = (0.05, 0.045, 0.07, 0.2)
BELLY_W = (0.2, 0.4, 0.58, 0.0)
EMBER = (1.0, 0.48, 0.14)
EMBER_HOT = (1.0, 0.72, 0.3)
WATER = (0.28, 0.78, 1.0)
PURPLE = (0.76, 0.34, 1.0)
CRYS_E = (0.98, 0.52, 0.2, 1.0)
CRYS_W = (0.42, 0.78, 1.0, 1.0)
CRYS_P = (0.6, 0.34, 0.96, 1.0)
GLASS = (0.78, 0.9, 1.0, 1.0)
EYE_W = (0.98, 0.97, 1.0)
IRIS = (0.5, 0.22, 0.86)
PUPIL = (0.03, 0.02, 0.05)
MOUTH = (0.03, 0.02, 0.04)
TOOTH = (0.96, 0.95, 0.92)

BONES = {
    "root": ((0, 0, 0), (0, 0.15, 0), None),
    "pelvis": ((0, 0.14, 0.24), (0, -0.04, 0.27), "root"),
    "chest": ((0, -0.04, 0.27), (0, -0.2, 0.29), "pelvis"),
    "head": ((0, -0.22, 0.3), (0, -0.5, 0.34), "chest"),
    "crest.L": ((0.17, -0.32, 0.44), (0.3, -0.2, 0.54), "head"),
    "crest.R": ((-0.17, -0.32, 0.44), (-0.3, -0.2, 0.54), "head"),
    "tail1": ((0, 0.14, 0.22), (0, 0.34, 0.2), "pelvis"),
    "tail2": ((0, 0.34, 0.2), (0, 0.52, 0.21), "tail1"),
    "tail3": ((0, 0.52, 0.21), (0, 0.7, 0.27), "tail2"),
    "arm.L": ((0.15, -0.13, 0.2), (0.25, -0.17, 0.03), "chest"),
    "arm.R": ((-0.15, -0.13, 0.2), (-0.25, -0.17, 0.03), "chest"),
    "leg.L": ((0.14, 0.1, 0.2), (0.25, 0.13, 0.03), "pelvis"),
    "leg.R": ((-0.14, 0.1, 0.2), (-0.25, 0.13, 0.03), "pelvis"),
}

kit.reset()
kit.LIFT = True


def split(o, name):
    for x in (o if isinstance(o, list) else [o]):
        x["split"] = name
    return o


def spike(p0, p1, r, col, bone, verts=5, glow=False, r_tip=0.0, smooth=False):
    """Faceted crystal / horn from p0 (base radius r) to p1."""
    a, b = Vector(p0), Vector(p1)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r_tip, depth=d.length)
    o = bpy.context.active_object
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    o.location = (a + b) / 2
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.select_set(False)
    return kit._finish(o, col, bone, glow, smooth)


def mirror(fn):
    """Call fn(s, side) for both sides (s=+1 is his left, +X)."""
    out = []
    for s, side in ((1, "L"), (-1, "R")):
        r = fn(s, side)
        if isinstance(r, list):
            out += r
        elif r is not None:
            out.append(r)
    return out


# ---------------------------------------------------------------- shared body
HEAD_C = (0, -0.36, 0.36)
head_scale = {"A": (1.25, 1.0, 0.92), "B": (1.38, 0.95, 0.82), "C": (1.3, 0.98, 0.86)}[DIR]
ball(0.2, HEAD_C, OBS, "head", scale=head_scale, seg=24, rings=16)
ball(0.17, (0, -0.4, 0.29), OBS, "head", scale=(head_scale[0] * 1.02, 0.95, 0.7), seg=20, rings=12)  # jaw

body_y = {"A": 1.0, "B": 1.05, "C": 0.92}[DIR]
ball(0.19, (0, -0.12, 0.25), OBS, "chest", scale=(1.08, 1.0, 0.95), seg=20, rings=14)
ball(0.18, (0, 0.06, 0.235), OBS, "pelvis", scale=(1.05, 1.15 * body_y, 0.9), seg=20, rings=14)


def face(calm_smile=True):
    hx = 0.2 * head_scale[0]
    # big eyes, set high and wide on the front of the head
    for s in (1, -1):
        ex = 0.115 * s * (head_scale[0] / 1.25)
        ball(0.078, (ex, -0.49, 0.43), EYE_W, "head", scale=(1.0, 0.75, 1.1), seg=18, rings=12)
        ball(0.05, (ex * 1.02, -0.538, 0.425), IRIS, "head", scale=(1.0, 0.45, 1.15), seg=16, rings=10)
        ball(0.027, (ex * 1.03, -0.556, 0.425), PUPIL, "head", scale=(1.0, 0.4, 1.15))
        ball(0.012, (ex * 1.03 - 0.012 * s, -0.557, 0.442), EYE_W, "head", glow=True)
        ball(0.007, (ex * 1.03 + 0.01 * s, -0.558, 0.41), EYE_W, "head", glow=True)
        # ember blush, fire under the skin
        ball(0.028, (ex * 1.55, -0.49, 0.33), EMBER, "head", scale=(1.3, 0.4, 0.8), glow=True)
        # Obsidian: angry slanted brows
        split(box((0.1, 0.03, 0.026), (ex, -0.525, 0.505), OBS_HI, "head", rot=(0, 18 * s, 0), bevel=0.4), "Obsidian")
        split(box((0.09, 0.012, 0.012), (ex, -0.541, 0.497), PURPLE, "head", rot=(0, 18 * s, 0), bevel=0.3, glow=True), "Obsidian")
    # calm: small closed smile
    pts = []
    for k in range(9):
        t = (k - 4) / 4.0
        x = 0.06 * t
        pts.append((x, -0.549 + 0.012 * t * t, 0.3 + 0.022 * t * t))
    split(tube(pts, 0.008, MOUTH, "head", verts=6), "Calm")
    # obsidian: open snarl with two little fangs
    split(ball(0.05, (0, -0.535, 0.295), MOUTH, "head", scale=(1.6, 0.35, 0.7)), "Obsidian")
    split(ball(0.032, (0, -0.538, 0.283), PURPLE, "head", scale=(1.6, 0.3, 0.5), glow=True), "Obsidian")
    for s in (1, -1):
        split(spike((0.04 * s, -0.548, 0.32), (0.038 * s, -0.552, 0.29), 0.011, TOOTH, "head", verts=6, smooth=True), "Obsidian")


def legs(col_foot=OBS_HI):
    def one(s, side):
        for bone in ("arm." + side, "leg." + side):
            h, t, _ = BONES[bone]
            kit.limb(bone, 0.058, 0.045, OBS, verts=12, rig_bones=BONES)
            kit.joint(bone, 0.07, OBS, rig_bones=BONES)
            fx, fy, fz = t
            ball(0.055, (fx, fy - 0.03, 0.035), OBS, bone, scale=(1.15, 1.3, 0.55))
            for k in (-1, 0, 1):
                ball(0.02, (fx + k * 0.032, fy - 0.085, 0.025), col_foot, bone, scale=(1, 1.3, 0.8))
    mirror(one)


def tail_tube(r0=0.12, r_end=0.04, curl=0.0, extra=None):
    pts = [(0, 0.12, 0.23), (0, 0.3, 0.21), (0, 0.46, 0.21), (0, 0.6, 0.25), (0, 0.7, 0.3 + curl)]
    bones = ["tail1", "tail1", "tail2", "tail3", "tail3"]
    for i in range(len(pts) - 1):
        a, b = Vector(pts[i]), Vector(pts[i + 1])
        r1 = r0 + (r_end - r0) * (i / 4)
        r2 = r0 + (r_end - r0) * ((i + 1) / 4)
        spike(a, b, r1, OBS, bones[i + 1] if i < 3 else "tail3", verts=14, r_tip=r2, smooth=True)
        ball(r2, b, OBS, bones[i + 1] if i < 3 else "tail3", seg=14, rings=9)


# ---------------------------------------------------------------- A: crystal newt
def build_A():
    face()
    legs()
    tail_tube(0.12, 0.06)
    # cool water belly: smooth blue underside
    ball(0.17, (0, -0.02, 0.17), BELLY_W, "pelvis", scale=(1.0, 1.55, 0.55))
    ball(0.15, (0, -0.4, 0.24), BELLY_W, "head", scale=(1.3, 0.85, 0.5))
    # fire cracks along the back, water cracks along the flanks; both feed the crystals
    for s in (1, -1):
        tube([(0.05 * s, -0.2, 0.43), (0.09 * s, -0.12, 0.42), (0.05 * s, -0.04, 0.42), (0.1 * s, 0.06, 0.4), (0.06 * s, 0.16, 0.36)],
             0.011, EMBER, "pelvis", glow=True)
        tube([(0.19 * s, -0.18, 0.24), (0.2 * s, -0.08, 0.27), (0.21 * s, 0.04, 0.23), (0.19 * s, 0.16, 0.24)], 0.009, WATER, "pelvis", glow=True)
    # head crystal fins: front pair water, back pair ember, purple at the root
    def fins(s, side):
        c = "crest." + side
        spike((0.2 * s, -0.4, 0.44), (0.36 * s, -0.36, 0.6), 0.05, CRYS_W, c, verts=4)
        spike((0.21 * s, -0.33, 0.43), (0.4 * s, -0.22, 0.54), 0.055, CRYS_E, c, verts=4)
        ball(0.03, (0.2 * s, -0.37, 0.43), PURPLE, c, glow=True)
        # Obsidian: a third, taller crown crystal per side
        split(spike((0.14 * s, -0.36, 0.5), (0.24 * s, -0.36, 0.76), 0.05, CRYS_P, c, verts=4), "Obsidian")
        split(spike((0.22 * s, -0.27, 0.44), (0.48 * s, -0.12, 0.56), 0.04, CRYS_E, c, verts=4), "Obsidian")
    mirror(fins)
    # back plates: a row of purple crystal plates down the spine
    plates = [(-0.16, 0.44, 0.09, "chest"), (-0.04, 0.44, 0.11, "pelvis"), (0.08, 0.42, 0.1, "pelvis"), (0.2, 0.36, 0.08, "pelvis")]
    for y, z, h, bone in plates:
        spike((0, y, z - 0.03), (0, y + 0.05, z + h), 0.045, CRYS_P, bone, verts=4)
        ball(0.022, (0, y, z - 0.005), PURPLE, bone, glow=True)
        split(spike((0, y + 0.01, z), (0, y + 0.1, z + h * 2.0), 0.04, CRYS_P, bone, verts=4), "Obsidian")
    # tail club: crystal cluster
    tip = Vector((0, 0.72, 0.31))
    for d, col in (((0, 0.08, 0.06), CRYS_P), ((0.05, 0.05, 0.0), CRYS_W), ((-0.05, 0.05, 0.0), CRYS_E), ((0, 0.04, -0.05), CRYS_P)):
        spike(tip, tip + Vector(d) * 1.4, 0.045, col, "tail3", verts=4)
    ball(0.04, tip, PURPLE, "tail3", glow=True)
    split(spike(tip, tip + Vector((0, 0.06, 0.2)), 0.05, CRYS_P, "tail3", verts=4), "Obsidian")
    # Obsidian: energy cracks brighten into lightning along the body
    for s in (1, -1):
        split(tube([(0.12 * s, -0.24, 0.36), (0.2 * s, -0.12, 0.38), (0.15 * s, 0.0, 0.36), (0.22 * s, 0.12, 0.33)], 0.012, PURPLE, "pelvis", glow=True), "Obsidian")


# ---------------------------------------------------------------- B: gill crown
def build_B():
    face()
    legs()
    # thinner tail into a tall paddle fin
    tail_tube(0.11, 0.05)
    # paddle: an upright leaf of a fin with a glowing water rim
    ball(0.16, (0, 0.67, 0.31), WATER, "tail3", scale=(0.1, 1.85, 0.95), glow=True)
    ball(0.16, (0, 0.66, 0.3), OBS, "tail3", scale=(0.17, 1.72, 0.84))
    spike((0, 0.9, 0.31), (0, 1.0, 0.33), 0.05, WATER, "tail3", verts=8, glow=True, smooth=True)
    # purple heart mark on the paddle, both sides
    for s in (1, -1):
        ball(0.035, (0.025 * s, 0.6, 0.32), PURPLE, "tail3", scale=(0.4, 1.2, 1.0), glow=True)
    # water speckles along the flanks (bioluminescent dots)
    for s in (1, -1):
        for k, (y, z) in enumerate([(-0.2, 0.28), (-0.1, 0.32), (0.0, 0.3), (0.1, 0.3), (0.2, 0.26), (0.32, 0.24)]):
            ball(0.016 - k * 0.001, (0.19 * s - (k > 3) * 0.05 * s, y, z), WATER, "pelvis", glow=True)
    # chest heart: where the gills' fire and the body's water meet
    ball(0.05, (0, -0.24, 0.18), PURPLE, "chest", scale=(1.2, 0.6, 0.9), glow=True)
    # dorsal fin: soft obsidian ridge with a glowing ember edge, neck to tail
    pts = [(0, -0.26, 0.5), (0, -0.14, 0.47), (0, 0.0, 0.45), (0, 0.16, 0.4), (0, 0.32, 0.34), (0, 0.46, 0.32)]
    bones = ["chest", "chest", "pelvis", "pelvis", "tail1", "tail2"]
    for (x, y, z), b in zip(pts, bones):
        ball(0.06, (0, y, z - 0.04), OBS_HI, b, scale=(0.25, 1.4, 1.0))
    tube(pts, 0.012, EMBER, "pelvis", glow=True)
    for (x, y, z), b in zip(pts[:-1], bones):
        split(spike((0, y, z - 0.02), (0, y + 0.05, z + 0.13), 0.025, CRYS_P, b, verts=4), "Obsidian")
    # external gills: three water stalks per side, each ending in an ember flame
    def gills(s, side):
        c = "crest." + side
        stalks = [((0.23, -0.4, 0.42), (0.33, -0.34, 0.55), (0.37, -0.25, 0.64)),
                  ((0.26, -0.36, 0.38), (0.4, -0.3, 0.45), (0.47, -0.2, 0.5)),
                  ((0.25, -0.34, 0.33), (0.38, -0.28, 0.32), (0.45, -0.18, 0.34))]
        for k, (a, b, t) in enumerate(stalks):
            a = (a[0] * s, a[1], a[2]); b = (b[0] * s, b[1], b[2]); t = (t[0] * s, t[1], t[2])
            r0 = 0.034 - k * 0.003
            spike(a, b, r0, BELLY_W, c, verts=10, r_tip=r0 * 0.72, smooth=True)
            ball(r0 * 0.72, b, BELLY_W, c)
            spike(b, t, r0 * 0.72, BELLY_W, c, verts=10, r_tip=r0 * 0.5, smooth=True)
            ball(r0, a, BELLY_W, c)
            # flame tip: a teardrop flicking back off the stalk, hot core inside
            dv = (Vector(t) - Vector(b)).normalized()
            up = Vector((0, 0.35, 0.6)).normalized()
            fd = (dv + up * 0.6).normalized()
            ball(0.04, Vector(t) + fd * 0.01, EMBER, c, glow=True)
            spike(Vector(t) + fd * 0.015, Vector(t) + fd * 0.13, 0.038, EMBER, c, verts=12, glow=True, smooth=True)
            ball(0.022, Vector(t) + fd * 0.02, EMBER_HOT, c, glow=True)
            # Obsidian: flames flare big and purple-hot
            split(spike(Vector(t), Vector(t) + dv * 0.24 + Vector((0, 0.02, 0.06)), 0.055, PURPLE, c, verts=10, glow=True, smooth=True), "Obsidian")
        split(spike((0.21 * s, -0.36, 0.5), (0.3 * s, -0.3, 0.74), 0.03, CRYS_E, c, verts=4), "Obsidian")
    mirror(gills)


# ---------------------------------------------------------------- C: heart vessel
def build_C():
    face()
    legs()
    # long tail ending in a curl, purple drop at the tip
    pts = [(0, 0.12, 0.23), (0, 0.3, 0.2), (0, 0.46, 0.18), (0, 0.6, 0.2), (0, 0.7, 0.28), (0, 0.72, 0.38), (0, 0.66, 0.43), (0, 0.61, 0.38)]
    bones = ["tail1", "tail1", "tail2", "tail2", "tail3", "tail3", "tail3", "tail3"]
    for i in range(len(pts) - 1):
        r1 = 0.12 - i * 0.013
        r2 = 0.12 - (i + 1) * 0.013
        spike(pts[i], pts[i + 1], r1, OBS, bones[i + 1], verts=14, r_tip=r2, smooth=True)
        ball(r2, pts[i + 1], OBS, bones[i + 1], seg=12, rings=8)
    ball(0.04, (0, 0.62, 0.36), PURPLE, "tail3", glow=True)
    # broad obsidian brow ridge (a visor over the eyes)
    for s in (1, -1):
        ball(0.07, (0.1 * s, -0.45, 0.5), OBS_HI, "head", scale=(1.3, 0.8, 0.45), rot=(0, -12 * s, 0))
    # cheek vents: little volcanic pores that glow ember
    for s in (1, -1):
        for k, (y, z) in enumerate([(-0.42, 0.31), (-0.36, 0.29), (-0.39, 0.25)]):
            cyl(0.022, 0.03, (0.235 * s, y, z), OBS_HI, "head", rot=(0, 90, 0))
            cyl(0.013, 0.032, (0.24 * s, y, z), EMBER, "head", rot=(0, 90, 0), glow=True)
            split(spike((0.25 * s, y, z), (0.38 * s, y + 0.06, z + 0.07), 0.025, EMBER_HOT, "head", verts=8, glow=True, smooth=True), "Obsidian")
    # throat sac: water
    ball(0.075, (0, -0.47, 0.215), WATER, "head", scale=(1.25, 0.9, 0.75), glow=True)
    ball(0.08, (0, -0.45, 0.225), BELLY_W, "head", scale=(1.3, 0.95, 0.7))
    split(ball(0.11, (0, -0.48, 0.2), WATER, "head", scale=(1.3, 0.9, 0.75), glow=True), "Obsidian")
    # the heart vessel: an open crystal ribcage on his back over a pool where
    # an ember blob and a water blob swirl together into purple
    torus(0.12, 0.03, (0, -0.04, 0.42), OBS_HI, "pelvis", scale=(1.0, 1.3, 1.0))    # rim
    ball(0.12, (0, -0.04, 0.43), PURPLE, "pelvis", scale=(1.0, 1.3, 0.42), glow=True)
    ball(0.07, (0.045, -0.1, 0.46), EMBER, "pelvis", scale=(1.0, 1.1, 0.5), glow=True)
    ball(0.065, (-0.045, 0.03, 0.46), WATER, "pelvis", scale=(1.0, 1.1, 0.5), glow=True)
    ball(0.025, (0.03, -0.11, 0.485), EMBER_HOT, "pelvis", glow=True)
    # two crystal shards growing from the crater rim: one ember, one water
    spike((0.1, -0.13, 0.43), (0.16, -0.17, 0.55), 0.035, CRYS_E, "pelvis", verts=4)
    spike((-0.1, 0.06, 0.43), (-0.16, 0.1, 0.56), 0.035, CRYS_W, "pelvis", verts=4)
    # Obsidian: the pool erupts into a fire/water spire
    split(spike((0, -0.04, 0.47), (0, -0.02, 0.8), 0.07, PURPLE, "pelvis", verts=8, glow=True, smooth=True), "Obsidian")
    split(spike((0.05, -0.1, 0.47), (0.12, -0.12, 0.7), 0.04, EMBER_HOT, "pelvis", verts=8, glow=True, smooth=True), "Obsidian")
    split(spike((-0.05, 0.03, 0.47), (-0.12, 0.06, 0.7), 0.04, WATER, "pelvis", verts=8, glow=True, smooth=True), "Obsidian")
    for y in (-0.15, 0.11):
        for s in (1, -1):
            split(spike((0.08 * s, y, 0.52), (0.16 * s, y + 0.04, 0.66), 0.02, GLASS, "pelvis", verts=4), "Obsidian")


{"A": build_A, "B": build_B, "C": build_C}[DIR]()
rig = kit.skeleton("GuppyRig", BONES)
kit.bind(rig, "Body")
kit.export(OUT)
print("EXPORTED", OUT)
