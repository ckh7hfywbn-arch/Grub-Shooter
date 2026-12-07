"""The player's parents for the opening (Dec 2026). Run: python3 build_parents.py mom|dad OUT.glb

Art Bible: hooded and wrapped so their faces stay hidden (their story stays a
mystery), travel-worn cloth, muted wine (mom) and slate (dad), lantern amber.
Quiet hints at who they were: mom's silver clasp and fitted jacket under the
cloak (an agent), dad's tool roll, heavy gloves and a wrench (a mechanic).
Shared skeleton; clips: idle, walk, kneel (down to the kid's height), talk.
"""
import sys
import os
import math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
import ryder_kit as rk
from kit import box, ball, cyl, torus, tube, limb, joint
from ryder_kit import sheet, torso_w

WHO = sys.argv[1] if len(sys.argv) > 1 else "mom"
OUT = sys.argv[2] if len(sys.argv) > 2 else "/tmp/%s.glb" % WHO
kit.reset()
kit.LIFT = True
MOM = WHO == "mom"
HUNTER = WHO == "hunter"

SKIN = (0.66, 0.46, 0.34)
SHADOW = (0.03, 0.025, 0.04)
EYE = (1.0, 0.72, 0.4)
LEATHER = (0.32, 0.2, 0.13)
LEATHER_DK = (0.2, 0.13, 0.09)
STEEL = (0.55, 0.57, 0.62, 1.0)
BRASS = (0.7, 0.5, 0.22, 1.0)
if MOM:
    CLOAK = (0.3, 0.09, 0.15)       # muted wine
    CLOAK_DK = (0.19, 0.05, 0.09)
    TRIM = (0.5, 0.32, 0.24)
    UNDER = (0.16, 0.17, 0.22)      # fitted dark jacket
    PANTS = (0.14, 0.14, 0.18)
    WRAP = (0.48, 0.4, 0.32)
elif HUNTER:
    CLOAK = (0.07, 0.075, 0.09)     # near-black field coat
    CLOAK_DK = (0.04, 0.04, 0.05)
    TRIM = (0.2, 0.21, 0.24)
    UNDER = (0.1, 0.1, 0.12)
    PANTS = (0.08, 0.08, 0.1)
    WRAP = (0.16, 0.16, 0.18)
else:
    CLOAK = (0.14, 0.19, 0.29)      # slate
    CLOAK_DK = (0.09, 0.12, 0.19)
    TRIM = (0.55, 0.45, 0.32)
    UNDER = (0.26, 0.2, 0.16)       # dark canvas work shirt
    PANTS = (0.22, 0.24, 0.2)
    WRAP = (0.42, 0.38, 0.32)
H = "head"


def mirror(fn):
    for s, side in ((1, "L"), (-1, "R")):
        fn(s, side)


# ---------------------------------------------------------------- body under the cloak
box((0.4, 0.26, 0.36), (0, 0.0, 1.38), UNDER, "chest", bevel=0.45)
box((0.34, 0.22, 0.24), (0, 0.0, 1.12), UNDER, "spine", bevel=0.45)
box((0.36, 0.24, 0.16), (0, 0.0, 0.96), PANTS, "hips", bevel=0.4)
mirror(lambda s, side: ball(0.1, (0.22 * s, 0.0, 1.5), CLOAK, "chest", scale=(1, 1, 0.85)))
cyl(0.055, 0.12, (0, 0.01, 1.62), SKIN, "neck")


def arms(s, side):
    joint("upper_arm." + side, 0.085, CLOAK)
    limb("upper_arm." + side, 0.08, 0.072, CLOAK)
    joint("forearm." + side, 0.07, CLOAK)
    limb("forearm." + side, 0.07, 0.062, CLOAK)
    # cloth wraps around the forearms, gloves
    for k in range(3):
        torus(0.066, 0.012, (0.5 * s, -0.02, 1.08 - k * 0.06), WRAP, "forearm." + side)
    hb = "hand." + side
    glove = LEATHER_DK if not MOM else LEATHER
    big = 1.0 if MOM else 1.15
    box((0.05 * big, 0.085 * big, 0.09 * big), (0.53 * s, -0.025, 0.87), glove, hb, bevel=0.45)
    for i in range(4):
        tube([(0.53 * s, -0.058 + i * 0.022, 0.83), (0.528 * s, -0.058 + i * 0.022, 0.79), (0.515 * s, -0.06 + i * 0.022, 0.77)],
             0.013 * big, glove, hb, verts=6)
    tube([(0.52 * s, -0.07, 0.88), (0.51 * s, -0.09, 0.845)], 0.014 * big, glove, hb, verts=6)
