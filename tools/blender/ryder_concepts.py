"""Ryder design concepts (static, for review). Run: python3 ryder_concepts.py a|b|c OUT.glb

Ryder: goofy, wise woods hermit who is secretly a genius. Old, round, warm.
All three share the face/beard/body and his sleepy old Grub; outfits differ.
  a  Poncho Classic   - close to the current look, cleaned up and funnier
  b  Mushroom Sage    - glowing mushroom-cap hat, patchwork robe, gadget staff
  c  Camp Gramps      - lure-covered bucket hat, pocket vest, huge kettle pack
"""
import sys
import os
import math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import box, ball, cyl, torus, tube, limb, joint
from mathutils import Matrix, Vector, Euler

V = sys.argv[1] if len(sys.argv) > 1 else "a"
OUT = sys.argv[2] if len(sys.argv) > 2 else "/tmp/ryder_%s.glb" % V
FINAL = globals().get("RYDER_FINAL", False)   # set by build_ryder.py
GRUB_BONE = "grub" if FINAL else "head"

kit.reset()
kit.LIFT = True

SKIN = (0.8, 0.56, 0.42)
SKIN_DK = (0.66, 0.42, 0.32)
CHEEK = (0.9, 0.5, 0.45)
BEARD = (0.9, 0.89, 0.93)
BEARD_DK = (0.72, 0.7, 0.78)
EYE_W = (0.97, 0.96, 0.95)
IRIS = (0.2, 0.45, 0.5)
PUPIL = (0.03, 0.02, 0.03)
LIP = (0.45, 0.2, 0.18)
BRASS = (0.88, 0.64, 0.28, 1.0)
METAL = (0.6, 0.62, 0.68, 1.0)
LEATHER = (0.48, 0.3, 0.17)
LEATHER_DK = (0.32, 0.2, 0.12)
SOCK = (0.94, 0.9, 0.82)
TEA = (0.35, 1.0, 0.65)
PINK = (1.0, 0.45, 0.8)
H = "head"


def spike(p0, p1, r, col, bone, verts=7, glow=False):
    import bpy
    a, b = Vector(p0), Vector(p1)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=0.0, depth=d.length)
    o = bpy.context.active_object
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    o.location = (a + b) / 2
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.select_set(False)
    return kit._finish(o, col, bone, glow, True)


def dome(r, loc, col, bone, sz=1.0, rot=(0, 0, 0), seg=24, rings=14, glow=False):
    """Upper half of a sphere (flat underside), squashed by sz."""
    import bmesh as _bm
    o = ball(r, (0, 0, 0), col, bone, seg=seg, rings=rings, glow=glow)
    bm = _bm.new()
    bm.from_mesh(o.data)
    _bm.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -1e-4], context='VERTS')
    _bm.ops.contextual_create(bm, geom=[e for e in bm.edges if e.is_boundary])
    for v in bm.verts:
        v.co.z *= sz
    bm.to_mesh(o.data)
    bm.free()
    o.matrix_world = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ o.matrix_world
    return o


def group(fn, loc, bone, rot=(0, 0, 0), s=1.0):
    """Build parts with fn() around the origin, then move them to loc."""
    n0 = len(kit._parts)
    fn()
    m = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Scale(s, 4)
    for o in kit._parts[n0:]:
        o.matrix_world = m @ o.matrix_world
        o.vertex_groups.clear()
        vg = o.vertex_groups.new(name=bone)
        vg.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')


# ---------------------------------------------------------------- his old Grub
# Original: a chubby, faded-moss Grub with droopy feeler whiskers like an old
# man's mustache, moss growing on his back, eyes shut, wearing a tiny knit cap.
G_BODY = (0.56, 0.74, 0.34)
G_BELLY = (0.95, 0.84, 0.52)
G_MOSS = (0.22, 0.5, 0.26)
G_WHISK = (0.85, 0.62, 0.3)
G_CAP = (0.25, 0.7, 0.7)
G_CAP2 = (0.98, 0.78, 0.3)


