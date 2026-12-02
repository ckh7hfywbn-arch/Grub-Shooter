"""Ryder redesign directions (Dec 2026). Run: python3 ryder_design.py 1|2|3 OUT.glb

Ryder: goofy, wise woods hermit who is secretly a genius. Every direction keeps
his woven blanket (reworked, no more lampshade poncho), his glowing tea, his
sleepy old Grub, and adds a hand-built lab backpack rig as his signature.

  1  Field Professor  long canvas field coat, woven serape slung across the
                      chest, brass tea-still pack with a folding lamp arm
  2  Tinker Hermit    short hooded woven mantle, leather tinker's apron, tall
                      A-frame pack with a copper kettle-still and lantern
  3  Trail Sage       hip chore jacket, big woven wrap scarf, round brass
                      pod pack with portholes, dish antenna and claw arm
"""
import sys
import os
import math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
import ryder_kit as rk
from kit import box, cyl, torus, tube, limb, joint
from kit import ball as _ball


def ball(r, loc, col, bone, scale=(1, 1, 1), rot=(0, 0, 0), seg=None, rings=None, glow=False):
    # fewer segments on small spheres: same look, lighter mesh
    big = r * max(scale)
    if seg is None:
        seg, rings = (8, 6) if big < 0.02 else (12, 8) if big < 0.06 else (16, 10)
    return _ball(r, loc, col, bone, scale=scale, rot=rot, seg=seg, rings=rings, glow=glow)
from ryder_kit import skin, sheet, sculpt, torso_w, weave
from mathutils import Vector, Matrix, Euler

D = sys.argv[1] if len(sys.argv) > 1 else "4"
OUT = sys.argv[2] if len(sys.argv) > 2 else "/tmp/ryder_d%s.glb" % D
FINAL = globals().get("RYDER_FINAL", False)

kit.reset()
kit.LIFT = True

# ---------------------------------------------------------------- palette
SKIN = (0.8, 0.55, 0.4)
SKIN_SH = (0.7, 0.45, 0.34)
NOSE = (0.84, 0.52, 0.41)
CHEEK = (0.84, 0.52, 0.42)
HAIR = (0.84, 0.84, 0.88)
HAIR_SH = (0.7, 0.7, 0.78)
EYE_W = (0.98, 0.97, 0.95)
IRIS = (0.18, 0.55, 0.55)
PUPIL = (0.03, 0.02, 0.03)
MOUTH = (0.16, 0.06, 0.06)
LIP = (0.66, 0.4, 0.34)
TEETH = (0.97, 0.95, 0.9)
BRASS = (0.9, 0.66, 0.28, 1.0)
BRASS_DK = (0.62, 0.42, 0.18, 1.0)
COPPER = (0.86, 0.46, 0.28, 1.0)
STEEL = (0.62, 0.64, 0.7, 1.0)
GLASS = (0.75, 0.95, 0.95, 0.25)
LEATHER = (0.5, 0.31, 0.17)
LEATHER_DK = (0.3, 0.18, 0.11)
SOLE = (0.2, 0.16, 0.14)
WOOL = (0.93, 0.88, 0.78)
TEAL_GLOW = (0.3, 1.0, 0.85)
TEA = (0.45, 1.0, 0.6)
# woven blanket
W_BASE = (0.96, 0.56, 0.18)
W_EDGE = (0.12, 0.56, 0.58)
W_ZIG = (0.78, 0.2, 0.18)
W_DOT = (1.0, 0.85, 0.35)
WEAVE = weave(W_BASE, W_EDGE, W_ZIG, W_DOT, n=14)
H = "head"


def cone(p0, p1, r, col, bone, verts=8, glow=False, r_tip=0.0):
    import bpy
    a, b = Vector(p0), Vector(p1)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r_tip, depth=d.length)
    o = bpy.context.active_object
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    o.location = (a + b) / 2
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.select_set(False)
    return kit._finish(o, col, bone, glow, True)


def mirror(fn):
    for s, side in ((1, "L"), (-1, "R")):
        fn(s, side)


def place(fn, loc, bone, rot=(0, 0, 0), s=1.0):
    """Build parts around the origin with fn(), then move them to loc on bone."""
    n0 = len(kit._parts)
    fn()
    m = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Scale(s, 4)
    made = kit._parts[n0:]
    for o in made:
        o.data.transform(m)
        o.vertex_groups.clear()
        vg = o.vertex_groups.new(name=bone)
        vg.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    return made