mirror(arms)


def legs(s, side):
    joint("thigh." + side, 0.11, PANTS)
    limb("thigh." + side, 0.1, 0.085, PANTS)
    joint("shin." + side, 0.085, PANTS)
    limb("shin." + side, 0.08, 0.07, PANTS)
    # wrapped boots
    sh, ft = "shin." + side, "foot." + side
    cyl(0.075, 0.26, (0.16 * s, 0.01, 0.17), LEATHER, sh, r2=0.08)
    for k in range(4):
        torus(0.079, 0.012, (0.16 * s, 0.01, 0.1 + k * 0.055), WRAP, sh, rot=(8 * (k % 2), 0, 0))
    box((0.13, 0.27, 0.11), (0.16 * s, -0.06, 0.055), LEATHER, ft, bevel=0.45)
    box((0.14, 0.28, 0.03), (0.16 * s, -0.06, 0.015), LEATHER_DK, ft, bevel=0.3)
mirror(legs)

# ---------------------------------------------------------------- cloak (travel-worn, hem band, open front)
hem = 0.42 if (MOM or HUNTER) else 0.72


def cloak_col(u, v):
    if v > 0.9:
        return CLOAK_DK
    if 0.78 < v < 0.84:
        return TRIM
    if u < 0.03 or u > 0.97:
        return TRIM
    return CLOAK


def cloak(u, v):
    z = 1.58 + (hem - 1.58) * v
    gap = 0.35 + 0.25 * v
    th = gap + (2 * math.pi - 2 * gap) * u
    rx = 0.25 + 0.13 * v + 0.02 * math.sin(th * 5) * v
    ry = 0.19 + 0.12 * v + 0.02 * math.cos(th * 4) * v
    return (rx * math.sin(th), 0.01 - ry * math.cos(th), z)


sheet(cloak, 64, 18, cloak_col, torso_w, thick=0.016, name="cloak")
# shoulder mantle / wrap layered over the top of the cloak
sheet(lambda u, v: ((0.2 + 0.1 * v) * math.sin(u * 2 * math.pi), 0.01 - (0.16 + 0.08 * v) * math.cos(u * 2 * math.pi), 1.6 - 0.16 * v),
      48, 4, lambda u, v: WRAP if v > 0.25 else TRIM, lambda p: [("chest", 1.0)], thick=0.03, closed_u=True, name="mantle")

# ---------------------------------------------------------------- hood: deep, with the face in shadow
ball(0.135, (0, 0.0, 1.8), SKIN, H, scale=(0.92, 1.0, 1.08))                      # head (hidden)
ball(0.13, (0, -0.045, 1.79), SHADOW, H, scale=(0.95, 0.75, 1.05))                # the dark inside the hood


def hood(u, v):
    # a cowl around the head, open in front; v = 0 at the rim, 1 at the crown/back
    gap = 0.55
    th = gap + (2 * math.pi - 2 * gap) * u
    rim_z = 1.62 + 0.33 * math.sin(v * math.pi / 2)
    r = 0.225 * math.cos(v * 1.32) + 0.025
    peak = 0.06 * max(0.0, math.cos(th)) * (1 - v)           # brim juts forward
    return (r * math.sin(th) * 1.05, 0.02 - r * math.cos(th) * 1.15 - peak, rim_z + 0.02 * math.cos(th))


sheet(hood, 40, 10, lambda u, v: CLOAK_DK if v < 0.12 else CLOAK, lambda p: [("head", 1.0)], thick=0.02, name="hood")
ball(0.16, (0, 0.03, 1.86), CLOAK, H, scale=(1.05, 1.1, 0.95))                    # rounded hood crown
if HUNTER:
    # a smooth, featureless pale mask: no mouth, two narrow dark slits
    MASK = (0.74, 0.76, 0.78, 1.0)
    ball(0.13, (0, -0.07, 1.78), MASK, H, scale=(0.98, 0.58, 1.0))
    mirror(lambda s, side: box((0.05, 0.02, 0.013), (0.047 * s, -0.142, 1.805), (0.02, 0.02, 0.025), H, rot=(0, 10 * s, -8 * s), bevel=0.4))
    torus(0.13, 0.03, (0, 0.0, 1.64), CLOAK_DK, "chest", scale=(1.0, 1.05, 0.8))