def old_grub(cap=True):
    b = "root"
    ball(0.075, (0, 0, 0.06), G_BODY, b, scale=(1.0, 1.25, 0.85))           # body
    ball(0.06, (0, 0.085, 0.045), G_BODY, b, scale=(0.9, 1.1, 0.75))        # tail end
    ball(0.035, (0, 0.15, 0.03), G_BODY, b, scale=(0.8, 1.2, 0.7))
    ball(0.068, (0, -0.005, 0.035), G_BELLY, b, scale=(0.95, 1.2, 0.55))    # belly
    ball(0.062, (0, -0.085, 0.085), G_BODY, b, scale=(1.05, 0.95, 0.9))     # head
    for k, (x, y) in enumerate([(0.03, 0.0), (-0.025, 0.05), (0.01, 0.1)]):  # moss tufts
        ball(0.03, (x, y, 0.125 - k * 0.012), G_MOSS, b, scale=(1.2, 1, 0.5))
    for s in (1, -1):
        # eyes shut: sleepy curves
        tube([(0.038 * s, -0.135, 0.1), (0.025 * s, -0.142, 0.094), (0.012 * s, -0.138, 0.1)], 0.0045, PUPIL, b, verts=5)
        ball(0.012, (0.042 * s, -0.128, 0.075), CHEEK, b, scale=(1, 0.5, 0.7))
        # droopy whisker feelers
        tube([(0.018 * s, -0.142, 0.075), (0.045 * s, -0.165, 0.065), (0.06 * s, -0.16, 0.035)],
             0.0065, G_WHISK, b, verts=6)
    if cap:
        dome(0.05, (0, -0.075, 0.12), G_CAP, b, sz=1.1)
        torus(0.048, 0.012, (0, -0.075, 0.125), G_CAP2, b)
        torus(0.036, 0.008, (0, -0.075, 0.16), G_CAP2, b)
        ball(0.02, (0, -0.075, 0.18), G_CAP2, b)


# ---------------------------------------------------------------- shared body
def face(hat=False):
    ball(0.165, (0, 0.01, 1.8), SKIN, H, scale=(0.98, 1.0, 1.05), seg=22, rings=16)
    ball(0.13, (0, -0.03, 1.72), SKIN, H, scale=(1.12, 1.0, 0.85))
    ball(0.042, (0, -0.172, 1.775), SKIN_DK, H, scale=(1.0, 0.9, 1.05))          # big round nose
    for s in (1, -1):
        ball(0.04, (0.158 * s, 0.01, 1.79), SKIN_DK, H, scale=(0.5, 1, 1.4))     # big ears
        ex = 0.062 * s
        ball(0.03, (ex, -0.14, 1.825), EYE_W, H, scale=(1.0, 0.5, 0.9))
        ball(0.019, (ex, -0.153, 1.822), IRIS, H, scale=(1, 0.45, 1.0))
        ball(0.0095, (ex, -0.161, 1.822), PUPIL, H, scale=(1, 0.45, 1))
        ball(0.005, (ex - 0.007 * s, -0.164, 1.83), EYE_W, H, glow=True)
        ball(0.034, (ex, -0.135, 1.842), SKIN, H, scale=(1.15, 0.62, 0.48))      # warm half-lids: knowing look
        ball(0.03, (0.085 * s, -0.135, 1.765), CHEEK, H, scale=(1.2, 0.5, 0.8))  # rosy cheeks
        # bushy brows, raised in the middle = amused
        spike((0.025 * s, -0.15, 1.875), (0.12 * s, -0.12, 1.895), 0.022, BEARD, H)
        spike((0.04 * s, -0.152, 1.87), (0.135 * s, -0.11, 1.86), 0.016, BEARD, H)
        # mustache: big swoops curling up at the ends
        tube([(0.01 * s, -0.17, 1.735), (0.06 * s, -0.165, 1.725), (0.105 * s, -0.14, 1.74), (0.125 * s, -0.12, 1.77)],
             0.024, BEARD, H, verts=8)
    # grin under the mustache
    tube([(-0.035, -0.165, 1.705), (0, -0.172, 1.697), (0.035, -0.165, 1.705)], 0.008, LIP, H, verts=6)
    # big round beard down to the chest
    ball(0.15, (0, -0.07, 1.62), BEARD, H, scale=(1.05, 0.75, 1.0))
    ball(0.12, (0, -0.1, 1.5), BEARD, H, scale=(1.0, 0.7, 1.05))
    ball(0.075, (0, -0.11, 1.39), BEARD, H, scale=(0.95, 0.7, 1.1))
    for s in (1, -1):
        ball(0.09, (0.1 * s, -0.06, 1.66), BEARD, H, scale=(0.8, 0.8, 1.0))
        ball(0.04, (0.05 * s, -0.165, 1.55), BEARD_DK, H, scale=(0.5, 0.4, 1.3))  # strand grooves
    if not hat:
        ball(0.15, (0, 0.03, 1.88), SKIN, H, scale=(1.0, 1.05, 0.7))   # bald dome
        for s in (1, -1):  # fluffy side puffs
            ball(0.06, (0.16 * s, 0.03, 1.86), BEARD, H)
            ball(0.065, (0.17 * s, 0.09, 1.79), BEARD, H)
            ball(0.055, (0.12 * s, 0.15, 1.87), BEARD, H)
            ball(0.045, (0.2 * s, 0.02, 1.93), BEARD, H)
    cyl(0.065, 0.12, (0, 0.0, 1.62), SKIN, "neck")