# ================================================================ HEAD
def head():
    # skull, jaw, cheeks, big friendly nose and ears fused into one sculpt
    skin([
        ball(0.152, (0, 0.025, 1.83), SKIN, H, scale=(0.96, 1.0, 1.04), seg=24, rings=16),
        ball(0.125, (0, -0.035, 1.735), SKIN, H, scale=(1.12, 0.95, 0.85), seg=20, rings=14),
        ball(0.048, (0, -0.178, 1.772), NOSE, H, scale=(1.05, 0.92, 1.0)),            # big bulb nose
        ball(0.024, (0, -0.152, 1.82), SKIN, H, scale=(0.9, 1.0, 1.5)),              # bridge
        ball(0.046, (0.152, 0.015, 1.795), SKIN, H, scale=(0.42, 0.95, 1.35)),       # ears
        ball(0.046, (-0.152, 0.015, 1.795), SKIN, H, scale=(0.42, 0.95, 1.35)),
    ], "head")
    cyl(0.072, 0.14, (0, 0.01, 1.62), SKIN, "neck")

    # eyes: big and readable, warm half lids, single glint
    def eye(s, side):
        ex = 0.06 * s
        ball(0.033, (ex, -0.135, 1.822), EYE_W, H, scale=(1.0, 0.62, 0.96))
        ball(0.021, (ex, -0.152, 1.82), IRIS, H, scale=(1.0, 0.5, 1.05))
        ball(0.011, (ex, -0.162, 1.82), PUPIL, H, scale=(1.0, 0.5, 1.0))
        ball(0.0055, (ex - 0.008 * s, -0.166, 1.83), EYE_W, H, glow=True)
        # upper lid (skin) sits low over the top of the eye: amused, knowing
        ball(0.036, (ex, -0.13, 1.838), SKIN, H, scale=(1.12, 0.66, 0.5), rot=(-8, 0, 6 * s))
        ball(0.032, (0.085 * s, -0.128, 1.77), CHEEK, H, scale=(1.1, 0.35, 0.75))
        # soft lower lid
        ball(0.03, (ex, -0.14, 1.802), SKIN, H, scale=(1.1, 0.55, 0.35))
    mirror(eye)

    # bushy brows that can act (their own pieces), up-tufted at the outer end
    def brow(s, side):
        pts = [(0.022, -0.158, 1.872, 0.016), (0.05, -0.16, 1.88, 0.02), (0.08, -0.153, 1.89, 0.022),
               (0.108, -0.14, 1.9, 0.02), (0.13, -0.122, 1.912, 0.016)]
        for x, y, z, r in pts:
            ball(r, (x * s, y, z), HAIR, H, scale=(1.3, 0.8, 0.9))
        cone((0.12 * s, -0.128, 1.905), (0.17 * s, -0.11, 1.945), 0.02, HAIR, H)
        cone((0.03 * s, -0.16, 1.874), (0.005 * s, -0.162, 1.89), 0.014, HAIR, H)
        skin(kit._parts[-7:], "brow" + side)
    mirror(brow)

    # wild white hair swept back from a bald crown: thinker's mane
    locks = [((0.13, 0.0, 1.86), (0.25, 0.08, 1.95), 0.055), ((0.145, 0.05, 1.8), (0.27, 0.14, 1.8), 0.06),
             ((0.12, 0.1, 1.87), (0.2, 0.24, 1.93), 0.055), ((0.1, 0.12, 1.75), (0.17, 0.24, 1.68), 0.055),
             ((0.05, 0.14, 1.86), (0.08, 0.28, 1.88), 0.055), ((0.04, 0.14, 1.74), (0.06, 0.26, 1.66), 0.05),
             ((0.14, -0.03, 1.79), (0.2, 0.02, 1.72), 0.04)]
    hp = []
    # the hair's base mass fuses with the skull (one smooth surface, clean hairline)
    skin(ball(0.152, (0, 0.07, 1.79), HAIR, H, scale=(1.08, 0.86, 0.95), seg=24, rings=16), "head")
    for (a, b, r) in locks:
        for s in (1, -1):
            hp.append(cone((a[0] * s, a[1], a[2]), (b[0] * s, b[1], b[2]), r, HAIR, H))
    hp.append(cone((0, 0.14, 1.8), (0, 0.3, 1.8), 0.06, HAIR, H))
    skin(hp, "hair")
    # side whiskers bridge the hair into the beard
    sw = []
    for s in (1, -1):
        sw.append(ball(0.05, (0.135 * s, -0.04, 1.74), HAIR, H, scale=(0.7, 1.0, 1.3)))
    skin(sw, "beard")

    # big handlebar mustache, curled ends
    ms = []
    for s in (1, -1):
        for (x, y, z, r) in [(0.0, -0.19, 1.738, 0.034), (0.045, -0.188, 1.728, 0.034), (0.085, -0.172, 1.722, 0.03),
                             (0.118, -0.15, 1.733, 0.024), (0.138, -0.13, 1.758, 0.018), (0.142, -0.12, 1.784, 0.013),
                             (0.13, -0.122, 1.8, 0.009)]:
            ms.append(ball(r, (x * s, y, z), HAIR, H, scale=(1.25, 0.85, 0.85)))
    skin(ms, "stache")
    # grin
    tube([(-0.03, -0.188, 1.708), (-0.01, -0.195, 1.703), (0.01, -0.195, 1.703), (0.03, -0.188, 1.708)], 0.0055, MOUTH, H, verts=6)

    # full beard: rounded spade with three big locks
    bd = [ball(0.13, (0, -0.075, 1.63), HAIR, H, scale=(1.12, 0.78, 1.0), seg=20, rings=14),
          ball(0.08, (0.1, -0.05, 1.67), HAIR, H), ball(0.08, (-0.1, -0.05, 1.67), HAIR, H),
          cone((0, -0.13, 1.6), (0, -0.115, 1.37), 0.085, HAIR, H, verts=10),
          cone((0.07, -0.115, 1.61), (0.095, -0.1, 1.41), 0.065, HAIR_SH, H, verts=10),
          cone((-0.07, -0.115, 1.61), (-0.095, -0.1, 1.41), 0.065, HAIR_SH, H, verts=10),
          cone((0.125, -0.06, 1.64), (0.16, -0.05, 1.5), 0.05, HAIR, H),
          cone((-0.125, -0.06, 1.64), (-0.16, -0.05, 1.5), 0.05, HAIR, H)]
    skin(bd, "beard")


def goggles(glow_col=TEAL_GLOW):
    n0 = len(kit._parts)
    _goggles(glow_col)
    for o in kit._parts[n0:]:
        o["split"] = "Hair"


def _goggles(glow_col):
    # brass inventor's goggles pushed up on the forehead, plus a flip-down loupe
    torus(0.158, 0.013, (0, 0.03, 1.9), LEATHER_DK, H, rot=(-14, 0, 0), scale=(1.0, 1.04, 1))
    for s in (1, -1):
        x = 0.062 * s
        cyl(0.044, 0.042, (x, -0.125, 1.95), BRASS, H, rot=(-62, 0, 0), verts=16)
        torus(0.044, 0.008, (x, -0.143, 1.958), BRASS_DK, H, rot=(-62, 0, 0))
        cyl(0.036, 0.012, (x, -0.15, 1.964), glow_col, H, rot=(-62, 0, 0), glow=True, verts=16)
    box((0.03, 0.02, 0.016), (0, -0.142, 1.956), BRASS_DK, H, rot=(-62, 0, 0), bevel=0.3)
    # jeweler's loupe on a hinge over the right lens
    cyl(0.006, 0.05, (-0.105, -0.13, 1.985), BRASS_DK, H, rot=(0, 90, 0))
    cyl(0.025, 0.03, (-0.115, -0.155, 1.975), BRASS, H, rot=(-30, 0, 0), verts=14)
    cyl(0.019, 0.006, (-0.115, -0.17, 1.984), glow_col, H, rot=(-30, 0, 0), glow=True, verts=14)


