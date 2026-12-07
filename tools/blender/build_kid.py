"""The player when he was younger, for the opening and the ten-year memories.
Run: python3 build_kid.py kid8|kid14 OUT.glb   (shares the player's skeleton and clips;
the game scales him to his age and enlarges the head with KidScale)

kid8:  the night his parents left: navy rocket-print pajamas under Dad's
       oversized slate work jacket (sleeves rolled, wrench loop), untied sneakers,
       wide worried eyes.
kid14: growing up with Ryder: a patched olive shirt, a cut-down piece of
       Ryder's woven serape as a scarf, and goggles too big for him pushed up.

(The notes below describe the adult model this file was copied from.)

Silhouette: split white/black swept hair with goggles pushed up, a cropped
hooded wasteland jacket over a longer olive undershirt, a capsule bandolier
across the chest, one scrap shoulder plate (left), fingerless gloves, loose
reinforced trousers with knee plates, worn high-top boots.
Accents: Guppy purple (chest crystal, glove knuckle strip, capsule cores)
and one teal (wrist gauntlet screen, goggle lenses).

Modular for the wardrobe: each piece is its own mesh on the shared skeleton.
Tinted pieces are painted in light greys (white = the chosen color):
  HairA (his left, default black), HairB (his right, default white),
  Jacket, Pants, Boots, Gloves.
Pieces that can be switched off: Goggles, Shoulder, Bandolier, Knees, Bag.
Always on: Body (skin, face, undershirt, soles, gauntlet), Belt.
"""
import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import box, ball, cyl, torus, tube, limb, joint

import math
import ryder_kit as rk
WHO = sys.argv[1] if len(sys.argv) > 1 else "kid8"
OUT = sys.argv[2] if len(sys.argv) > 2 else "/tmp/%s.glb" % WHO
K8 = WHO == "kid8"
K14 = WHO == "kid14"
PJ = (0.16, 0.2, 0.4)          # navy pajamas
PJ_DK = (0.11, 0.14, 0.3)
STAR = (1.0, 0.85, 0.35)
ROCKET = (0.95, 0.95, 0.97)
ROCKET_R = (0.9, 0.28, 0.22)
DADJ = (0.17, 0.21, 0.29)      # Dad's slate work jacket
DADJ_DK = (0.11, 0.14, 0.2)
SHIRT = (0.3, 0.32, 0.22)      # patched olive shirt at 14
SHIRT_DK = (0.21, 0.23, 0.15)
PATCH = (0.62, 0.38, 0.22)
SNEAK = (0.86, 0.86, 0.9)
WEAVE = rk.weave((0.96, 0.56, 0.18), (0.12, 0.56, 0.58), (0.78, 0.2, 0.18), (1.0, 0.85, 0.35), n=10)

SKIN = (0.68, 0.47, 0.33)
SKIN_DK = (0.55, 0.35, 0.25)
LIP = (0.36, 0.17, 0.14)
HAIR_W = (0.93, 0.92, 0.9)
HAIR_B = (0.1, 0.09, 0.11)
HAIR = (1.0, 1.0, 1.0)       # hair base, tinted per side in game
J = (1.0, 1.0, 1.0)          # jacket base (dyed in game)
J_SEAM = (0.62, 0.62, 0.64)  # seams and folds on the jacket
J_LINE = (0.82, 0.82, 0.84)
UNDER = (0.5, 0.47, 0.31)
PANTS = (1.0, 1.0, 1.0)      # tinted in game
PANTS_DK = (0.6, 0.6, 0.62)
LEATHER = (0.45, 0.29, 0.17)
LEATHER_DK = (0.3, 0.19, 0.11)
METAL = (0.58, 0.58, 0.62, 1.0)
GUNMETAL = (0.3, 0.31, 0.35, 1.0)
BRASS = (0.8, 0.58, 0.27, 1.0)
RUST = (0.5, 0.33, 0.24, 0.0)
BOOT = (1.0, 1.0, 1.0)       # tinted in game
BOOT_DK = (0.68, 0.68, 0.7)
SOLE = (0.16, 0.14, 0.14)
TOE = (1.0, 1.0, 1.0)
GLOVE = (1.0, 1.0, 1.0)      # tinted in game
PURPLE = (0.72, 0.3, 1.0)
TEAL = (0.3, 0.95, 0.88)
EYE_W = (0.97, 0.96, 0.95)
IRIS = (0.42, 0.26, 0.13)
PUPIL = (0.03, 0.02, 0.03)