def arms(sleeve, sleeve_dk, bare_fore=True):
    for s, side in ((1, "L"), (-1, "R")):
        joint("upper_arm." + side, 0.11, sleeve)
        limb("upper_arm." + side, 0.1, 0.088, sleeve)
        if bare_fore:
            torus(0.08, 0.03, (0.465 * s, 0.0, 1.2), sleeve_dk, "upper_arm." + side)  # rolled sleeve
            joint("forearm." + side, 0.065, SKIN)
            limb("forearm." + side, 0.064, 0.056, SKIN)
        else:
            joint("forearm." + side, 0.08, sleeve)
            limb("forearm." + side, 0.08, 0.075, sleeve)
            torus(0.075, 0.022, (0.52 * s, -0.02, 0.96), sleeve_dk, "forearm." + side)
        h = "hand." + side
        ball(0.06, (0.535 * s, -0.03, 0.88), SKIN, h, scale=(0.95, 0.8, 1.05))       # big mitt hands
        ball(0.038, (0.54 * s, -0.05, 0.82), SKIN, h, scale=(1.0, 0.9, 0.9))
        ball(0.022, (0.49 * s, -0.07, 0.88), SKIN, h, scale=(0.9, 0.9, 1.4))         # thumb


def round_body(col, col_dk):
    # round belly: he's comfy
    box((0.58, 0.34, 0.36), (0, 0.0, 1.38), col, "chest", bevel=0.5, taper=(1.0, 1.0))
    ball(0.29, (0, -0.05, 1.16), col, "spine", scale=(1.0, 0.95, 0.85))
    box((0.46, 0.32, 0.16), (0, 0.0, 0.97), col_dk, "hips", bevel=0.4)
    for s in (1, -1):
        ball(0.12, (0.29 * s, 0.0, 1.5), col, "chest", scale=(1.0, 1.0, 0.85))


def legs(col, col_dk, flare=False, short=False):
    for s, side in ((1, "L"), (-1, "R")):
        joint("thigh." + side, 0.14, col)
        limb("thigh." + side, 0.135, 0.11, col)
        joint("shin." + side, 0.11, col)
        if short:
            limb("shin." + side, 0.065, 0.06, SKIN)
        else:
            limb("shin." + side, 0.095, 0.16 if flare else 0.09, col)


def sandals(sock=True):
    for s, side in ((1, "L"), (-1, "R")):
        f = "foot." + side
        if sock:
            ball(0.075, (0.16 * s, -0.05, 0.07), SOCK, f, scale=(1.0, 1.6, 0.85))
            torus(0.07, 0.02, (0.16 * s, 0.01, 0.15), SOCK, "shin." + side)
        else:
            ball(0.07, (0.16 * s, -0.05, 0.06), SKIN, f, scale=(1.0, 1.6, 0.8))
        box((0.15, 0.3, 0.035), (0.16 * s, -0.06, 0.018), LEATHER, f, bevel=0.4)
        for y in (-0.13, 0.0):
            box((0.155, 0.03, 0.04), (0.16 * s, y, 0.07), LEATHER_DK, f, bevel=0.4)


def mug(col=(0.3, 0.55, 0.62)):
    def fn():
        cyl(0.05, 0.12, (0, 0, 0), col, "root")
        cyl(0.043, 0.01, (0, 0, 0.056), TEA, "root", glow=True)
        torus(0.03, 0.01, (0.055, 0, 0), col, "root", rot=(90, 0, 0))
        for k in range(2):
            tube([(-0.015 + k * 0.03, 0, 0.07), (0.01 + k * 0.02, 0, 0.12), (-0.015 + k * 0.03, 0, 0.17)], 0.006, (0.6, 1.0, 0.8), "root", verts=5, glow=True)
    group(fn, (-0.55, -0.1, 0.86), "hand.R", rot=(0, 0, 0))