# ================================================================ HANDS
def hand(s, side, glove, cuff, fingerless=False, grip=False):
    """Chunky sculpted hand. Left hangs relaxed; with grip the fingers wrap a mug."""
    b = "hand." + side
    x0 = 0.53 * s
    parts = [box((0.05, 0.095, 0.1), (x0, -0.025, 0.865), glove, b, bevel=0.45),
             ball(0.03, (x0 - 0.006 * s, -0.07, 0.885), glove, b)]                     # thumb pad
    fx = [-0.058, -0.03, -0.002, 0.024]
    for i, fy in enumerate(fx):
        ln = [0.0, 0.004, 0.0, -0.008][i]
        tip = SKIN if fingerless else glove
        if grip:
            pts = [(x0, fy - 0.02, 0.815), (x0 - 0.01 * s, fy - 0.03, 0.78 + ln), (x0 - 0.04 * s, fy - 0.035, 0.77 + ln), (x0 - 0.065 * s, fy - 0.025, 0.785 + ln)]
        else:
            pts = [(x0, fy, 0.815), (x0 - 0.004 * s, fy, 0.77 + ln), (x0 - 0.02 * s, fy - 0.004, 0.745 + ln), (x0 - 0.038 * s, fy - 0.006, 0.748 + ln)]
        seg = tube(pts[:2], 0.0175, glove, b, verts=8)
        seg += tube(pts[1:], 0.0165, tip, b, verts=8)
        parts += seg
    parts += tube([(x0 - 0.01 * s, -0.07, 0.885), (x0 - 0.03 * s, -0.095, 0.85), (x0 - 0.045 * s, -0.095, 0.83)], 0.018, glove, b, verts=8)
    skin(parts, "hand" + side)
    # cuff and a brass rivet strap across the back of the hand
    torus(0.05, 0.016, (0.525 * s, -0.022, 0.925), cuff, b, scale=(0.9, 1.05, 1))
    box((0.012, 0.08, 0.02), (x0 + 0.026 * s, -0.025, 0.88), LEATHER_DK, b, bevel=0.3)
    for y in (-0.055, 0.005):
        ball(0.007, (x0 + 0.032 * s, y, 0.88), BRASS, b)


def mug():
    # dented enamel camp mug of glowing tea, held in the right hand
    def fn():
        cyl(0.048, 0.11, (0, 0, 0), (0.25, 0.6, 0.62), "root", verts=18)
        torus(0.048, 0.006, (0, 0, 0.055), (0.92, 0.92, 0.95), "root", seg=20)
        cyl(0.042, 0.006, (0, 0, 0.05), TEA, "root", glow=True, verts=18)
        torus(0.026, 0.008, (0.0, 0.052, 0.0), (0.25, 0.6, 0.62), "root", rot=(0, 90, 0))
        for k in range(2):
            tube([(-0.012 + k * 0.024, 0, 0.065), (0.008 + k * 0.012, 0, 0.11), (-0.01 + k * 0.024, 0, 0.15)], 0.005, (0.7, 1.0, 0.85), "root", verts=5, glow=True)
    place(fn, (-0.5, -0.07, 0.79), "hand.R")


# ================================================================ BODY BASE
def torso(shirt, shirt_dk, shoulder=None):
    # round, comfy belly; broad shoulders so the arms connect
    box((0.54, 0.32, 0.34), (0, 0.0, 1.39), shirt, "chest", bevel=0.5)
    ball(0.27, (0, -0.04, 1.17), shirt, "spine", scale=(1.0, 0.95, 0.86))
    box((0.44, 0.3, 0.16), (0, 0.0, 0.97), shirt_dk, "hips", bevel=0.4)
    mirror(lambda s, side: ball(0.115, (0.29 * s, 0.0, 1.5), shoulder or shirt, "chest", scale=(1.0, 1.0, 0.85)))


def straps(col=LEATHER_DK, r=0.022):
    # pack straps ride on top of the outer layer, over the shoulder and under the arm
    mirror(lambda s, side: tube([(0.11 * s, 0.2, 1.6), (0.16 * s, -0.03, 1.66), (0.21 * s, -0.235, 1.46),
                                 (0.26 * s, -0.215, 1.22), (0.3 * s, -0.02, 1.13), (0.2 * s, 0.2, 1.12)], r, col, "chest"))


def sleeves(col, col_dk, rolled=True, patch=None):
    def f(s, side):
        joint("upper_arm." + side, 0.112, col)
        limb("upper_arm." + side, 0.1, 0.088, col)
        if rolled:
            torus(0.082, 0.028, (0.462 * s, 0.0, 1.2), col_dk, "upper_arm." + side)
            joint("forearm." + side, 0.066, SKIN)
            limb("forearm." + side, 0.066, 0.056, SKIN)
        else:
            joint("forearm." + side, 0.085, col)
            limb("forearm." + side, 0.084, 0.078, col)
            torus(0.078, 0.022, (0.515 * s, -0.018, 0.97), col_dk, "forearm." + side)
        if patch:
            box((0.03, 0.09, 0.1), (0.47 * s + 0.035 * s, 0.0, 1.19), patch, "upper_arm." + side, bevel=0.4)
    mirror(f)


def pants(col, col_dk, patch=None):
    def f(s, side):
        joint("thigh." + side, 0.135, col)
        limb("thigh." + side, 0.13, 0.11, col)
        joint("shin." + side, 0.108, col)
        limb("shin." + side, 0.1, 0.11, col)
        torus(0.1, 0.022, (0.16 * s, 0.012, 0.26), col_dk, "shin." + side)           # rolled cuff
        box((0.05, 0.11, 0.15), (0.255 * s, -0.01, 0.7), col_dk, "thigh." + side, bevel=0.35)   # cargo pocket
        if patch and s > 0:
            box((0.12, 0.03, 0.12), (0.16, -0.1, 0.48), patch, "shin.L", rot=(-4, 0, 8), bevel=0.35)
    mirror(f)


