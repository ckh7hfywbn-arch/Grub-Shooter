"""Grub Grabber Raider (grunt). Run: python3 build_raider.py OUT.glb

Top-heavy scavenger: gunmetal jumpsuit, hazard-orange vest, mismatched scrap
shoulder plates, utility belt, big boots, a Grub cannon built onto the right
forearm, a grabber claw on the left hand and a cage pack of stolen Grubs.
Three mask variants (Mask_A gas mask, Mask_B welder visor, Mask_C cyclops
rebreather) ship as separate meshes so each crew member can wear a different one.
"""
import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import box, ball, cyl, torus, tube, limb, joint, stripes

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/raider.glb"

# Palette (sRGB). 4th value = gloss.
SUIT = (0.44, 0.45, 0.49)
SUIT_DK = (0.3, 0.3, 0.35)
VEST = (0.96, 0.56, 0.12)
HAZ = (0.1, 0.09, 0.12)
RUST = (0.74, 0.4, 0.17, 0.4)
METAL = (0.62, 0.64, 0.7, 1.0)
METAL_DK = (0.4, 0.42, 0.48, 1.0)
LEATHER = (0.5, 0.31, 0.18)
CLOTH = (0.7, 0.6, 0.44)
BOOT = (0.28, 0.22, 0.2)
BRASS = (0.85, 0.6, 0.25, 1.0)
GLOW = (1.0, 0.48, 0.1)
GRUB_A = (0.36, 0.22, 0.12)
GRUB_B = (0.2, 0.45, 0.3)

kit.reset()

# ---------------------------------------------------------------- legs
for s, side in ((1, "L"), (-1, "R")):
    limb("thigh." + side, 0.15, 0.12, SUIT)
    joint("thigh." + side, 0.15, SUIT_DK, scale=(1, 1, 0.9))
    joint("shin." + side, 0.125, SUIT_DK)
    limb("shin." + side, 0.12, 0.1, SUIT)
    # knee pad: scrap plate
    box((0.19, 0.07, 0.2), (0.16 * s, -0.12, 0.48), RUST, "shin." + side, rot=(-8, 0, 0), bevel=0.3)
    # shin wraps
    for k in range(3):
        torus(0.11, 0.02, (0.16 * s, 0.008, 0.22 + k * 0.07), CLOTH, "shin." + side, rot=(0, 0, k * 20))
    # tactical boot: chunky, toe cap, thick sole
    box((0.22, 0.36, 0.18), (0.16 * s, -0.07, 0.1), BOOT, "foot." + side, bevel=0.35)
    box((0.24, 0.39, 0.06), (0.16 * s, -0.07, 0.03), (0.08, 0.07, 0.07), "foot." + side, bevel=0.3)
    box((0.19, 0.12, 0.12), (0.16 * s, -0.21, 0.11), METAL_DK, "foot." + side, bevel=0.4)
    torus(0.11, 0.026, (0.16 * s, 0.0, 0.19), BOOT, "foot." + side)

# ---------------------------------------------------------------- hips and belt
box((0.4, 0.26, 0.22), (0, 0, 0.98), SUIT_DK, "hips", bevel=0.35)
torus(0.2, 0.03, (0, 0, 1.03), LEATHER, "hips", scale=(1.05, 0.72, 1))
box((0.09, 0.03, 0.07), (0, -0.16, 1.03), BRASS, "hips", bevel=0.3)
for x, w in ((0.16, 0.09), (-0.13, 0.07), (0.22, 0.06)):
    box((w, 0.07, 0.09), (x, -0.13, 0.98), LEATHER, "hips", bevel=0.3)
box((0.08, 0.12, 0.14), (-0.22, 0.02, 0.97), LEATHER, "hips", bevel=0.3)   # side pouch
cyl(0.03, 0.12, (-0.22, -0.02, 1.08), METAL, "hips")                        # tool handle
# hanging cloth flap at the back
box((0.26, 0.03, 0.22), (0, 0.15, 0.88), CLOTH, "hips", rot=(8, 0, 0), bevel=0.2)