# ================================================================ A: Poncho Classic
if V == "a":
    PON = (0.95, 0.58, 0.2)
    ST_A = (0.15, 0.62, 0.62)
    ST_B = (0.78, 0.26, 0.2)
    SHIRT = (0.46, 0.36, 0.66)
    PANTS = (0.42, 0.5, 0.26)
    face()
    # bead headband with brass goggles pushed up on the bald dome
    torus(0.152, 0.014, (0, 0.02, 1.88), ST_A, H, rot=(-10, 0, 0))
    for k in range(8):
        a = math.radians(-60 + k * 17)
        ball(0.012, (math.sin(a) * 0.155, -math.cos(a) * 0.155 + 0.02, 1.88 + 0.02 * math.cos(a)), [PINK, (1, 0.85, 0.3), ST_A][k % 3], H)
    for s in (1, -1):
        cyl(0.04, 0.035, (0.06 * s, -0.13, 1.93), BRASS, H, rot=(-58, 0, 0))
        cyl(0.031, 0.015, (0.06 * s, -0.146, 1.94), TEA, H, rot=(-58, 0, 0), glow=True)
    round_body(SHIRT, (0.36, 0.28, 0.52))
    arms(SHIRT, (0.36, 0.28, 0.52))
    # poncho: wide woven cape with stripe bands and fringe
    PZ0, PZ1, PR0, PR1 = 1.04, 1.6, 0.48, 0.17
    cyl(PR0, PZ1 - PZ0, (0, 0.0, (PZ0 + PZ1) / 2), PON, "chest", r2=PR1, verts=28)
    for z, c in ((1.12, ST_A), (1.17, ST_B), (1.22, ST_A), (1.42, ST_B)):
        rr = PR0 + (PR1 - PR0) * (z - PZ0) / (PZ1 - PZ0)
        cyl(rr + 0.008, 0.035, (0, 0, z), c, "chest", r2=rr + 0.002, verts=28)
    for i in range(30):
        a = 2 * math.pi * i / 30
        x, y = math.cos(a) * PR0, math.sin(a) * PR0
        tube([(x, y, PZ0 + 0.01), (x * 1.05, y * 1.05, PZ0 - 0.08)], 0.014, (0.85, 0.5, 0.17), "chest", verts=5)
    torus(0.13, 0.04, (0, 0.0, 1.55), ST_B, "chest", scale=(1.1, 1.0, 1))   # collar roll
    # zigzag on the front
    for k in range(5):
        box((0.07, 0.02, 0.022), (-0.14 + k * 0.07, -0.37, 1.31 + (0.035 if k % 2 else 0)), (0.98, 0.9, 0.75), "chest", rot=(-30, 45 if k % 2 else -45, 0), bevel=0.3)
    legs(PANTS, (0.34, 0.4, 0.2), flare=True)
    box((0.11, 0.03, 0.11), (0.16, -0.11, 0.55), (0.75, 0.35, 0.72), "shin.L", rot=(0, 0, 12), bevel=0.4)    # patches
    box((0.09, 0.03, 0.08), (-0.15, -0.11, 0.38), ST_A, "shin.R", rot=(0, 0, -8), bevel=0.4)
    sandals(True)
    mug()
    # satchel with a wrench and a glowing vial
    box((0.22, 0.1, 0.2), (-0.36, -0.06, 0.92), (0.55, 0.38, 0.22), "hips", rot=(0, 0, 25), bevel=0.4)
    cyl(0.025, 0.12, (-0.31, -0.1, 1.06), PINK, "hips", glow=True)
    # the old Grub naps in his beard like a nest
    GRUB_AT = (0.0, -0.21, 1.47)
    group(old_grub, GRUB_AT, GRUB_BONE, rot=(15, 0, 78), s=1.0)   # curled up sideways across the beard