def socks_sandals(sock=WOOL, strap=LEATHER):
    def f(s, side):
        sh, ft = "shin." + side, "foot." + side
        x = 0.16 * s
        cyl(0.074, 0.18, (x, 0.012, 0.16), sock, sh, r2=0.08)
        for k in range(4):
            torus(0.078, 0.008, (x, 0.012, 0.1 + k * 0.04), (0.82, 0.76, 0.66), sh)
        ball(0.078, (x, -0.06, 0.065), sock, ft, scale=(1.0, 1.65, 0.8))
        # chunky trail sandal: two-layer sole, toe strap, cross straps, heel strap, buckle
        box((0.16, 0.31, 0.04), (x, -0.06, 0.02), SOLE, ft, bevel=0.45)
        box((0.15, 0.3, 0.025), (x, -0.06, 0.045), (0.72, 0.52, 0.3), ft, bevel=0.45)
        box((0.17, 0.05, 0.05), (x, -0.16, 0.08), strap, ft, bevel=0.45)
        box((0.17, 0.05, 0.06), (x, -0.06, 0.1), strap, ft, rot=(28, 0, 0), bevel=0.45)
        torus(0.08, 0.016, (x, 0.04, 0.1), strap, ft, scale=(1, 0.8, 1), rot=(-15, 0, 0))
        box((0.03, 0.012, 0.03), (x + 0.085 * s, -0.06, 0.1), BRASS, ft, bevel=0.3)
    mirror(f)


def belt(col=LEATHER, buckle=BRASS, z=1.0):
    torus(0.245, 0.03, (0, -0.02, z), col, "hips", scale=(1.03, 0.82, 1))
    box((0.075, 0.03, 0.06), (0, -0.225, z), buckle, "hips", bevel=0.3)
    box((0.04, 0.032, 0.035), (0, -0.226, z), col, "hips", bevel=0.3)


# ================================================================ HIS OLD GRUB
G_BODY = (0.56, 0.74, 0.34)
G_BELLY = (0.95, 0.84, 0.52)
G_MOSS = (0.22, 0.5, 0.26)
G_WHISK = (0.85, 0.62, 0.3)
G_CAP = (0.25, 0.7, 0.7)
G_CAP2 = (0.98, 0.78, 0.3)


def old_grub():
    b = "root"
    body = [ball(0.075, (0, 0, 0.06), G_BODY, b, scale=(1.0, 1.25, 0.85)),
            ball(0.06, (0, 0.085, 0.045), G_BODY, b, scale=(0.9, 1.1, 0.75)),
            ball(0.035, (0, 0.15, 0.03), G_BODY, b, scale=(0.8, 1.2, 0.7)),
            ball(0.068, (0, -0.005, 0.035), G_BELLY, b, scale=(0.95, 1.2, 0.55)),
            ball(0.062, (0, -0.085, 0.085), G_BODY, b, scale=(1.05, 0.95, 0.9))]
    for k, (x, y) in enumerate([(0.03, 0.0), (-0.025, 0.05), (0.01, 0.1)]):
        body.append(ball(0.03, (x, y, 0.125 - k * 0.012), G_MOSS, b, scale=(1.2, 1, 0.5)))
    skin(body, "grub")
    for s in (1, -1):
        tube([(0.038 * s, -0.135, 0.1), (0.025 * s, -0.142, 0.094), (0.012 * s, -0.138, 0.1)], 0.0045, PUPIL, b, verts=5)
        ball(0.012, (0.042 * s, -0.128, 0.075), CHEEK, b, scale=(1, 0.5, 0.7))
        tube([(0.018 * s, -0.142, 0.075), (0.045 * s, -0.165, 0.065), (0.06 * s, -0.16, 0.035)], 0.0065, G_WHISK, b, verts=6)
    cyl(0.05, 0.05, (0, -0.075, 0.14), G_CAP, b, r2=0.02)
    torus(0.048, 0.012, (0, -0.075, 0.12), G_CAP2, b)
    torus(0.034, 0.008, (0, -0.075, 0.15), G_CAP2, b)
    ball(0.02, (0, -0.075, 0.175), G_CAP2, b)


# ================================================================ SHARED PIECES
def coat(col, col_dk, z_top=1.56, z_hem=0.5, gap_top=0.45, gap_hem=0.75, flare=0.07, nu=72, nv=16, pattern=None, thick=0.018):
    """Open-front coat shell around the torso, weighted to chest/spine/hips."""
    def prof(z):
        # torso radii by height (outside the shirt), front sits a bit forward at the belly
        pts = [(1.58, 0.21, 0.15, 0.0), (1.48, 0.29, 0.19, 0.0), (1.34, 0.3, 0.21, -0.01), (1.18, 0.3, 0.25, -0.04),
               (1.02, 0.28, 0.22, -0.03), (0.9, 0.29, 0.21, -0.02), (0.5, 0.29 + flare, 0.22 + flare * 0.8, -0.02)]
        for i in range(len(pts) - 1):
            z0, rx0, ry0, c0 = pts[i]
            z1, rx1, ry1, c1 = pts[i + 1]
            if z <= z0 and z >= z1:
                t = (z0 - z) / (z0 - z1)
                return rx0 + (rx1 - rx0) * t, ry0 + (ry1 - ry0) * t, c0 + (c1 - c0) * t
        return pts[-1][1], pts[-1][2], pts[-1][3]

    def fn(u, v):
        z = z_top + (z_hem - z_top) * v
        g = gap_top + (gap_hem - gap_top) * v
        th = g + (2 * math.pi - 2 * g) * u
        rx, ry, cy = prof(z)
        return (rx * math.sin(th), cy - ry * math.cos(th), z)
    return sheet(fn, nu, nv, pattern or (lambda u, v: col), torso_w, thick=thick, name="coat")