kit.reset()
kit.LIFT = True
JK = []   # parts that belong to the dyeable jacket


def jk(o):
    o["split"] = "Jacket"
    return o


def sp(name, objs):
    """Tag one part (or a list from tube) as belonging to a wardrobe piece."""
    for o in (objs if isinstance(objs, list) else [objs]):
        o["split"] = name
    return objs


# ---------------------------------------------------------------- head and face
H = "head"


def spike(p0, p1, r, col, bone, verts=6):
    """A tapered hair clump from p0 (root, radius r) to a point at p1."""
    import bpy
    from mathutils import Vector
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
    return kit._finish(o, col, bone, False, True)


ball(0.16, (0, 0.01, 1.81), SKIN, H, scale=(0.95, 1.0, 1.06), seg=22, rings=16)     # skull
ball(0.12, (0, -0.03, 1.725), SKIN, H, scale=(1.12, 1.02, 0.82), seg=20, rings=12)   # jaw
for s in (1, -1):
    ball(0.033, (0.152 * s, 0.01, 1.79), SKIN_DK, H, scale=(0.5, 1, 1.3))           # ears
    ex = 0.056 * s
    ball(0.034, (ex, -0.137, 1.815), EYE_W, H, scale=(1.0, 0.55, 1.1))
    ball(0.022, (ex * 1.02, -0.153, 1.812), IRIS, H, scale=(1, 0.45, 1.1))
    ball(0.011, (ex * 1.03, -0.161, 1.812), PUPIL, H, scale=(1, 0.45, 1.05))
    ball(0.006, (ex * 1.03 - 0.008 * s, -0.165, 1.824), EYE_W, H, glow=True)          # eye shine
    if K8:
        # no heavy lid: wide open, brows lifted and pinched (worried)
        box((0.062, 0.022, 0.02), (ex * 1.04, -0.146, 1.88), HAIR_B, H, rot=(0, 14 * s, 0), bevel=0.45)
    else:
        ball(0.037, (ex, -0.133, 1.838), SKIN, H, scale=(1.12, 0.62, 0.4))            # lighter lid than at 18
        box((0.066, 0.023, 0.021), (ex * 1.04, -0.146, 1.872), HAIR_B, H, rot=(0, -4 * s, 0), bevel=0.45)
ball(0.016, (0, -0.163, 1.775), SKIN_DK, H, scale=(0.8, 0.9, 1.3))                   # nose
if K8:
    tube([(-0.022, -0.151, 1.716), (0.0, -0.155, 1.72), (0.022, -0.151, 1.716)], 0.0055, LIP, H, verts=6)   # small, unsure
else:
    tube([(-0.026, -0.151, 1.72), (0.0, -0.155, 1.717), (0.024, -0.152, 1.722)], 0.0055, LIP, H, verts=6)
cyl(0.06, 0.12, (0, -0.005, 1.63), SKIN, "neck")

# split hair: black on his left (+X), white on his right, swept up and back
for s, piece in ((1, "HairA"), (-1, "HairB")):
    col = HAIR
    sp(piece, ball(0.165, (0.036 * s, 0.035, 1.895), col, H, scale=(0.9, 1.0, 0.62), seg=20, rings=12))   # cap
    sp(piece, ball(0.13, (0.05 * s, 0.07, 1.79), col, H, scale=(0.95, 0.9, 0.95)))                        # nape
    sp(piece, box((0.022, 0.04, 0.07), (0.148 * s, -0.04, 1.8), col, H, bevel=0.4))                       # sideburn
    # front quiff: three clumps sweeping up and back off the forehead
    sp(piece, spike((0.03 * s, -0.11, 1.925), (0.05 * s, -0.06, 2.08), 0.05, col, H))
    sp(piece, spike((0.08 * s, -0.1, 1.92), (0.13 * s, -0.03, 2.05), 0.048, col, H))
    sp(piece, spike((0.12 * s, -0.07, 1.91), (0.19 * s, 0.01, 1.99), 0.042, col, H))
    # crown and back: clumps sweeping back
    sp(piece, spike((0.05 * s, -0.02, 1.96), (0.07 * s, 0.12, 2.04), 0.05, col, H))
    sp(piece, spike((0.1 * s, 0.05, 1.93), (0.15 * s, 0.19, 1.95), 0.045, col, H))
    sp(piece, spike((0.04 * s, 0.1, 1.9), (0.06 * s, 0.22, 1.86), 0.045, col, H))