# ---------------------------------------------------------------- torso
box((0.36, 0.26, 0.24), (0, 0, 1.16), SUIT, "spine", bevel=0.35)
box((0.6, 0.38, 0.4), (0, 0.01, 1.4), SUIT, "chest", bevel=0.3, taper=(1.15, 1.05))
# hazard vest: front panel + back panel + stripe band
box((0.5, 0.06, 0.34), (0, -0.17, 1.38), VEST, "chest", bevel=0.25, taper=(1.12, 1.0))
box((0.54, 0.06, 0.34), (0, 0.18, 1.4), VEST, "chest", bevel=0.25, taper=(1.1, 1.0))
stripes((0, -0.205, 1.27), (0.46, 0.02, 0.07), HAZ, VEST, "chest", count=7)
# crew patch on the chest: glowing cage icon
box((0.09, 0.02, 0.09), (0.13, -0.21, 1.46), HAZ, "chest", bevel=0.2)
box((0.05, 0.02, 0.05), (0.13, -0.222, 1.46), GLOW, "chest", bevel=0.2, glow=True)
# harness straps over the shoulders (they hold the cage pack)
for s in (1, -1):
    tube([(0.16 * s, -0.21, 1.26), (0.17 * s, -0.2, 1.52), (0.16 * s, -0.05, 1.62), (0.16 * s, 0.17, 1.55), (0.16 * s, 0.22, 1.3)], 0.022, LEATHER, "chest")
    box((0.05, 0.02, 0.04), (0.165 * s, -0.215, 1.36), BRASS, "chest", bevel=0.2)

# ---------------------------------------------------------------- neck, hood
cyl(0.075, 0.12, (0, 0.0, 1.62), SUIT_DK, "neck")
torus(0.11, 0.045, (0, 0.0, 1.6), CLOTH, "neck", scale=(1, 1, 0.9))          # scarf wrap
box((0.08, 0.03, 0.18), (0.07, -0.1, 1.5), CLOTH, "chest", rot=(10, 0, 12), bevel=0.2)   # scarf tail
ball(0.2, (0, 0.03, 1.83), SUIT_DK, "head", scale=(1.0, 1.05, 1.06))        # hood
ball(0.18, (0, 0.06, 1.94), (0.42, 0.24, 0.16), "head", scale=(1, 1, 0.55))     # beanie top
torus(0.18, 0.03, (0, 0.06, 1.9), (0.34, 0.19, 0.13), "head")

# ---------------------------------------------------------------- mask variants (separate meshes)
def mask(tag):
    start = len(kit._parts)
    return start


def tag_from(start, name):
    for o in kit._parts[start:]:
        o["split"] = name


# A: gas mask, twin filters, round orange lenses
st = len(kit._parts)
ball(0.17, (0, -0.1, 1.8), METAL_DK, "head", scale=(0.95, 0.8, 0.95))
cyl(0.065, 0.12, (0, -0.23, 1.74), METAL_DK, "head", rot=(90, 0, 0), r2=0.05)
cyl(0.055, 0.02, (0, -0.295, 1.74), METAL, "head", rot=(90, 0, 0))
for s in (1, -1):
    cyl(0.05, 0.1, (0.12 * s, -0.17, 1.71), METAL, "head", rot=(90, 0, 35 * s), r2=0.045)
    cyl(0.044, 0.03, (0.07 * s, -0.22, 1.85), METAL, "head", rot=(90, 0, 0))
    cyl(0.036, 0.02, (0.07 * s, -0.235, 1.85), GLOW, "head", rot=(90, 0, 0), glow=True)