# ================================================================ B: Mushroom Sage
if V == "b":
    ROBE = (0.36, 0.56, 0.42)
    ROBE_DK = (0.26, 0.42, 0.32)
    PATCH_A = (0.86, 0.6, 0.25)
    PATCH_B = (0.55, 0.38, 0.72)
    CAP = (0.35, 0.3, 0.75)
    CAP_SPOT = (0.6, 1.0, 0.95)
    face(hat=True)
    # long hair flowing out from under the hat
    for s in (1, -1):
        spike((0.13 * s, 0.05, 1.86), (0.2 * s, 0.1, 1.62), 0.06, BEARD, H)
        spike((0.08 * s, 0.11, 1.86), (0.12 * s, 0.18, 1.6), 0.06, BEARD, H)
    ball(0.15, (0, 0.08, 1.76), BEARD, H, scale=(1.05, 0.75, 1.2))     # hair mass at the back
    spike((0, 0.14, 1.8), (0, 0.2, 1.56), 0.09, BEARD, H)
    # tiny round spectacles on the big nose
    for s in (1, -1):
        torus(0.03, 0.006, (0.062 * s, -0.17, 1.815), BRASS, H, rot=(90, 0, 0))
        cyl(0.027, 0.004, (0.062 * s, -0.17, 1.815), (0.8, 1.0, 0.98, 0.25), H, rot=(90, 0, 0))
    box((0.04, 0.008, 0.008), (0, -0.172, 1.822), BRASS, H)
    # giant floppy mushroom-cap hat with glowing spots and gills
    ball(0.165, (0, 0.02, 1.9), (0.88, 0.8, 0.7), H, scale=(1.0, 1.0, 0.6))               # stem band
    HZ, HR, HS = 1.95, 0.34, 0.62
    dome(HR, (0, 0.03, HZ), CAP, H, sz=HS, rot=(-6, 4, 0), seg=28, rings=16)
    torus(HR - 0.01, 0.022, (0, 0.03, HZ), CAP, H, rot=(-6, 4, 0), seg=28)                 # soft rolled rim
    cyl(HR - 0.04, 0.015, (0, 0.03, HZ - 0.012), (0.55, 0.95, 0.88), H, rot=(-6, 4, 0), glow=True, verts=28)  # glowing gills
    for k, (x, y, rr) in enumerate([(0.14, -0.14, 0.05), (-0.17, -0.07, 0.06), (0.0, 0.18, 0.065), (0.22, 0.1, 0.045), (-0.06, -0.22, 0.04), (-0.19, 0.17, 0.045), (0.04, -0.01, 0.055)]):
        d = min((x * x + y * y) ** 0.5 / HR, 0.97)
        ball(rr, (x, y + 0.03, HZ + HR * HS * (1 - d * d) ** 0.5 - 0.005 - 0.6 * y * 0.1), CAP_SPOT, H, scale=(1, 1, 0.45), glow=True)
    # patchwork robe to the shins, tied with a rope belt
    round_body(ROBE, ROBE_DK)
    box((0.5, 0.36, 0.55), (0, 0.0, 0.78), ROBE, "hips", bevel=0.4, taper=(1.25, 1.2))
    box((0.13, 0.03, 0.13), (0.12, -0.19, 0.75), PATCH_A, "hips", rot=(0, 0, 10), bevel=0.4)
    box((0.11, 0.03, 0.1), (-0.14, -0.2, 0.6), PATCH_B, "hips", rot=(0, 0, -12), bevel=0.4)
    box((0.1, 0.03, 0.12), (0.14, -0.17, 1.3), PATCH_B, "chest", rot=(0, 0, -6), bevel=0.4)
    torus(0.23, 0.022, (0, -0.02, 1.07), (0.85, 0.72, 0.45), "spine", scale=(1.05, 0.8, 1))
    tube([(0.1, -0.2, 1.06), (0.13, -0.24, 0.92), (0.11, -0.22, 0.8)], 0.016, (0.85, 0.72, 0.45), "hips", verts=6)
    # robe sleeves, wide
    arms(ROBE, ROBE_DK, bare_fore=False)
    for s, side in ((1, "L"), (-1, "R")):
        cyl(0.11, 0.1, (0.5 * s, -0.02, 1.0), ROBE_DK, "forearm." + side, r2=0.13)
    legs(ROBE_DK, ROBE_DK)
    sandals(False)
    # gadget walking staff in the left hand: gnarled wood, brass dials, glowing bulb
    def staff():
        tube([(0, 0, -0.85), (0.02, 0, -0.3), (-0.01, 0, 0.3), (0.02, 0, 0.55)], 0.028, (0.5, 0.33, 0.2), "root", verts=8)
        torus(0.035, 0.012, (0.01, 0, 0.1), BRASS, "root")
        box((0.07, 0.05, 0.06), (0.04, 0, 0.35), METAL, "root", bevel=0.3)
        cyl(0.018, 0.01, (0.04, -0.03, 0.36), (1, 0.4, 0.3), "root", rot=(90, 0, 0), glow=True)
        tube([(0.02, 0, 0.55), (-0.04, 0, 0.65), (0.0, 0, 0.72)], 0.012, BRASS, "root", verts=6)
        ball(0.05, (0.0, 0, 0.75), TEA, "root", glow=True)
        cyl(0.006, 0.18, (0.06, 0, 0.66), METAL, "root", rot=(0, 20, 0))
        ball(0.012, (0.09, 0, 0.75), PINK, "root", glow=True)
    group(staff, (0.56, -0.08, 0.88), "hand.L")
    mug((0.55, 0.38, 0.25))
    # the old Grub naps on the hat brim
    group(old_grub, (-0.16, -0.12, 2.1), H, rot=(-14, 0, -40), s=1.05)