if K14:
    # Ryder's spare goggles, too big for him, pushed up and tilted
    torus(0.168, 0.017, (0, 0.01, 1.93), LEATHER_DK, H, rot=(-16, 0, 6), scale=(1.0, 1.08, 1))
    for s in (1, -1):
        cyl(0.046, 0.045, (0.066 * s, -0.135, 1.965 + 0.01 * s), BRASS, H, rot=(-62, 0, 6))
        cyl(0.036, 0.02, (0.066 * s, -0.153, 1.976 + 0.01 * s), TEAL, H, rot=(-62, 0, 6), glow=True)
    box((0.03, 0.02, 0.02), (0, -0.14, 1.965), BRASS, H, bevel=0.3)

# ---------------------------------------------------------------- torso layers
TOP = PJ if K8 else SHIRT
TOP_DK = PJ_DK if K8 else SHIRT_DK
box((0.34, 0.22, 0.24), (0, 0.0, 1.16), TOP, "spine", bevel=0.4)
box((0.36, 0.23, 0.08), (0, 0.0, 1.04), TOP, "hips", bevel=0.4)
torus(0.075, 0.018, (0, -0.01, 1.58), TOP_DK, "neck")
box((0.38, 0.24, 0.34), (0, 0.0, 1.38), TOP, "chest", bevel=0.4, taper=(1.1, 1.0))
if K8:
    # pajama buttons and a little rocket-and-stars print down the front
    for k in range(4):
        ball(0.011, (0.0, -0.125, 1.5 - k * 0.11), (0.9, 0.9, 0.95), "chest" if k < 2 else "spine")
    for x, z, bone in [(-0.04, 1.42, "chest"), (0.05, 1.3, "chest"), (-0.05, 1.18, "spine"), (0.06, 1.08, "spine")]:
        ball(0.009, (x, -0.123, z), STAR, bone)
    cyl(0.011, 0.04, (0.05, -0.124, 1.44), ROCKET, "chest", rot=(0, 30, 0))
    cyl(0.011, 0.016, (0.06, -0.124, 1.462), ROCKET_R, "chest", rot=(0, 30, 0), r2=0.0)
    # Dad's work jacket: far too big, hanging open, hem past his hips
    # back and sides only, so it hangs open and the pajamas show down the front
    box((0.5, 0.24, 0.38), (0, 0.06, 1.37), DADJ, "chest", bevel=0.3, taper=(1.15, 1.05))
    box((0.47, 0.24, 0.16), (0, 0.05, 1.15), DADJ, "spine", bevel=0.4)
    box((0.48, 0.25, 0.2), (0, 0.05, 0.95), DADJ, "hips", bevel=0.4, taper=(1.0, 1.06))
    torus(0.13, 0.04, (0, 0.02, 1.58), DADJ_DK, "chest", scale=(1.2, 1.1, 1))        # big collar
    for s in (1, -1):
        box((0.12, 0.05, 0.34), (0.19 * s, -0.11, 1.38), DADJ, "chest", rot=(0, 0, -6 * s), bevel=0.35)   # open fronts
        box((0.12, 0.05, 0.36), (0.2 * s, -0.11, 1.05), DADJ, "spine", bevel=0.35)
        box((0.05, 0.03, 0.22), (0.15 * s, -0.14, 1.46), DADJ_DK, "chest", rot=(0, 0, -18 * s), bevel=0.35)  # lapels
        box((0.1, 0.03, 0.1), (0.2 * s, -0.14, 0.98), DADJ_DK, "hips", bevel=0.3)    # big patch pockets
    # a wrench hanging from a loop on his left side (Dad's)
    torus(0.022, 0.007, (0.255, -0.05, 0.98), LEATHER_DK, "hips", rot=(90, 0, 0))
    box((0.022, 0.012, 0.15), (0.26, -0.05, 0.9), METAL, "hips", bevel=0.3)
    torus(0.02, 0.008, (0.26, -0.05, 0.82), METAL, "hips", rot=(0, 90, 0))
    box((0.04, 0.018, 0.03), (-0.13, -0.19, 1.46), (0.8, 0.6, 0.3), "chest", bevel=0.3)    # name tag