tag_from(st, "Mask_A")
# B: welder visor, one glowing slit, breathing hose to the chest
st = len(kit._parts)
box((0.34, 0.14, 0.27), (0, -0.14, 1.81), RUST, "head", bevel=0.25)
box((0.24, 0.02, 0.04), (0, -0.215, 1.84), GLOW, "head", bevel=0.3, glow=True)
for s in (1, -1):
    cyl(0.035, 0.05, (0.18 * s, -0.08, 1.81), METAL, "head", rot=(0, 90, 0))
box((0.12, 0.08, 0.07), (0, -0.17, 1.71), METAL_DK, "head", bevel=0.3)
tube([(0, -0.19, 1.7), (0.05, -0.23, 1.62), (0.1, -0.22, 1.52)], 0.022, (0.12, 0.12, 0.14), "head")
tag_from(st, "Mask_B")
# C: cyclops rebreather, one big lens, jaw grill, antenna
st = len(kit._parts)
ball(0.18, (0, -0.08, 1.81), (0.42, 0.45, 0.4, 1.0), "head", scale=(0.92, 0.85, 1.0))
cyl(0.075, 0.06, (0, -0.22, 1.85), METAL, "head", rot=(90, 0, 0))
cyl(0.06, 0.02, (0, -0.255, 1.85), GLOW, "head", rot=(90, 0, 0), glow=True)
box((0.18, 0.09, 0.08), (0, -0.17, 1.71), METAL_DK, "head", bevel=0.3)
for k in range(4):
    box((0.012, 0.02, 0.06), (-0.054 + k * 0.036, -0.215, 1.71), (0.08, 0.08, 0.09), "head", bevel=0.2)
cyl(0.01, 0.22, (0.12, 0.02, 2.0), METAL, "head", rot=(0, -15, 0))
ball(0.022, (0.15, 0.02, 2.1), GLOW, "head", glow=True)
tag_from(st, "Mask_C")

# ---------------------------------------------------------------- arms
for s, side in ((1, "L"), (-1, "R")):
    joint("upper_arm." + side, 0.135, SUIT)
    limb("upper_arm." + side, 0.115, 0.1, SUIT)
    joint("forearm." + side, 0.105, SUIT_DK)
    limb("forearm." + side, 0.1, 0.095, SUIT)
# Left shoulder: big spiked scrap pauldron
box((0.24, 0.26, 0.1), (0.38, 0.0, 1.62), RUST, "upper_arm.L", rot=(0, -25, 0), bevel=0.3)
box((0.2, 0.22, 0.06), (0.43, 0.0, 1.53), METAL_DK, "upper_arm.L", rot=(0, -40, 0), bevel=0.3)
for k in range(3):
    cyl(0.03, 0.12, (0.33 + k * 0.05, -0.06 + k * 0.06, 1.7 - k * 0.025), METAL, "upper_arm.L", rot=(0, -25, 0), r2=0.0, verts=6)
# Right shoulder: smaller strapped plate
box((0.2, 0.22, 0.07), (-0.37, 0.0, 1.6), METAL_DK, "upper_arm.R", rot=(0, 25, 0), bevel=0.3)
tube([(-0.3, -0.1, 1.55), (-0.42, -0.1, 1.48)], 0.015, LEATHER, "upper_arm.R")
# Left hand: grabber claw
box((0.15, 0.15, 0.13), (0.52, -0.02, 0.9), METAL_DK, "hand.L", bevel=0.3)
ball(0.07, (0.53, -0.02, 0.83), METAL, "hand.L")
for a, off in ((0, (0.0, -0.05)), (120, (0.045, 0.03)), (240, (-0.045, 0.03))):
    tube([(0.53 + off[0], -0.02 + off[1], 0.84), (0.54 + off[0] * 1.6, -0.02 + off[1] * 1.6, 0.76), (0.54 + off[0] * 0.8, -0.02 + off[1] * 0.8, 0.7)], 0.022, METAL, "hand.L", verts=6)