def pod_pack(nest=True):
    # --- round brass pod pack: portholes onto the brew, dish antenna, claw arm
    P = "pack"
    ball(0.25, (0, 0.33, 1.32), (0.84, 0.6, 0.27), P, scale=(1.0, 0.85, 1.1), seg=24, rings=16)   # brushed (matte) brass shell
    torus(0.25, 0.018, (0, 0.33, 1.32), BRASS_DK, P, rot=(90, 0, 90), scale=(1.1, 1, 0.85), seg=24)
    for (x, z) in [(0.1, 1.42), (-0.1, 1.42), (0.0, 1.22)]:
        cyl(0.06, 0.06, (x, 0.53, z), BRASS_DK, P, rot=(90, 0, 0), verts=16)
        cyl(0.048, 0.01, (x, 0.56, z), TEA, P, rot=(90, 0, 0), glow=True, verts=16)
        for k in range(6):
            a = k * math.pi / 3
            ball(0.007, (x + 0.06 * math.cos(a), 0.565, z + 0.06 * math.sin(a)), BRASS, P)
    # dish antenna on top
    cyl(0.01, 0.2, (0.08, 0.33, 1.66), STEEL, P)
    cyl(0.1, 0.03, (0.1, 0.33, 1.78), STEEL, P, r2=0.02, rot=(20, 0, 30), verts=18)
    ball(0.015, (0.1, 0.33, 1.79), (1.0, 0.4, 0.35), P, glow=True)
    # claw arm folded over the left shoulder
    cyl(0.035, 0.07, (0.22, 0.25, 1.52), BRASS_DK, P, rot=(0, 90, 0))
    tube([(0.24, 0.25, 1.52), (0.28, 0.1, 1.75), (0.27, -0.08, 1.72)], 0.018, BRASS, P)
    ball(0.03, (0.28, 0.1, 1.75), BRASS_DK, P)
    for k in range(3):
        a = k * 2 * math.pi / 3
        tube([(0.27, -0.08, 1.72), (0.27 + 0.03 * math.cos(a), -0.13, 1.72 + 0.03 * math.sin(a)), (0.27 + 0.01 * math.cos(a), -0.16, 1.72 + 0.01 * math.sin(a))], 0.008, STEEL, P)
    # little nest on top of the pod where his Grub naps
    if nest:
        torus(0.09, 0.03, (-0.08, 0.32, 1.6), (0.5, 0.4, 0.25), P, scale=(1, 1, 0.6))
        place(old_grub, (-0.08, 0.32, 1.6), "grub" if FINAL else P, rot=(0, 0, 60), s=0.9)
    else:
        cyl(0.07, 0.03, (-0.08, 0.32, 1.6), BRASS_DK, P, verts=16)          # vent cap