else:
    # patched olive shirt, sleeves cut short
    box((0.1, 0.02, 0.08), (-0.1, -0.125, 1.38), PATCH, "chest", bevel=0.3)
    for k in range(4):
        box((0.012, 0.022, 0.004), (-0.135 + k * 0.022, -0.128, 1.42), (0.95, 0.9, 0.8), "chest", bevel=0.2)
    box((0.06, 0.02, 0.06), (0.11, -0.125, 1.18), SHIRT_DK, "spine", bevel=0.3)
    # Ryder's serape, cut down into a scarf: once round the neck, one long end
    def wrap(u, v):
        th = u * 2 * math.pi
        z = 1.6 - 0.07 * v
        rx, ry = 0.15 + 0.05 * v, 0.125 + 0.045 * v
        return (rx * math.sin(th), -ry * math.cos(th) + 0.01, z + 0.02 * math.cos(th))
    rk.sheet(wrap, 56, 4, WEAVE, lambda p: [("chest", 1.0)], thick=0.035, closed_u=True, name="scarf")

    def tail(u, v):
        return (0.09 + (u - 0.5) * 0.11 + 0.02 * v, -0.165 - 0.03 * math.sin(v * 2.6), 1.55 - 0.4 * v)
    rk.sheet(tail, 6, 10, lambda u, v: WEAVE(v * 2 % 1, u), lambda p: [("chest", 1.0)] if p[2] > 1.3 else [("spine", 1.0)], thick=0.02, name="tail")
    for k in range(6):
        x = 0.09 + (k / 5 - 0.5) * 0.1
        tube([(x, -0.17, 1.15), (x, -0.17, 1.11)], 0.005, (1.0, 0.85, 0.35), "spine", verts=5)

# ---------------------------------------------------------------- arms
for s, side in ((1, "L"), (-1, "R")):
    joint("upper_arm." + side, 0.085, SKIN)
    limb("upper_arm." + side, 0.065, 0.058, SKIN)
    joint("forearm." + side, 0.06, SKIN)
    limb("forearm." + side, 0.058, 0.052, SKIN)
    if K8:
        # pajama sleeves under Dad's huge sleeves, rolled up thick at the wrist
        limb("forearm." + side, 0.064, 0.06, PJ)
        limb("upper_arm." + side, 0.104, 0.095, DADJ)
        joint("upper_arm." + side, 0.12, DADJ, scale=(1.0, 1.0, 0.85))
        limb("forearm." + side, 0.098, 0.09, DADJ, inset=0.02)
        torus(0.088, 0.034, (0.518 * s, -0.02, 0.99), DADJ_DK, "forearm." + side)
        torus(0.084, 0.028, (0.522 * s, -0.02, 1.03), DADJ_DK, "forearm." + side)
    else:
        limb("upper_arm." + side, 0.078, 0.07, SHIRT)                                # short sleeves
        joint("upper_arm." + side, 0.098, SHIRT, scale=(1.0, 1.0, 0.85))
        torus(0.072, 0.016, (0.43 * s, -0.01, 1.3), SHIRT_DK, "upper_arm." + side)
        if side == "R":
            for k in range(3):
                torus(0.06, 0.014, (-0.49 - k * 0.01, -0.01, 1.08 - k * 0.05), (0.7, 0.62, 0.48), "forearm.R", rot=(0, 0, 12))
    # bare hands: palm, fingers, thumb
    h = "hand." + side
    box((0.08, 0.055, 0.085), (0.53 * s, -0.025, 0.9), SKIN, h, bevel=0.4)
    box((0.076, 0.045, 0.07), (0.536 * s, -0.032, 0.82), SKIN, h, bevel=0.45)
    box((0.026, 0.026, 0.055), (0.49 * s, -0.06, 0.87), SKIN, h, rot=(0, -25 * s, 0), bevel=0.45)