torus(0.075, 0.018, (0.5, -0.02, 0.98), BRASS, "forearm.L")
# Right forearm: the Grub cannon
box((0.2, 0.21, 0.32), (-0.5, -0.02, 1.0), RUST, "forearm.R", bevel=0.25)
cyl(0.1, 0.36, (-0.53, -0.03, 0.78), METAL_DK, "forearm.R", r2=0.11)
torus(0.105, 0.025, (-0.535, -0.03, 0.62), GLOW, "forearm.R", glow=True)
cyl(0.075, 0.02, (-0.535, -0.03, 0.6), (0.05, 0.03, 0.02), "forearm.R")
cyl(0.045, 0.18, (-0.63, -0.12, 1.02), GLOW, "forearm.R", glow=True)       # energy cell
for z in (0.95, 1.1):
    torus(0.05, 0.014, (-0.63, -0.12, z), METAL, "forearm.R")
tube([(-0.6, -0.11, 1.1), (-0.55, -0.05, 1.22), (-0.45, 0.0, 1.3)], 0.012, (0.12, 0.12, 0.14), "forearm.R")

# ---------------------------------------------------------------- cage pack
P = "pack"
box((0.4, 0.06, 0.06), (0, 0.24, 1.6), METAL_DK, P, bevel=0.3)
box((0.4, 0.06, 0.06), (0, 0.24, 1.18), METAL_DK, P, bevel=0.3)
box((0.4, 0.3, 0.04), (0, 0.38, 1.16), RUST, P, bevel=0.3)
box((0.4, 0.3, 0.04), (0, 0.38, 1.62), RUST, P, bevel=0.3)
for x in (-0.19, -0.095, 0.0, 0.095, 0.19):
    cyl(0.012, 0.44, (x, 0.53, 1.39), METAL, P, verts=6)
for y in (0.28, 0.4):
    for x in (-0.19, 0.19):
        cyl(0.012, 0.44, (x, y, 1.39), METAL, P, verts=6)
# stolen Grubs inside
for gx, col, trim in ((-0.08, GRUB_A, (1.0, 0.5, 0.12)), (0.09, GRUB_B, (0.4, 1.0, 0.5))):
    ball(0.075, (gx, 0.4, 1.27), col, P, scale=(1, 1.2, 0.85))
    ball(0.06, (gx, 0.32, 1.3), col, P)
    torus(0.066, 0.012, (gx, 0.37, 1.27), trim, P, rot=(90, 0, 0), glow=True)
    for e in (-0.025, 0.025):
        ball(0.018, (gx + e, 0.27, 1.32), (0.95, 0.95, 1.0), P)
# power cell and antenna on top
cyl(0.05, 0.14, (0.1, 0.38, 1.71), GLOW, P, glow=True)
torus(0.055, 0.014, (0.1, 0.38, 1.66), METAL, P)
torus(0.055, 0.014, (0.1, 0.38, 1.76), METAL, P)
cyl(0.008, 0.3, (-0.14, 0.32, 1.78), METAL, P)
ball(0.02, (-0.14, 0.32, 1.93), GLOW, P, glow=True)

# ---------------------------------------------------------------- proportions
# Shorter legs: squash everything between the ankles and the hips, slide the
# upper body down with it. Feet stay planted; the game rescales him to height.
LEG_K = 0.85
ANKLE, HIP = 0.1, 0.92


def _squash_z(z):
    if z <= ANKLE:
        return z
    if z <= HIP:
        return ANKLE + (z - ANKLE) * LEG_K
    return z - (HIP - ANKLE) * (1 - LEG_K)


from mathutils import Vector as _V
for _o in kit._parts:
    _mw = _o.matrix_world.copy()
    _inv = _mw.inverted()
    for _v in _o.data.vertices:
        _w = _mw @ _v.co
        _w.z = _squash_z(_w.z)
        _v.co = _inv @ _w