else:
    # face wrap: a scarf over the nose and mouth
    torus(0.12, 0.04, (0, -0.02, 1.72), WRAP, H, scale=(1.0, 1.08, 0.9))
    ball(0.08, (0, -0.12, 1.72), WRAP, H, scale=(1.2, 0.6, 0.9))
    # just a glint of eyes in the shadow, catching the lantern
    mirror(lambda s, side: ball(0.009, (0.045 * s, -0.155, 1.8), EYE, H, glow=True))

# ---------------------------------------------------------------- belts and story details
torus(0.2, 0.024, (0, -0.01, 1.0), LEATHER, "hips", scale=(1.05, 0.85, 1))
box((0.06, 0.025, 0.05), (0, -0.2, 1.0), STEEL if MOM else BRASS, "hips", bevel=0.3)
if HUNTER:
    # chest lamp housing (the light itself is added in Godot), straps and a long baton
    box((0.13, 0.07, 0.11), (0, -0.2, 1.38), (0.2, 0.21, 0.23, 1.0), "chest", bevel=0.35)
    cyl(0.045, 0.03, (0, -0.24, 1.38), (1.0, 1.0, 0.95), "chest", rot=(90, 0, 0), glow=True)
    mirror(lambda s, side: tube([(0.13 * s, -0.17, 1.56), (0.07 * s, -0.2, 1.44)], 0.014, LEATHER_DK, "chest"))
    box((0.05, 0.12, 0.12), (0.2, -0.06, 0.92), LEATHER_DK, "hips", bevel=0.4)
    cyl(0.018, 0.5, (-0.22, -0.02, 0.82), (0.15, 0.15, 0.17, 1.0), "hips", rot=(8, 0, 0))
elif MOM:
    # silver clasp at the throat and a slim holster-like pouch on the hip
    box((0.05, 0.02, 0.05), (0, -0.19, 1.56), STEEL, "chest", rot=(0, 45, 0), bevel=0.3)
    ball(0.012, (0, -0.205, 1.56), (0.9, 0.95, 1.0, 1.0), "chest")
    box((0.06, 0.12, 0.16), (-0.21, -0.04, 0.9), LEATHER_DK, "hips", bevel=0.4)
    box((0.07, 0.07, 0.06), (0.2, -0.1, 0.96), LEATHER, "hips", bevel=0.4)
else:
    # tool roll on the belt, a wrench, a pouch, and a big travel pack with a bedroll
    cyl(0.05, 0.22, (0.2, -0.08, 0.95), LEATHER, "hips", rot=(0, 90, 30))
    box((0.03, 0.012, 0.2), (-0.2, -0.13, 0.88), STEEL, "hips", rot=(0, 12, 0), bevel=0.3)
    torus(0.025, 0.008, (-0.2, -0.13, 0.98), STEEL, "hips", rot=(90, 0, 0))
    box((0.34, 0.2, 0.46), (0, 0.24, 1.3), (0.36, 0.28, 0.2), "chest", bevel=0.35)
    box((0.3, 0.06, 0.2), (0, 0.36, 1.2), (0.3, 0.22, 0.15), "chest", bevel=0.4)
    cyl(0.08, 0.42, (0, 0.24, 1.6), (0.5, 0.42, 0.3), "chest", rot=(0, 90, 0))
    mirror(lambda s, side: tube([(0.11 * s, 0.14, 1.56), (0.15 * s, -0.12, 1.5), (0.16 * s, -0.13, 1.2), (0.15 * s, 0.13, 1.08)],
                                0.018, LEATHER_DK, "chest"))
    # a small lantern hook on the pack
    torus(0.03, 0.006, (0.18, 0.3, 1.5), BRASS, "chest", rot=(90, 0, 0))

rig = kit.skeleton("ParentRig")
kit.bind(rig, "Body")

# ---------------------------------------------------------------- animation
ALLK = [b.replace(".L", "_L").replace(".R", "_R") for b in kit.HUMAN_BONES] + ["hips_loc"]
REST = {"upper_arm_L": (0, 0, 6), "upper_arm_R": (0, 0, -6), "forearm_L": (-12, 0, 0), "forearm_R": (-12, 0, 0)}


def m(*ds):
    out = {}
    for d in ds:
        out.update(d)
    return out


def act(name, frames, keys, loop=True):
    f0, d0 = keys[0]
    d0 = dict(d0)
    for k in ALLK:
        d0.setdefault(k, (0, 0, 0))
    kit.action(rig, name, frames, [(f0, d0)] + list(keys[1:]), loop=loop)