# ---------------------------------------------------------------- hips and legs
LEG = PJ if K8 else (0.3, 0.27, 0.22)
LEG_DK = PJ_DK if K8 else (0.22, 0.2, 0.16)
box((0.33, 0.22, 0.16), (0, 0.0, 0.97), LEG, "hips", bevel=0.4)
if K14:
    torus(0.17, 0.022, (0, 0.0, 1.02), LEATHER, "hips", scale=(1.04, 0.72, 1))
    box((0.05, 0.025, 0.045), (0.02, -0.155, 1.02), BRASS, "hips", bevel=0.3)
for s, side in ((1, "L"), (-1, "R")):
    joint("thigh." + side, 0.115, LEG, scale=(1, 1, 0.9))
    limb("thigh." + side, 0.105, 0.09, LEG)
    joint("shin." + side, 0.09, LEG)
    limb("shin." + side, 0.086, 0.09, LEG)
    if K8:
        # rockets and stars on the pajama legs, cuffs bunched over the sneakers
        for z, x in [(0.78, 0.02), (0.62, -0.03), (0.4, 0.03), (0.26, -0.02)]:
            ball(0.01, (0.16 * s + x, -0.1, z), STAR, "thigh." + side if z > 0.5 else "shin." + side)
        bone = "thigh." + side
        cyl(0.012, 0.045, (0.16 * s - 0.01, -0.104, 0.7), ROCKET, bone, rot=(0, 20 * s, 0))
        cyl(0.012, 0.018, (0.16 * s - 0.004, -0.104, 0.727), ROCKET_R, bone, rot=(0, 20 * s, 0), r2=0.0)
        torus(0.088, 0.024, (0.16 * s, 0.0, 0.2), LEG_DK, "shin." + side)
        # small untied sneakers
        box((0.13, 0.24, 0.09), (0.16 * s, -0.05, 0.07), SNEAK, "foot." + side, bevel=0.45)
        box((0.14, 0.25, 0.035), (0.16 * s, -0.05, 0.02), (0.75, 0.25, 0.22), "foot." + side, bevel=0.35)
        tube([(0.16 * s, -0.11, 0.12), (0.16 * s + 0.05 * s, -0.16, 0.05), (0.16 * s + 0.07 * s, -0.2, 0.02)], 0.006, (0.95, 0.95, 0.95), "foot." + side, verts=5)
    else:
        box((0.1, 0.02, 0.09), (0.16 * s, -0.09, 0.5), PATCH if s > 0 else LEG_DK, "shin." + side, bevel=0.35)   # knee patches
        box((0.045, 0.09, 0.14), (0.16 * s + 0.09 * s, -0.01, 0.72), LEG_DK, "thigh." + side, bevel=0.35)
        box((0.15, 0.27, 0.1), (0.16 * s, -0.05, 0.075), LEATHER, "foot." + side, bevel=0.42)
        box((0.165, 0.29, 0.04), (0.16 * s, -0.05, 0.02), SOLE, "foot." + side, bevel=0.35)
        cyl(0.085, 0.14, (0.16 * s, 0.005, 0.17), LEATHER_DK, "shin." + side, r2=0.09)
        torus(0.09, 0.014, (0.16 * s, 0.005, 0.24), LEATHER, "shin." + side)

rig = kit.skeleton("PlayerRig")
kit.bind(rig, "Body")

# ---------------------------------------------------------------- animations
REST = {"upper_arm_L": (0, 0, 16), "upper_arm_R": (0, 0, -16), "forearm_L": (-12, 0, 0), "forearm_R": (-12, 0, 0)}


def m(*ds):
    out = {}
    for d in ds:
        out.update(d)
    return out


# Every clip keys every bone (and the hips position) so switching clips in
# game never leaves a limb stuck in the last clip's pose.
ALLK = [b.replace(".L", "_L").replace(".R", "_R") for b in kit.HUMAN_BONES] + ["hips_loc"]


def act(name, frames, keys, loop=True):
    f0, d0 = keys[0]
    d0 = dict(d0)
    for k in ALLK:
        d0.setdefault(k, (0, 0, 0))
    kit.action(rig, name, frames, [(f0, d0)] + list(keys[1:]), loop=loop)