_BONES = {n: (tuple(_V(h)[:2]) + (_squash_z(h[2]),), tuple(_V(t)[:2]) + (_squash_z(t[2]),), par)
          for n, (h, t, par) in kit.HUMAN_BONES.items()}
rig = kit.skeleton("RaiderRig", bones=_BONES)
kit.bind(rig, "Body")

# ---------------------------------------------------------------- animations
# Axes (checked): arms/legs pointing down: X- swings forward. Spine/head:
# X+ leans forward, Y twists. Right arm Z+ lifts it out to the side.
AIM = {"upper_arm_R": (-78, 0, 8), "forearm_R": (-8, 0, 0), "spine": (6, 0, 0), "chest": (2, -12, 0),
       "upper_arm_L": (-22, 0, -10), "forearm_L": (-35, 0, 0), "head": (-4, 10, 0)}


def merge(*ds):
    out = {}
    for d in ds:
        out.update(d)
    return out


kit.action(rig, "idle", 48, [
    (0, {"chest": (0, 0, 0), "head": (0, -8, 0), "upper_arm_L": (0, 0, -6), "upper_arm_R": (0, 0, 6)}),
    (24, {"chest": (-3, 0, 0), "head": (2, 10, 0), "upper_arm_L": (0, 0, -9), "upper_arm_R": (0, 0, 9)}),
])
kit.action(rig, "aim_idle", 40, [
    (0, merge(AIM, {"chest": (2, -12, 0)})),
    (20, merge(AIM, {"chest": (-1, -12, 0), "upper_arm_R": (-80, 0, 8)})),
])


def walk(name, frames, stride, arm_swing, aim, bob):
    q = frames // 4
    legs = [
        {"thigh_L": (-stride, 0, 0), "shin_L": (8, 0, 0), "thigh_R": (stride * 0.8, 0, 0), "shin_R": (25, 0, 0), "foot_R": (-10, 0, 0)},
        {"thigh_L": (-stride * 0.2, 0, 0), "shin_L": (10, 0, 0), "thigh_R": (-stride * 0.2, 0, 0), "shin_R": (55, 0, 0), "hips_loc": (0, bob, 0)},
        {"thigh_R": (-stride, 0, 0), "shin_R": (8, 0, 0), "thigh_L": (stride * 0.8, 0, 0), "shin_L": (25, 0, 0), "foot_L": (-10, 0, 0)},
        {"thigh_R": (-stride * 0.2, 0, 0), "shin_R": (10, 0, 0), "thigh_L": (-stride * 0.2, 0, 0), "shin_L": (55, 0, 0), "hips_loc": (0, bob, 0)},
    ]
    keys = []
    for i, lg in enumerate(legs):
        d = dict(lg)
        sw = arm_swing if i in (0, 1) else -arm_swing
        d["upper_arm_L"] = (sw if i % 2 == 0 else 0, 0, -6)
        d["upper_arm_R"] = (-sw if i % 2 == 0 else 0, 0, 6)
        d["spine"] = (5, 4 if i < 2 else -4, 0)
        if aim:
            d = merge(d, AIM)
            d["upper_arm_L"] = (-22 + (sw * 0.5 if i % 2 == 0 else 0), 0, -10)
        keys.append((i * q, d))
    kit.action(rig, name, frames, keys)


# Locomotion: the shared smooth gait (heel-toe roll, hip sway and twist,
# shoulders countering). Aimed moves keep the blaster arm on target while
# he strafes and backs off; the old 4-pose walk() above is kept for reference.
RREST = {"upper_arm_L": (0, 0, -6), "upper_arm_R": (0, 0, 6), "forearm_L": (-10, 0, 0), "forearm_R": (-10, 0, 0)}
ALLB = [b.replace(".L", "_L").replace(".R", "_R") for b in kit.HUMAN_BONES] + ["hips_loc"]