# ================================================================ C: Camp Gramps
if V == "c":
    FLAN = (0.82, 0.3, 0.26)
    FLAN_DK = (0.48, 0.16, 0.16)
    VEST = (0.95, 0.72, 0.25)
    VEST_DK = (0.75, 0.52, 0.16)
    SHORTS = (0.55, 0.5, 0.32)
    HAT = (0.45, 0.58, 0.42)
    face(hat=True)
    for s in (1, -1):
        spike((0.14 * s, 0.03, 1.83), (0.24 * s, 0.05, 1.86), 0.05, BEARD, H)
        spike((0.13 * s, 0.09, 1.8), (0.21 * s, 0.15, 1.74), 0.045, BEARD, H)
    # floppy bucket hat covered in fishing lures and gizmos
    cyl(0.17, 0.15, (0, 0.02, 1.93), HAT, H, r2=0.145, verts=20)
    cyl(0.28, 0.025, (0, 0.02, 1.86), HAT, H, r2=0.2, verts=24, rot=(-6, 0, 0))
    torus(0.168, 0.018, (0, 0.02, 1.88), (0.3, 0.4, 0.28), H)
    for k, (a, c) in enumerate([(-50, PINK), (-15, (1, 0.85, 0.3)), (20, (0.3, 0.9, 1.0)), (70, PINK), (150, (1, 0.5, 0.2))]):
        r = math.radians(a)
        x, y = math.sin(r) * 0.172, -math.cos(r) * 0.172 + 0.02
        ball(0.022, (x, y, 1.95), c, H, scale=(1, 1, 1.5), glow=(k % 2 == 0))
        cyl(0.004, 0.04, (x, y, 1.91), METAL, H)
    # a little antenna with a blinking bulb on top
    cyl(0.006, 0.16, (0.06, 0.04, 2.08), METAL, H)
    ball(0.018, (0.06, 0.04, 2.17), (1, 0.35, 0.3), H, glow=True)
    # flannel shirt under a puffy pocket vest
    round_body(FLAN, FLAN_DK)
    for z in (1.18, 1.3, 1.42):
        box((0.44, 0.3, 0.015), (0, 0.0, z), FLAN_DK, "chest" if z > 1.26 else "spine", bevel=0.3)
    box((0.62, 0.38, 0.4), (0, 0.0, 1.34), VEST, "chest", bevel=0.5)
    ball(0.305, (0, -0.06, 1.15), VEST, "spine", scale=(1.02, 0.97, 0.82))
    for z in (1.12, 1.24):
        torus(0.29, 0.014, (0, -0.05, z), VEST_DK, "spine", scale=(1.04, 0.95, 1))
    box((0.03, 0.02, 0.4), (0, -0.21, 1.33), FLAN, "chest", bevel=0.3)                  # open front shows flannel
    for (x, z, w) in [(0.16, 1.1, 0.12), (-0.16, 1.1, 0.12), (-0.15, 1.38, 0.1)]:
        box((w, 0.06, 0.09), (x, -0.32 if z < 1.2 else -0.22, z), VEST_DK, "spine" if z < 1.2 else "chest", bevel=0.4)
    # tools sticking out of pockets
    cyl(0.012, 0.1, (-0.17, -0.23, 1.46), METAL, "chest")
    cyl(0.018, 0.08, (0.18, -0.33, 1.17), PINK, "spine", glow=True)
    box((0.02, 0.02, 0.09), (-0.14, -0.33, 1.17), BRASS, "spine", bevel=0.3)
    arms(FLAN, FLAN_DK)
    legs(SHORTS, (0.45, 0.4, 0.26), short=True)
    for s, side in ((1, "L"), (-1, "R")):
        box((0.06, 0.06, 0.1), (0.24 * s, -0.02, 0.72), (0.45, 0.4, 0.26), "thigh." + side, bevel=0.4)  # cargo pockets
        # knee-high striped socks and chunky hiking boots
        for k in range(5):
            torus(0.07, 0.022, (0.16 * s, 0.01, 0.14 + k * 0.05), SOCK if k % 2 else (0.3, 0.75, 0.75), "shin." + side)
        f = "foot." + side
        box((0.16, 0.28, 0.13), (0.16 * s, -0.06, 0.065), (0.5, 0.33, 0.2), f, bevel=0.45)
        box((0.17, 0.3, 0.035), (0.16 * s, -0.06, 0.018), (0.2, 0.16, 0.14), f, bevel=0.3)
    # huge camping pack with a kettle, pan and bedroll
    box((0.5, 0.32, 0.62), (0, 0.34, 1.25), (0.2, 0.55, 0.58), "pack", bevel=0.35)
    box((0.44, 0.08, 0.26), (0, 0.51, 1.14), (0.95, 0.55, 0.2), "pack", bevel=0.4)
    for s in (1, -1):
        box((0.08, 0.1, 0.4), (0.27 * s, 0.34, 1.2), (0.16, 0.44, 0.46), "pack", bevel=0.4)
    cyl(0.11, 0.5, (0, 0.33, 1.62), (0.72, 0.45, 0.28), "pack", rot=(0, 90, 0))           # bedroll
    for s in (1, -1):
        torus(0.11, 0.012, (0.15 * s, 0.33, 1.62), LEATHER_DK, "pack", rot=(0, 90, 0))
    cyl(0.08, 0.1, (0.28, 0.32, 1.1), METAL, "pack", r2=0.06)                              # kettle
    tube([(0.22, 0.32, 1.16), (0.28, 0.32, 1.22), (0.34, 0.32, 1.16)], 0.008, METAL, "pack", verts=5)
    cyl(0.1, 0.02, (-0.27, 0.33, 1.2), (0.2, 0.2, 0.22, 1.0), "pack", rot=(0, 90, 0))      # frying pan
    for s in (1, -1):
        tube([(0.13 * s, -0.15, 1.52), (0.16 * s, -0.2, 1.3), (0.17 * s, -0.12, 1.05)], 0.02, LEATHER_DK, "chest")
    mug((0.85, 0.85, 0.88))
    # the old Grub snoozes in the big chest pocket, head on the edge
    box((0.2, 0.08, 0.14), (0.15, -0.23, 1.37), VEST_DK, "chest", bevel=0.4)
    group(old_grub, (0.15, -0.27, 1.38), "chest", rot=(0, 0, 0), s=0.95)