act("idle", 60, [
    (0, m(REST, {"chest": (0, 0, 0), "head": (0, -6, 0), "spine": (0, 4, 0)})),
    (30, m(REST, {"chest": (-2.5, 0, 0), "head": (2, 6, 0), "spine": (0, 4, 0),
                  "upper_arm_L": (2, 0, 18), "upper_arm_R": (2, 0, -18)})),
])
# a confident pose for the wardrobe
act("pose", 72, [
    (0, m(REST, {"hips": (0, 0, 4), "spine": (0, 8, -3), "chest": (-2, 6, -2), "head": (-3, -12, 4),
                 "forearm_L": (-30, 0, 0), "thigh_L": (-6, 0, -6), "shin_L": (12, 0, 0), "thigh_R": (2, 0, 2)})),
    (36, m(REST, {"hips": (0, 0, 4), "spine": (-1, 8, -3), "chest": (-4, 6, -2), "head": (-1, -9, 4),
                  "forearm_L": (-34, 0, 0), "thigh_L": (-6, 0, -6), "shin_L": (12, 0, 0), "thigh_R": (2, 0, 2)})),
])

# Arms holding the Grub Blaster up at the shoulder: right hand on the grip,
# left hand under the barrel
AIM = {"upper_arm_R": (-62, 0, -8), "forearm_R": (-38, 0, 0), "hand_R": (8, 0, 0),
       "upper_arm_L": (-66, 0, 34), "forearm_L": (-58, 0, 0), "hand_L": (0, 0, 0),
       "chest": (0, -10, 0), "head": (0, 10, 0)}


def gait(name, frames, stride, swing, bob, arms=None, lean=4, knee=55):
    q = frames // 4
    legs = [
        {"thigh_L": (-stride, 0, 0), "shin_L": (8, 0, 0), "thigh_R": (stride * 0.8, 0, 0), "shin_R": (25, 0, 0)},
        {"thigh_L": (-stride * 0.2, 0, 0), "shin_L": (10, 0, 0), "thigh_R": (-stride * 0.2, 0, 0), "shin_R": (knee, 0, 0), "hips_loc": (0, bob, 0)},
        {"thigh_R": (-stride, 0, 0), "shin_R": (8, 0, 0), "thigh_L": (stride * 0.8, 0, 0), "shin_L": (25, 0, 0)},
        {"thigh_R": (-stride * 0.2, 0, 0), "shin_R": (10, 0, 0), "thigh_L": (-stride * 0.2, 0, 0), "shin_L": (knee, 0, 0), "hips_loc": (0, bob, 0)},
    ]
    keys = []
    for i, lg in enumerate(legs):
        d = dict(lg)
        d.setdefault("hips_loc", (0, 0, 0))
        if arms is None:
            sw = swing if i < 2 else -swing
            d["upper_arm_L"] = (sw if i % 2 == 0 else 0, 0, 14)
            d["upper_arm_R"] = (-sw if i % 2 == 0 else 0, 0, -14)
            d["forearm_L"] = (-20 - abs(swing) * 0.4, 0, 0)
            d["forearm_R"] = (-20 - abs(swing) * 0.4, 0, 0)
            d["spine"] = (lean, 5 if i < 2 else -5, 0)
        else:
            d.update(arms)
            d["spine"] = (lean, 3 if i < 2 else -3, 0)
        keys.append((i * q, d))
    act(name, frames, keys)