# ================================================================ DIRECTION 1: FIELD PROFESSOR
def field_professor(pack="still"):
    KHAKI = (0.62, 0.47, 0.29)
    KHAKI_DK = (0.44, 0.32, 0.19)
    SHIRT = (0.36, 0.5, 0.58)
    PANTS = (0.34, 0.4, 0.27)
    PANTS_DK = (0.25, 0.3, 0.2)
    head()
    goggles()
    torso(SHIRT, (0.26, 0.38, 0.44), KHAKI)
    # henley buttons
    for z in (1.5, 1.44, 1.38):
        ball(0.011, (0, -0.172 if z > 1.4 else -0.2, z), (0.92, 0.88, 0.8), "chest")
    # knee-length canvas field coat, open front
    def coat_col(u, v):
        if u < 0.025 or u > 0.975 or v > 0.95:
            return KHAKI_DK                                   # stitched trim along the opening and hem
        t = max(v - 0.55, 0.0) / 0.45 * 0.18                  # a little trail grime toward the hem
        return tuple(KHAKI[i] * (1 - t) + (0.36, 0.3, 0.22)[i] * t for i in range(3))
    coat(KHAKI, KHAKI_DK, gap_top=0.5, gap_hem=0.85, pattern=coat_col)
    # soft rolled collar
    torus(0.15, 0.04, (0, 0.025, 1.565), KHAKI_DK, "chest", scale=(1.2, 1.12, 0.9), rot=(-8, 0, 0))
    # big chest pockets with flaps, a pencil and a thermometer
    for s in (1, -1):
        box((0.11, 0.035, 0.12), (0.17 * s, -0.215, 1.33), KHAKI, "chest", bevel=0.35)
        box((0.115, 0.04, 0.035), (0.17 * s, -0.22, 1.39), KHAKI_DK, "chest", bevel=0.35)
    cyl(0.007, 0.1, (0.15, -0.222, 1.42), (1, 0.85, 0.3), "chest")
    cyl(0.007, 0.11, (0.19, -0.222, 1.42), STEEL, "chest")
    # lower patch pockets
    sleeves(KHAKI, KHAKI_DK, rolled=True)
    pants(PANTS, PANTS_DK, patch=W_EDGE)
    socks_sandals()
    belt(z=1.0)
    # tool belt: wrench, vial bandolier with tea samples, a pouch
    box((0.1, 0.06, 0.1), (0.22, -0.13, 0.95), LEATHER, "hips", bevel=0.4)
    box((0.03, 0.012, 0.16), (-0.2, -0.17, 0.9), STEEL, "hips", rot=(0, 15, 0), bevel=0.3)
    for k in range(4):
        cyl(0.013, 0.06, (-0.06 + k * 0.035, -0.235, 1.0), (0.6, 1.0, 0.75) if k % 2 else (0.3, 0.9, 0.9), "hips", glow=True)

    # woven serape: slung from the right shoulder across to the left hip
    def sash(u, v):
        t = u * 2 * math.pi
        # a tilted loop around the torso; width runs along the tilt normal
        c = Vector((0.0, -0.015, 1.27))
        rx, ry = 0.36, 0.27
        p = Vector((rx * math.sin(t), -ry * math.cos(t), 0.0))
        tilt = Matrix.Rotation(math.radians(-34), 3, 'Y')
        w = (v - 0.5) * 0.16
        q = tilt @ (p + Vector((0, 0, w)))
        # push it out over the belly and down onto the shoulder
        if q.z > 0.2:
            q.z -= (q.z - 0.2) * 0.25
        return c + q
    sheet(sash, 170, 8, WEAVE, torso_w, thick=0.02, closed_u=True, name="sash")
    # knotted tail with fringe at the left hip
    ball(0.045, (0.29, -0.15, 1.0), W_ZIG, "hips", scale=(1.15, 0.7, 0.8))

    def tail(u, v):
        return (0.3 + 0.025 * v, -0.17 + (u - 0.5) * (0.15 + 0.03 * v), 0.98 - 0.3 * v)
    sheet(tail, 12, 24, lambda u, v: weave(W_BASE, W_EDGE, W_ZIG, W_DOT, n=6)(v, u), lambda p: torso_w(p), thick=0.016, name="tail")
    for k in range(9):
        y = -0.26 + k * 0.022
        tube([(0.325, y, 0.685), (0.33, y, 0.635)], 0.0065, W_DOT, "hips", verts=5)

    # hands: leather work glove on the left, fingerless on the mug hand
    hand(1, "L", LEATHER, KHAKI_DK)
    if pack == "pod":
        hand(-1, "R", LEATHER_DK, KHAKI_DK, fingerless=True)
    else:
        hand(-1, "R", LEATHER_DK, KHAKI_DK, fingerless=True, grip=True)
        mug()

    if pack == "pod":
        pod_pack(nest=False)
    else:
        # --- lab pack: brass tea-still, glass brew tank, folding lamp arm, antenna
        P = "pack"
        box((0.42, 0.22, 0.5), (0, 0.29, 1.3), LEATHER, P, bevel=0.3)
        box((0.44, 0.06, 0.2), (0, 0.41, 1.14), LEATHER_DK, P, bevel=0.4)                 # pocket
        box((0.08, 0.02, 0.06), (0, 0.44, 1.18), BRASS, P, bevel=0.3)
        for s in (1, -1):
            box((0.03, 0.26, 0.54), (0.21 * s, 0.29, 1.3), BRASS_DK, P, bevel=0.3)         # frame rails
        cyl(0.1, 0.3, (0.09, 0.3, 1.68), GLASS, P, verts=20)                               # glass brew tank
        cyl(0.088, 0.22, (0.09, 0.3, 1.64), TEA, P, verts=20, glow=True)
        for z in (1.53, 1.83):
            torus(0.1, 0.014, (0.09, 0.3, z), BRASS, P, seg=20)
        cyl(0.06, 0.05, (0.09, 0.3, 1.86), BRASS, P, r2=0.03)
        tube([(0.09, 0.3, 1.89), (0.02, 0.3, 1.95), (-0.08, 0.3, 1.9), (-0.12, 0.3, 1.78)], 0.012, COPPER, P)  # still coil
        for k in range(3):
            torus(0.035, 0.01, (-0.12, 0.3, 1.74 - k * 0.04), COPPER, P)
        cyl(0.05, 0.1, (-0.12, 0.3, 1.6), COPPER, P, verts=14)                              # condenser
        # gauge and valves
        cyl(0.04, 0.02, (-0.16, 0.41, 1.45), BRASS, P, rot=(90, 0, 0), verts=16)
        cyl(0.032, 0.005, (-0.16, 0.422, 1.45), (0.95, 0.92, 0.82), P, rot=(90, 0, 0), verts=16)
        box((0.004, 0.003, 0.026), (-0.16, 0.426, 1.455), (0.8, 0.2, 0.15), P, rot=(0, 30, 0), bevel=0)
        # antenna with a blinking bulb
        cyl(0.007, 0.36, (0.18, 0.24, 1.75), STEEL, P)
        ball(0.02, (0.18, 0.24, 1.94), (1.0, 0.4, 0.35), P, glow=True)
        # folding lamp arm over the right shoulder
        cyl(0.03, 0.06, (-0.2, 0.2, 1.56), BRASS_DK, P, rot=(0, 90, 0))
        tube([(-0.2, 0.2, 1.56), (-0.26, 0.05, 1.78)], 0.016, BRASS, P)
        ball(0.024, (-0.26, 0.05, 1.78), BRASS_DK, P)
        tube([(-0.26, 0.05, 1.78), (-0.24, -0.12, 1.78)], 0.014, BRASS, P)
        cyl(0.045, 0.05, (-0.24, -0.15, 1.765), BRASS, P, rot=(-70, 0, 0), r2=0.03, verts=16)
        cyl(0.036, 0.006, (-0.24, -0.172, 1.758), TEAL_GLOW, P, rot=(-70, 0, 0), glow=True, verts=16)
    straps()
    # his old Grub naps across the beard
    if pack != "pod":
        place(old_grub, (0.0, -0.205, 1.44), "grub" if FINAL else H, rot=(15, 0, 78), s=0.85)
    else:
        # his old Grub naps curled on his bald crown, just behind the goggles
        place(old_grub, (0.0, 0.055, 1.962), "grub" if FINAL else H, rot=(-8, 0, 18), s=0.9)