act("idle", 80, [(0, m(REST, {"head": (4, 0, 0)})), (40, m(REST, {"chest": (-2, 0, 0), "head": (6, 3, 0)}))])
q = 9
act("walk", 36, [
    (0, m(REST, {"thigh_L": (-24, 0, 0), "shin_L": (6, 0, 0), "thigh_R": (18, 0, 0), "shin_R": (24, 0, 0),
                 "upper_arm_L": (16, 0, 6), "upper_arm_R": (-16, 0, -6), "head": (4, 0, 0)})),
    (q, m(REST, {"thigh_R": (-4, 0, 0), "shin_R": (42, 0, 0), "hips_loc": (0, 0.025, 0), "head": (4, 0, 0)})),
    (2 * q, m(REST, {"thigh_R": (-24, 0, 0), "shin_R": (6, 0, 0), "thigh_L": (18, 0, 0), "shin_L": (24, 0, 0),
                     "upper_arm_L": (-16, 0, 6), "upper_arm_R": (16, 0, -6), "head": (4, 0, 0)})),
    (3 * q, m(REST, {"thigh_L": (-4, 0, 0), "shin_L": (42, 0, 0), "hips_loc": (0, 0.025, 0), "head": (4, 0, 0)})),
])
# kneel down to the kid's height, one hand reaching out
KNEEL = {"hips_loc": (0, -0.42, 0), "thigh_L": (-80, 0, 0), "shin_L": (80, 0, 0), "thigh_R": (-10, 0, 0), "shin_R": (110, 0, 0),
         "foot_R": (-30, 0, 0), "spine": (12, 0, 0), "chest": (8, 0, 0), "head": (14, 0, 0),
         "upper_arm_L": (-50, 0, -10), "forearm_L": (-30, 0, 0)}
act("kneel", 40, [(0, m(REST, {})), (20, m(REST, KNEEL)), (40, m(REST, KNEEL))], loop=False)
act("kneel_idle", 80, [(0, m(REST, KNEEL)), (40, m(REST, KNEEL, {"chest": (10, 0, 0), "head": (18, 4, 0)}))])
act("talk", 60, [
    (0, m(REST, {"upper_arm_R": (-30, 0, 10), "forearm_R": (-50, 0, 0), "head": (6, 0, 0)})),
    (20, m(REST, {"upper_arm_R": (-36, 0, 16), "forearm_R": (-62, 0, 0), "head": (2, -4, 0)})),
    (40, m(REST, {"upper_arm_R": (-28, 0, 8), "forearm_R": (-44, 0, 0), "head": (8, 3, 0)})),
])
# dad: lamp held high in the right hand
RAISE = {"upper_arm_R": (-150, 0, -14), "forearm_R": (-18, 0, 0), "head": (-2, 0, 0), "chest": (-3, 0, 0)}
act("raise", 60, [(0, m(REST, RAISE)), (30, m(REST, RAISE, {"upper_arm_R": (-146, 0, -12), "chest": (-4, 0, 0)}))])
act("raise_walk", 36, [
    (0, m(REST, RAISE, {"thigh_L": (-24, 0, 0), "shin_L": (6, 0, 0), "thigh_R": (18, 0, 0), "shin_R": (24, 0, 0), "upper_arm_L": (16, 0, 6)})),
    (q, m(REST, RAISE, {"thigh_R": (-4, 0, 0), "shin_R": (42, 0, 0), "hips_loc": (0, 0.025, 0)})),
    (2 * q, m(REST, RAISE, {"thigh_R": (-24, 0, 0), "shin_R": (6, 0, 0), "thigh_L": (18, 0, 0), "shin_L": (24, 0, 0), "upper_arm_L": (-16, 0, 6)})),
    (3 * q, m(REST, RAISE, {"thigh_L": (-4, 0, 0), "shin_L": (42, 0, 0), "hips_loc": (0, 0.025, 0)})),
])
# mom: kneeling, both hands lift a necklace over the kid's head
GIVE = {"upper_arm_L": (-82, 0, -14), "forearm_L": (-40, 0, 0), "upper_arm_R": (-82, 0, 14), "forearm_R": (-40, 0, 0), "head": (20, 0, 0)}
act("kneel_give", 60, [(0, m(REST, KNEEL)), (24, m(REST, KNEEL, GIVE)), (60, m(REST, KNEEL, GIVE))], loop=False)
# hunter: slow search, chest (and lamp) sweeping side to side
act("search", 120, [(0, m(REST, {"chest": (2, 22, 0), "head": (6, 10, 0)})), (60, m(REST, {"chest": (2, -22, 0), "head": (6, -10, 0)}))])
kit.export(OUT)