def ract(name, frames, keys, loop=True):
    """Every bone keyed, so a walk never leaves a foot bent in the idle."""
    f0, d0 = keys[0]
    d0 = dict(d0)
    for k in ALLB:
        d0.setdefault(k, (0, 0, 0))
    kit.action(rig, name, frames, [(f0, d0)] + list(keys[1:]), loop=loop)


RW = dict(stride=27, swing=22, bob=0.03, lean=5, knee=62)
RR = dict(stride=42, swing=40, bob=0.05, lean=10, knee=100, twist=9, run=True)
RAW = dict(stride=25, bob=0.025, lean=4, knee=58, arms=AIM)
RAR = dict(stride=38, bob=0.04, lean=8, knee=92, twist=6, run=True, arms=AIM)
kit.gait(ract, "walk", 28, RREST, **RW)
kit.gait(ract, "run", 18, RREST, **RR)
kit.gait(ract, "aim_walk", 28, RREST, **RAW)
kit.gait(ract, "aim_run", 18, RREST, **RAR)
for _b, _f, _kw in (("aim_walk", 28, RAW), ("aim_run", 18, RAR)):
    _side = dict(_kw, stride=_kw["stride"] * 0.8)
    kit.gait(ract, _b + "_l", _f, RREST, strafe=90, **_side)
    kit.gait(ract, _b + "_r", _f, RREST, strafe=-90, **_side)
    kit.gait(ract, _b + "_back", _f, RREST, back=True, **dict(_kw, stride=_kw["stride"] * 0.85))
LOCO = ["walk", "run", "aim_walk", "aim_run"] + [b + d for b in ("aim_walk", "aim_run") for d in ("_l", "_r", "_back")]

kit.action(rig, "shoot", 10, [
    (0, AIM),
    (2, merge(AIM, {"upper_arm_R": (-96, 0, 8), "forearm_R": (-2, 0, 0), "spine": (-2, 0, 0), "chest": (-4, -14, 0), "head": (-8, 10, 0)})),
    (6, merge(AIM, {"upper_arm_R": (-84, 0, 8)})),
    (10, AIM),
], loop=False)
kit.action(rig, "hit", 12, [
    (0, AIM),
    (3, {"spine": (-16, 0, 6), "chest": (-10, 8, 0), "head": (-18, -10, 0), "upper_arm_R": (-30, 0, 30), "upper_arm_L": (-20, 0, -35), "forearm_L": (-40, 0, 0)}),
    (12, AIM),
], loop=False)
kit.action(rig, "death", 30, [
    (0, AIM),
    (8, {"spine": (-25, 0, 0), "head": (-20, 0, 0), "upper_arm_R": (-60, 0, 50), "upper_arm_L": (-60, 0, -50), "thigh_L": (-20, 0, 0), "thigh_R": (-10, 0, 0), "shin_L": (40, 0, 0), "shin_R": (50, 0, 0), "hips_loc": (0, -0.15, 0)}),
    (20, {"hips": (-85, 0, 0), "spine": (-5, 0, 0), "head": (-10, 20, 0), "upper_arm_R": (-150, 0, 40), "upper_arm_L": (-140, 0, -40), "thigh_L": (8, 0, 0), "thigh_R": (-6, 0, 0), "shin_L": (25, 0, 0), "shin_R": (10, 0, 0), "hips_loc": (0, -0.7, -0.55)}),
    (30, {"hips": (-90, 0, 0), "spine": (0, 0, 0), "head": (-5, 25, 0), "upper_arm_R": (-160, 0, 45), "upper_arm_L": (-150, 0, -45), "thigh_L": (10, 0, 6), "thigh_R": (-4, 0, -4), "shin_L": (30, 0, 0), "shin_R": (12, 0, 0), "hips_loc": (0, -0.76, -0.6)}),
], loop=False)

import json
json.dump(kit.measure_speeds(rig, LOCO), open(OUT + ".speeds.json", "w"), indent=1)
kit.export(OUT)
print("EXPORTED", OUT)
