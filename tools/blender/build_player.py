"""The player: 18, raised in the woods by Ryder, Guppy's partner.
Run: python3 build_player.py OUT.glb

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

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/player.glb"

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
    ball(0.037, (ex, -0.133, 1.832), SKIN, H, scale=(1.12, 0.62, 0.5))                # upper lid: relaxed, sure of himself
    box((0.07, 0.024, 0.022), (ex * 1.04, -0.146, 1.868), HAIR_B, H, rot=(0, -9 * s, 0), bevel=0.45)   # brows
ball(0.016, (0, -0.163, 1.775), SKIN_DK, H, scale=(0.8, 0.9, 1.3))                   # nose
tube([(-0.03, -0.151, 1.719), (-0.005, -0.155, 1.716), (0.018, -0.154, 1.719), (0.034, -0.149, 1.728)], 0.0055, LIP, H, verts=6)  # smirk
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
# goggles pushed up on the forehead, lenses resting on the quiff
sp("Goggles", torus(0.16, 0.015, (0, 0.01, 1.935), LEATHER_DK, H, rot=(-14, 0, 0), scale=(1.0, 1.08, 1)))
for s in (1, -1):
    sp("Goggles", cyl(0.038, 0.04, (0.058 * s, -0.13, 1.965), BRASS, H, rot=(-62, 0, 0)))
    sp("Goggles", cyl(0.029, 0.018, (0.058 * s, -0.147, 1.976), TEAL, H, rot=(-62, 0, 0), glow=True))
sp("Goggles", box((0.028, 0.02, 0.018), (0, -0.135, 1.965), BRASS, H, bevel=0.3))

# ---------------------------------------------------------------- torso layers
box((0.34, 0.22, 0.24), (0, 0.0, 1.16), UNDER, "spine", bevel=0.4)                 # undershirt body
box((0.36, 0.23, 0.08), (0, 0.0, 1.04), UNDER, "hips", bevel=0.4)                  # longer hem below jacket
torus(0.075, 0.018, (0, -0.01, 1.58), UNDER, "neck")                                # crew neck
box((0.38, 0.24, 0.34), (0, 0.0, 1.38), UNDER, "chest", bevel=0.4, taper=(1.1, 1.0))
# jacket: cropped, roomy, hood bunched at the back
jk(box((0.46, 0.3, 0.36), (0, 0.005, 1.37), J, "chest", bevel=0.32, taper=(1.12, 1.05)))
jk(box((0.42, 0.28, 0.14), (0, 0.0, 1.16), J, "spine", bevel=0.4))
jk(box((0.44, 0.29, 0.05), (0, 0.0, 1.1), J_SEAM, "spine", bevel=0.4))              # ribbed waistband
jk(ball(0.15, (0, 0.13, 1.6), J, "chest", scale=(1.25, 0.7, 0.7)))                  # hood down
jk(torus(0.11, 0.035, (0, 0.02, 1.58), J_SEAM, "chest", scale=(1.15, 1.1, 1)))      # collar
# open front: zipper tracks and a panel seam
for s in (1, -1):
    jk(box((0.012, 0.02, 0.4), (0.028 * s, -0.155, 1.3), J_SEAM, "chest", bevel=0.3))
    jk(box((0.012, 0.016, 0.36), (0.14 * s, -0.152, 1.33), J_LINE, "chest", bevel=0.3))
    jk(box((0.11, 0.025, 0.08), (0.11 * s, -0.155, 1.2), J_SEAM, "spine", bevel=0.3))   # hand pockets
box((0.025, 0.02, 0.38), (0.0, -0.15, 1.3), UNDER, "chest", bevel=0.3)              # shirt showing in the gap
# patch stitched on the right chest
box((0.07, 0.02, 0.06), (-0.12, -0.165, 1.44), (0.72, 0.42, 0.18), "chest", bevel=0.3)
for k in range(4):
    box((0.012, 0.022, 0.004), (-0.145 + k * 0.017, -0.168, 1.474), (0.95, 0.9, 0.8), "chest", bevel=0.2)

# capsule bandolier: left shoulder to right hip, five capsules
bp = [(0.18, -0.16, 1.54), (0.06, -0.19, 1.4), (-0.08, -0.19, 1.25), (-0.17, -0.15, 1.1)]
sp("Bandolier", tube(bp + [(-0.17, 0.12, 1.08), (0.0, 0.17, 1.3), (0.18, 0.13, 1.55)], 0.022, LEATHER, "chest"))
for k in range(5):
    t = 0.12 + k * 0.17
    x = 0.18 + (-0.35) * t
    z = 1.54 + (-0.44) * t
    y = -0.19 if 0.2 < t < 0.85 else -0.175
    # capsules stand across the strap in their loops: purple core, gunmetal caps
    sp("Bandolier", cyl(0.022, 0.07, (x, y - 0.02, z), PURPLE, "chest", rot=(0, -51, 0), glow=True))
    for e in (-1, 1):
        sp("Bandolier", cyl(0.026, 0.016, (x - e * 0.035 * 0.78, y - 0.02, z + e * 0.035 * 0.62), GUNMETAL, "chest", rot=(0, -51, 0)))
# Guppy-purple crystal clipped to the bandolier
sp("Bandolier", box((0.04, 0.03, 0.03), (0.13, -0.2, 1.47), BRASS, "chest", bevel=0.3))
sp("Bandolier", cyl(0.035, 0.09, (0.13, -0.215, 1.42), PURPLE, "chest", r2=0.0, verts=6, glow=True))
sp("Bandolier", cyl(0.035, 0.05, (0.13, -0.215, 1.48), PURPLE, "chest", rot=(180, 0, 0), r2=0.0, verts=6, glow=True))

# ---------------------------------------------------------------- arms
for s, side in ((1, "L"), (-1, "R")):
    joint("upper_arm." + side, 0.085, SKIN)
    limb("upper_arm." + side, 0.065, 0.058, SKIN)
    joint("forearm." + side, 0.06, SKIN)
    limb("forearm." + side, 0.058, 0.052, SKIN)
    # jacket sleeves (right one pushed up to the elbow)
    jk(limb("upper_arm." + side, 0.092, 0.08, J))
    jk(joint("upper_arm." + side, 0.11, J, scale=(1.0, 1.0, 0.85)))
    if side == "L":
        jk(limb("forearm." + side, 0.082, 0.075, J, inset=0.02))
        jk(torus(0.078, 0.02, (0.52, -0.02, 0.98), J_SEAM, "forearm.L"))           # cuff
    else:
        jk(torus(0.085, 0.032, (-0.465, 0.0, 1.2), J_SEAM, "upper_arm.R"))          # rolled sleeve
        # cloth wrap on the bare forearm
        for k in range(3):
            torus(0.06, 0.014, (-0.49 - k * 0.01, -0.01, 1.08 - k * 0.05), (0.7, 0.62, 0.48), "forearm.R", rot=(0, 0, 12))
    # fingerless gloves: palm block, finger stubs, bare fingertips, thumb
    h = "hand." + side
    sp("Gloves", box((0.085, 0.06, 0.09), (0.53 * s, -0.025, 0.9), GLOVE, h, bevel=0.35))
    sp("Gloves", torus(0.05, 0.016, (0.525 * s, -0.022, 0.95), GLOVE, h))
    sp("Gloves", box((0.08, 0.05, 0.04), (0.535 * s, -0.03, 0.84), GLOVE, h, bevel=0.35))
    box((0.078, 0.045, 0.035), (0.537 * s, -0.035, 0.805), SKIN, h, bevel=0.45)     # fingertips
    sp("Gloves", box((0.028, 0.028, 0.06), (0.49 * s, -0.06, 0.87), GLOVE, h, rot=(0, -25 * s, 0), bevel=0.4))
    box((0.07, 0.012, 0.014), (0.535 * s, -0.058, 0.86), PURPLE if side == "R" else GUNMETAL, h, bevel=0.3, glow=(side == "R"))
# left forearm: salvaged wrist gauntlet with a teal screen
box((0.09, 0.1, 0.12), (0.5, -0.02, 1.04), GUNMETAL, "forearm.L", rot=(0, 0, 10), bevel=0.3)
box((0.06, 0.012, 0.07), (0.505, -0.075, 1.045), TEAL, "forearm.L", rot=(0, 0, 10), bevel=0.3, glow=True)
cyl(0.012, 0.05, (0.555, -0.02, 1.09), METAL, "forearm.L", rot=(0, 90, 0))
# left shoulder: scrap plate, layered and strapped
sp("Shoulder", ball(0.118, (0.345, 0.0, 1.545), RUST, "upper_arm.L", scale=(1.12, 1.18, 0.62), rot=(0, -24, 0)))
sp("Shoulder", ball(0.1, (0.405, 0.0, 1.47), GUNMETAL, "upper_arm.L", scale=(0.95, 1.1, 0.55), rot=(0, -42, 0)))
sp("Shoulder", torus(0.118, 0.01, (0.345, 0.0, 1.545), LEATHER_DK, "upper_arm.L", scale=(1.12, 1.18, 1), rot=(0, -24, 0)))
for y in (-0.07, 0.07):
    sp("Shoulder", ball(0.012, (0.33, y, 1.605), BRASS, "upper_arm.L"))
sp("Shoulder", tube([(0.27, -0.13, 1.5), (0.42, -0.1, 1.44), (0.45, 0.1, 1.44), (0.27, 0.13, 1.5)], 0.012, LEATHER_DK, "upper_arm.L"))

# ---------------------------------------------------------------- belt and hips
sp("Pants", box((0.33, 0.22, 0.16), (0, 0.0, 0.97), PANTS, "hips", bevel=0.4))
sp("Belt", torus(0.17, 0.024, (0, 0.0, 1.02), LEATHER, "hips", scale=(1.04, 0.72, 1)))
sp("Belt", box((0.06, 0.025, 0.05), (0.02, -0.155, 1.02), BRASS, "hips", bevel=0.3))
sp("Belt", box((0.08, 0.06, 0.08), (0.14, -0.1, 0.99), LEATHER, "hips", bevel=0.35))          # pouch
sp("Belt", box((0.06, 0.05, 0.07), (0.2, -0.04, 0.99), LEATHER_DK, "hips", bevel=0.35))
# small satchel on the right hip (the old sling bag, now belt-hung)
sp("Bag", box((0.15, 0.08, 0.13), (-0.2, 0.0, 0.93), LEATHER, "hips", bevel=0.35))
sp("Bag", box((0.15, 0.085, 0.05), (-0.2, -0.005, 0.98), LEATHER_DK, "hips", bevel=0.35))
sp("Bag", cyl(0.014, 0.02, (-0.2, -0.05, 0.96), BRASS, "hips", rot=(90, 0, 0)))

# ---------------------------------------------------------------- legs
for s, side in ((1, "L"), (-1, "R")):
    sp("Pants", joint("thigh." + side, 0.115, PANTS, scale=(1, 1, 0.9)))
    sp("Pants", limb("thigh." + side, 0.105, 0.088, PANTS))
    sp("Pants", joint("shin." + side, 0.09, PANTS))
    sp("Pants", limb("shin." + side, 0.084, 0.105, PANTS))                         # loose flare toward the boot
    sp("Pants", box((0.045, 0.1, 0.16), (0.16 * s + 0.09 * s, -0.01, 0.72), PANTS_DK, "thigh." + side, bevel=0.35))   # cargo pocket
    sp("Pants", box((0.18, 0.012, 0.012), (0.16 * s, 0.0, 0.6), PANTS_DK, "thigh." + side, bevel=0.3))              # seam line
    # knee plate: worn metal over a strap
    sp("Knees", box((0.13, 0.05, 0.15), (0.16 * s, -0.095, 0.5), METAL, "shin." + side, rot=(-6, 0, 0), bevel=0.4))
    sp("Knees", box((0.09, 0.02, 0.06), (0.16 * s, -0.12, 0.5), GUNMETAL, "shin." + side, bevel=0.3))
    sp("Knees", torus(0.092, 0.012, (0.16 * s, 0.0, 0.47), LEATHER_DK, "shin." + side))
    # worn high-top boots (the sole stays dark whatever the boot color)
    sp("Boots", box((0.15, 0.27, 0.1), (0.16 * s, -0.05, 0.075), BOOT, "foot." + side, bevel=0.42))
    box((0.165, 0.29, 0.04), (0.16 * s, -0.05, 0.02), SOLE, "foot." + side, bevel=0.35)
    sp("Boots", box((0.13, 0.08, 0.06), (0.16 * s, -0.16, 0.06), TOE, "foot." + side, bevel=0.45))
    sp("Boots", cyl(0.085, 0.16, (0.16 * s, 0.005, 0.18), BOOT_DK, "shin." + side, r2=0.09))
    for k in range(3):
        box((0.07, 0.012, 0.01), (0.16 * s, -0.09, 0.12 + k * 0.035), (0.88, 0.85, 0.8), "foot." + side, bevel=0.3)   # laces
    sp("Boots", torus(0.092, 0.015, (0.16 * s, 0.005, 0.26), BOOT, "shin." + side))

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
# low ready: blaster held across the body, muzzle to the floor (for talking
# to people without pointing it at them)
READY = {"upper_arm_R": (-22, 0, -14), "forearm_R": (-46, 0, 0), "hand_R": (40, 0, 0),
         "upper_arm_L": (-38, 0, 30), "forearm_L": (-62, 0, 0), "hand_L": (10, 0, 0),
         "chest": (0, -14, 0), "head": (0, 12, 0)}
act("ready", 72, [
    (0, m(READY, {"spine": (1, 0, 0), "thigh_L": (-5, 0, -3), "shin_L": (7, 0, 0), "thigh_R": (3, 0, 3)})),
    (36, m(READY, {"spine": (2.5, 0, 0), "chest": (-2, -14, 0), "upper_arm_R": (-24, 0, -14),
                   "thigh_L": (-5, 0, -3), "shin_L": (7, 0, 0), "thigh_R": (3, 0, 3)})),
])
gait("ready_walk", 28, 24, 0, -0.022, arms=READY, lean=3)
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

kit.export(OUT)
print("EXPORTED", OUT)