gait("walk", 28, 26, 24, -0.025)
gait("run", 18, 42, 45, -0.05, lean=8, knee=70)
gait("sprint", 14, 52, 60, -0.06, lean=16, knee=90)
gait("aim_walk", 28, 24, 0, -0.02, arms=AIM, lean=3)
gait("aim_run", 18, 38, 0, -0.045, arms=AIM, lean=7, knee=70)
act("aim_idle", 60, [
    (0, m(AIM, {"spine": (2, 0, 0), "thigh_L": (-6, 0, -3), "shin_L": (8, 0, 0), "thigh_R": (4, 0, 3)})),
    (30, m(AIM, {"spine": (3, 0, 0), "chest": (-1.5, -10, 0), "thigh_L": (-6, 0, -3), "shin_L": (8, 0, 0), "thigh_R": (4, 0, 3)})),
])
# shoot: a sharp kick back through the arms and chest
act("shoot", 8, [
    (0, m(AIM, {"spine": (2, 0, 0)})),
    (2, m(AIM, {"spine": (-3, 0, 0), "chest": (-6, -10, 0), "upper_arm_R": (-74, 0, -8), "forearm_R": (-30, 0, 0),
                "upper_arm_L": (-76, 0, 34), "head": (-3, 10, 0)})),
    (8, m(AIM, {"spine": (2, 0, 0)})),
], loop=False)
# jump: knees tuck and arms lift; fall: legs reach down, arms out for balance
act("jump", 8, [
    (0, m(REST, {"thigh_L": (-20, 0, 0), "shin_L": (30, 0, 0)})),
    (8, m(REST, {"thigh_L": (-50, 0, 0), "shin_L": (75, 0, 0), "thigh_R": (-18, 0, 0), "shin_R": (40, 0, 0),
                 "upper_arm_L": (-25, 0, -10), "upper_arm_R": (-25, 0, 10), "spine": (-4, 0, 0)})),
], loop=False)
act("fall", 24, [
    (0, {"thigh_L": (-28, 0, 0), "shin_L": (40, 0, 0), "thigh_R": (-8, 0, 0), "shin_R": (22, 0, 0),
         "upper_arm_L": (-10, 0, -22), "upper_arm_R": (-10, 0, 22), "forearm_L": (-25, 0, 0), "forearm_R": (-25, 0, 0)}),
    (12, {"thigh_L": (-22, 0, 0), "shin_L": (34, 0, 0), "thigh_R": (-12, 0, 0), "shin_R": (28, 0, 0),
          "upper_arm_L": (-14, 0, -28), "upper_arm_R": (-14, 0, 28), "forearm_L": (-30, 0, 0), "forearm_R": (-30, 0, 0)}),
])
CROUCH = {"hips_loc": (0, -0.3, 0), "spine": (16, 0, 0), "chest": (6, 0, 0), "head": (-18, 0, 0),
          "thigh_L": (-62, 0, -4), "shin_L": (100, 0, 0), "foot_L": (-38, 0, 0),
          "thigh_R": (-48, 0, 4), "shin_R": (96, 0, 0), "foot_R": (-48, 0, 0)}
act("land", 10, [
    (0, m(REST, {"hips_loc": (0, -0.05, 0)})),
    (3, m(REST, CROUCH, {"hips_loc": (0, -0.2, 0), "thigh_L": (-42, 0, -4), "shin_L": (70, 0, 0), "foot_L": (-28, 0, 0),
                         "thigh_R": (-36, 0, 4), "shin_R": (66, 0, 0), "foot_R": (-30, 0, 0)})),
    (10, m(REST, {"hips_loc": (0, 0, 0)})),
], loop=False)
act("crouch", 48, [
    (0, m(REST, CROUCH, {"upper_arm_L": (-12, 0, 16), "upper_arm_R": (-12, 0, -16), "forearm_L": (-40, 0, 0), "forearm_R": (-40, 0, 0)})),
    (24, m(REST, CROUCH, {"chest": (8, 0, 0), "upper_arm_L": (-12, 0, 16), "upper_arm_R": (-12, 0, -16), "forearm_L": (-40, 0, 0), "forearm_R": (-40, 0, 0)})),
])
act("crouch_aim", 48, [
    (0, m(CROUCH, AIM, {"spine": (10, 0, 0)})),
    (24, m(CROUCH, AIM, {"spine": (11, 0, 0), "chest": (-1.5, -10, 0)})),
])
cw = []
for i, (a, b) in enumerate(((-75, -48), (-56, -66), (-48, -75), (-66, -56))):
    cw.append((i * 8, m(REST, CROUCH, {"thigh_L": (a, 0, -4), "thigh_R": (b, 0, 4), "upper_arm_L": (-14, 0, 16), "upper_arm_R": (-14, 0, -16),
                                       "forearm_L": (-40, 0, 0), "forearm_R": (-40, 0, 0),
                                       "hips_loc": (0, -0.3 + (0.02 if i % 2 else 0), 0)})))
act("crouch_walk", 32, cw)
# interact: reach out with the right hand, then back
act("interact", 22, [
    (0, m(REST, {})),
    (8, m(REST, {"upper_arm_R": (-62, 0, -6), "forearm_R": (-12, 0, 0), "hand_R": (-10, 0, 0), "chest": (8, 6, 0),
                 "spine": (6, 0, 0), "head": (10, 4, 0)})),
    (13, m(REST, {"upper_arm_R": (-60, 0, -6), "forearm_R": (-18, 0, 0), "hand_R": (8, 0, 0), "chest": (8, 6, 0),
                  "spine": (6, 0, 0), "head": (10, 4, 0)})),
    (22, m(REST, {})),
], loop=False)