# ---------------------------------------------------------------- proportions
# Cartoon old man: head 12% bigger, legs 20% shorter, feet planted.
HEAD_S, HEAD_P = 1.12, Vector((0, -0.02, 1.62))
LEG_K, ANKLE, HIP = 0.8, 0.1, 0.92


def _sz(z):
    if z <= ANKLE:
        return z
    if z <= HIP:
        return ANKLE + (z - ANKLE) * LEG_K
    return z - (HIP - ANKLE) * (1 - LEG_K)


for _o in kit._parts:
    _mw = _o.matrix_world.copy()
    _inv = _mw.inverted()
    is_head = _o.vertex_groups and _o.vertex_groups[0].name in ("head", "grub")
    for _v in _o.data.vertices:
        w = _mw @ _v.co
        if is_head:
            w = HEAD_P + (w - HEAD_P) * HEAD_S
        w.z = _sz(w.z)
        _v.co = _inv @ w
BONES = {n: ((h[0], h[1], _sz(h[2])), (t[0], t[1], _sz(t[2])), par) for n, (h, t, par) in kit.HUMAN_BONES.items()}
if FINAL:
    _g = HEAD_P + (Vector(GRUB_AT) - HEAD_P) * HEAD_S
    _g.z = _sz(_g.z)
    BONES["grub"] = (tuple(_g), (_g.x, _g.y, _g.z + 0.1), "head")
rig = kit.skeleton("RyderRig", bones=BONES)
kit.bind(rig, "Body")
if not FINAL:
    kit.export(OUT)