# ================================================================ DIRECTION 2: TINKER HERMIT
def tinker_hermit():
    SHIRT = (0.2, 0.52, 0.56)
    SHIRT_DK = (0.14, 0.38, 0.42)
    APRON = (0.58, 0.36, 0.2)
    APRON_DK = (0.4, 0.24, 0.14)
    PANTS = (0.55, 0.42, 0.62)
    PANTS_DK = (0.42, 0.32, 0.5)
    WOOD = (0.55, 0.38, 0.22)
    head()
    goggles()
    torso(SHIRT, SHIRT_DK)
    sleeves(SHIRT, SHIRT_DK, rolled=True)
    pants(PANTS, PANTS_DK, patch=W_DOT)
    socks_sandals()
    # leather tinker's apron: bib, waist ties, tool pockets
    box((0.34, 0.03, 0.3), (0, -0.21, 1.37), APRON, "chest", rot=(-12, 0, 0), bevel=0.25)
    sheet(lambda u, v: ((u - 0.5) * (0.46 + 0.06 * v), -0.315 - 0.02 * math.sin(u * math.pi) - 0.02 * v, 1.2 - 0.52 * v),
          10, 10, lambda u, v: APRON if v < 0.92 else APRON_DK, torso_w, thick=0.02, name="apron")
    mirror(lambda s, side: tube([(0.14 * s, -0.2, 1.5), (0.18 * s, -0.02, 1.6), (0.0, 0.17, 1.52)], 0.012, APRON_DK, "chest"))
    belt(APRON_DK, BRASS, z=1.12)
    for (x, w) in [(-0.12, 0.13), (0.07, 0.1), (0.17, 0.07)]:
        box((w, 0.03, 0.11), (x, -0.345, 1.02), APRON_DK, "hips", bevel=0.35)
    cyl(0.01, 0.12, (-0.15, -0.35, 1.1), STEEL, "hips")                # screwdriver
    cyl(0.014, 0.05, (-0.15, -0.35, 1.17), (0.9, 0.3, 0.25), "hips")
    cyl(0.008, 0.12, (-0.09, -0.35, 1.1), (1.0, 0.85, 0.3), "hips")    # pencil
    box((0.05, 0.012, 0.02), (0.07, -0.36, 1.09), STEEL, "hips", bevel=0.3)

    # short hooded woven mantle: covers the shoulders only, hood down behind
    def mantle(u, v):
        th = 0.3 + (2 * math.pi - 0.6) * u
        z = 1.6 - 0.26 * v
        rx = 0.17 + 0.25 * v
        ry = 0.14 + 0.16 * v
        return (rx * math.sin(th), -ry * math.cos(th) + 0.01, z + 0.04 * math.cos(th) * v)
    sheet(mantle, 72, 8, WEAVE, lambda p: [("chest", 1.0)], thick=0.02, name="mantle")
    for k in range(40):
        th = 0.3 + (2 * math.pi - 0.6) * k / 39
        x, y, z = 0.42 * math.sin(th), -0.3 * math.cos(th) + 0.01, 1.34 + 0.04 * math.cos(th)
        tube([(x, y, z), (x * 1.03, y * 1.03, z - 0.05)], 0.008, W_DOT, "chest", verts=5)
    # hood folded down behind the neck
    ball(0.13, (0, 0.13, 1.6), W_EDGE, "chest", scale=(1.15, 0.8, 0.7))
    ball(0.1, (0, 0.15, 1.6), W_ZIG, "chest", scale=(1.0, 0.7, 0.55))
    # toggle clasp at the throat
    box((0.05, 0.02, 0.02), (0, -0.165, 1.56), BRASS, "chest", bevel=0.4)

    hand(1, "L", (0.42, 0.3, 0.22), SHIRT_DK, fingerless=True)
    hand(-1, "R", (0.42, 0.3, 0.22), SHIRT_DK, fingerless=True, grip=True)
    mug()

    # --- tall A-frame pack: wooden frame, copper kettle-still, lantern, incubator jar
    P = "pack"
    for s in (1, -1):
        cyl(0.02, 1.0, (0.2 * s, 0.3, 1.45), WOOD, P, rot=(0, 4 * s, 0))
    for z in (1.0, 1.3, 1.62, 1.9):
        cyl(0.016, 0.44, (0, 0.3, z), WOOD, P, rot=(0, 90, 0))
    box((0.36, 0.2, 0.3), (0, 0.32, 1.15), (0.36, 0.5, 0.36), P, bevel=0.3)             # crate
    box((0.38, 0.04, 0.05), (0, 0.21, 1.25), LEATHER_DK, P, bevel=0.3)
    cyl(0.12, 0.2, (0, 0.32, 1.42), COPPER, P, r2=0.09, verts=18)                       # kettle-still
    ball(0.09, (0, 0.32, 1.53), COPPER, P, scale=(1, 1, 0.6))
    tube([(0.06, 0.32, 1.56), (0.14, 0.32, 1.7), (0.1, 0.32, 1.82)], 0.012, COPPER, P)
    cyl(0.07, 0.22, (0.06, 0.32, 1.78), GLASS, P, verts=16)                             # glass condenser
    cyl(0.058, 0.16, (0.06, 0.32, 1.76), TEA, P, verts=16, glow=True)
    for k in range(4):
        torus(0.07, 0.008, (0.06, 0.32, 1.69 + k * 0.05), COPPER, P)
    # lantern hanging off the frame
    tube([(-0.2, 0.3, 1.9), (-0.27, 0.3, 1.93), (-0.3, 0.3, 1.86)], 0.007, STEEL, P)
    box((0.08, 0.08, 0.12), (-0.3, 0.3, 1.78), BRASS_DK, P, bevel=0.3)
    cyl(0.03, 0.08, (-0.3, 0.3, 1.78), (1.0, 0.85, 0.4), P, glow=True)
    # incubator jar on the left side: where the old Grub naps
    cyl(0.1, 0.2, (0.3, 0.3, 1.3), GLASS, P, verts=18)
    cyl(0.104, 0.03, (0.3, 0.3, 1.41), BRASS, P, verts=18)
    cyl(0.104, 0.03, (0.3, 0.3, 1.19), BRASS, P, verts=18)
    place(old_grub, (0.3, 0.3, 1.21), "grub" if FINAL else P, rot=(0, 0, -100), s=0.9)
    straps()