# ---- the opening: a scared kid at the edge of the woods
# looking around, shoulders up, arms close
NERV = {"upper_arm_L": (-6, 0, 6), "upper_arm_R": (-6, 0, -6), "forearm_L": (-30, 0, 0), "forearm_R": (-30, 0, 0),
        "chest": (4, 0, 0), "spine": (3, 0, 0)}
act("nervous", 150, [
    (0, m(REST, NERV, {"head": (6, 0, 0)})),
    (22, m(REST, NERV, {"head": (4, 32, 0), "chest": (4, 8, 0)})),
    (48, m(REST, NERV, {"head": (5, 34, 2), "chest": (4, 9, 0)})),
    (66, m(REST, NERV, {"head": (8, -4, 0)})),
    (90, m(REST, NERV, {"head": (3, -30, -2), "chest": (4, -7, 0)})),
    (118, m(REST, NERV, {"head": (4, -32, 0), "chest": (4, -8, 0)})),
])
# a startle: shoulders up, a step back, then a slow settle
act("flinch", 40, [
    (0, m(REST, {})),
    (4, m(REST, {"chest": (-10, 0, 0), "head": (-12, 8, 0), "upper_arm_L": (-24, 0, -4), "upper_arm_R": (-24, 0, 4),
                 "forearm_L": (-70, 0, 0), "forearm_R": (-70, 0, 0), "thigh_R": (12, 0, 0), "hips_loc": (0, -0.03, 0)})),
    (14, m(REST, {"chest": (-6, 0, 0), "head": (-6, 6, 0), "upper_arm_L": (-20, 0, -2), "upper_arm_R": (-20, 0, 2),
                  "forearm_L": (-64, 0, 0), "forearm_R": (-64, 0, 0), "thigh_R": (8, 0, 0)})),
    (40, m(REST, NERV, {"head": (6, 0, 0)})),
], loop=False)
# talking: small, unsure hand movements, head tipping as he asks
act("talk", 90, [
    (0, m(REST, NERV, {"head": (4, 0, 0)})),
    (18, m(REST, NERV, {"upper_arm_R": (-20, 0, -4), "forearm_R": (-58, 0, 0), "hand_R": (-14, 0, 0), "head": (-2, -6, 4), "chest": (2, -3, 0)})),
    (40, m(REST, NERV, {"upper_arm_R": (-12, 0, -6), "forearm_R": (-44, 0, 0), "head": (6, 3, -3)})),
    (62, m(REST, NERV, {"upper_arm_L": (-18, 0, 4), "forearm_L": (-54, 0, 0), "hand_L": (-10, 0, 0), "head": (0, 5, 2), "chest": (2, 3, 0)})),
])
# both hands holding the locket to his chest, head down
CLUTCH = {"upper_arm_L": (-34, 0, -16), "forearm_L": (-112, 0, 0), "hand_L": (10, 0, 0),
          "upper_arm_R": (-34, 0, 16), "forearm_R": (-112, 0, 0), "hand_R": (10, 0, 0),
          "chest": (8, 0, 0), "spine": (4, 0, 0)}
act("clutch", 150, [
    (0, m(REST, CLUTCH, {"head": (16, 0, 0)})),
    (75, m(REST, CLUTCH, {"head": (19, 4, 3), "chest": (9, 2, 0)})),
])
# reaching up to hold Guppy on his right shoulder, cheek leaning on him
HUGG = {"upper_arm_L": (-58, 0, -30), "forearm_L": (-118, 0, 0), "hand_L": (0, 0, 0),
        "upper_arm_R": (-10, 0, -4), "forearm_R": (-60, 0, 0), "head": (6, -14, -14), "chest": (4, -6, 0)}
act("hug_guppy", 150, [
    (0, m(REST, HUGG)),
    (75, m(REST, HUGG, {"head": (8, -16, -16), "chest": (5, -7, 0)})),
])
kit.export(OUT)
print("EXPORTED", OUT)