# ================================================================ DIRECTION 3: TRAIL SAGE
def trail_sage():
    JACKET = (0.74, 0.36, 0.24)
    JACKET_DK = (0.52, 0.24, 0.17)
    TEE = (0.95, 0.72, 0.28)
    PANTS = (0.36, 0.42, 0.34)
    PANTS_DK = (0.26, 0.3, 0.24)
    head()
    goggles()
    torso(TEE, (0.8, 0.58, 0.2), JACKET)
    for z in (1.5, 1.44, 1.38):
        ball(0.011, (0, -0.172 if z > 1.4 else -0.2, z), (0.4, 0.25, 0.15), "chest")
    # hip-length chore jacket, open
    coat(JACKET, JACKET_DK, z_hem=0.88, gap_top=0.42, gap_hem=0.5, flare=0.0, nv=12)
    torus(0.24, 0.03, (0, -0.02, 0.88), JACKET_DK, "hips", scale=(1.24, 0.95, 1))
    for s in (1, -1):
        box((0.12, 0.035, 0.12), (0.22 * s, -0.26, 1.02), JACKET_DK, "spine", rot=(0, 0, 8 * s), bevel=0.35)
    sleeves(JACKET, JACKET_DK, rolled=True)
    pants(PANTS, PANTS_DK, patch=W_ZIG)
    socks_sandals(sock=(0.95, 0.75, 0.35))
    belt(LEATHER_DK, STEEL, z=0.98)

    # big woven wrap scarf: around the neck and draped long down both sides
    def wrap(u, v):
        th = u * 2 * math.pi
        z = 1.6 - 0.09 * v
        rx, ry = 0.19 + 0.07 * v, 0.15 + 0.06 * v
        return (rx * math.sin(th), -ry * math.cos(th) + 0.01, z + 0.02 * math.cos(th))
    sheet(wrap, 64, 4, WEAVE, lambda p: [("chest", 1.0)], thick=0.04, closed_u=True, name="wrap")
    for s in (1, -1):
        def drape(u, v, s=s):
            return (s * (0.13 + 0.03 * v) + (u - 0.5) * 0.15, -0.2 - 0.04 * math.sin(v * 2.4), 1.55 - 0.6 * v)
        sheet(drape, 6, 14, lambda u, v: WEAVE(v * 3 % 1, u), torso_w, thick=0.022, name="drape")
        for k in range(8):
            x = s * 0.16 + (k / 7 - 0.5) * 0.15
            tube([(x, -0.235, 0.95), (x, -0.235, 0.9)], 0.006, W_DOT, "hips", verts=5)

    hand(1, "L", (0.3, 0.3, 0.32), JACKET_DK)
    hand(-1, "R", (0.3, 0.3, 0.32), JACKET_DK, fingerless=True, grip=True)
    mug()

    pod_pack()
    straps()


{"1": field_professor, "2": tinker_hermit, "3": trail_sage, "4": lambda: field_professor("pod")}[D]()

# ---------------------------------------------------------------- sculpt passes
for tag, vox, it, faces, nrm in [("head", 0.0075, 12, 3200, 160), ("hair", 0.009, 10, 1500, 25), ("beard", 0.0085, 10, 1800, 30),
                                 ("stache", 0.006, 8, 700, 15), ("browL", 0.005, 6, 260, 8), ("browR", 0.005, 6, 260, 8),
                                 ("handL", 0.0055, 8, 800, 12), ("handR", 0.0055, 8, 800, 12), ("grub", 0.0055, 8, 900, 15)]:
    sculpt(tag, voxel=vox, target_faces=faces, smooth_iter=it, normals=nrm)

if FINAL:
    for o in kit._parts:
        for side in ("L", "R"):
            if o.name == "sculpt_brow" + side and o.vertex_groups.get("head"):
                o.vertex_groups["head"].name = "brow." + side

# hair, beard, brows and goggles: their own mesh that casts no shadow onto the face
for o in kit._parts:
    if o.name.startswith(("sculpt_hair", "sculpt_beard", "sculpt_stache", "sculpt_brow")):
        o["split"] = "Hair"

# ---------------------------------------------------------------- proportions
# Elder hero: head 12% bigger, legs 20% shorter, feet planted.
HEAD_S, HEAD_P = 1.12, Vector((0, -0.02, 1.62))
LEG_K, ANKLE, HIP = 0.8, 0.1, 0.92


def _sz(z):
    if z <= ANKLE:
        return z
    if z <= HIP:
        return ANKLE + (z - ANKLE) * LEG_K
    return z - (HIP - ANKLE) * (1 - LEG_K)


for _o in kit._parts:
    gn = {g.index: g.name for g in _o.vertex_groups}
    for _v in _o.data.vertices:
        w = _o.matrix_world @ _v.co
        hw = sum(g.weight for g in _v.groups if gn.get(g.group) in ("head", "grub", "brow.L", "brow.R"))
        if hw > 0:
            w = w.lerp(HEAD_P + (w - HEAD_P) * HEAD_S, min(hw, 1.0))
        w.z = _sz(w.z)
        _v.co = _o.matrix_world.inverted() @ w

BONES = {n: ((h[0], h[1], _sz(h[2])), (t[0], t[1], _sz(t[2])), par) for n, (h, t, par) in kit.HUMAN_BONES.items()}


def _hp(p):
    v = HEAD_P + (Vector(p) - HEAD_P) * HEAD_S
    v.z = _sz(v.z)
    return tuple(v)


if FINAL:
    # his Grub breathes on its own bone; brows pivot at the eye so they can lift and tilt
    g = _hp((0.0, 0.055, 1.962))
    BONES["grub"] = (g, (g[0], g[1], g[2] + 0.08), "head")
    for s_, side in ((1, "L"), (-1, "R")):
        a = _hp((0.07 * s_, -0.1, 1.82))
        BONES["brow." + side] = (a, (a[0], a[1], a[2] + 0.08), "head")
TRIS = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in kit._parts)
print("TRIS", TRIS)
import collections as _c
_agg = _c.Counter()
for o in kit._parts:
    _agg[o.name.rstrip(".0123456789")] += sum(len(p.vertices) - 2 for p in o.data.polygons)
print(_agg.most_common(14))
rig = kit.skeleton("RyderRig", bones=BONES)
kit.bind(rig, "Body")
if not FINAL:
    kit.export(OUT)
