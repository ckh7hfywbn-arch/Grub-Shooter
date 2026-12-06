"""The Grub Blaster (Dec 2026). Run: python3 build_blaster.py OUT.glb

A hand-built slinger in Ryder's tinkerer style, matched to Guppy: deep violet
painted body, brass fittings, leather-wrapped grip, scuffed steel barrel with a
flared muzzle and the teal launch ring, a glowing energy canister under the
barrel, a pressure tank and gauge, and an open brass cradle on top where Guppy
rides. A purple crystal window on the left shows the bond charge.

Laid out in the game's axes (Godot): barrel along -Z, up +Y, body centered at
the origin, grip under the back at z +0.13, Guppy's cradle on top at y ~0.12.
The muzzle point (the shot origin) is at (0, 0.01, -0.6).
"""
import sys
import os
import math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import box, ball, cyl, torus, tube

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/blaster.glb"
kit.reset()
kit.LIFT = True
B = "root"


def g(x, y, z):
    """Godot position -> Blender position."""
    return (x, -z, y)


def S(sx, sy, sz):
    """Godot box size -> Blender box size."""
    return (sx, sz, sy)


FWD = (-90, 0, 0)     # cylinder/cone axis along the barrel (Godot -Z)
RING = (90, 0, 0)     # torus around the barrel

PAINT = (0.15, 0.1, 0.26)             # deep violet paint (matte, so it never looks like plastic)
PAINT_DK = (0.07, 0.06, 0.12)
PAINT_EDGE = (0.3, 0.23, 0.42)        # worn edges
STEEL = (0.36, 0.38, 0.44, 1.0)
STEEL_DK = (0.24, 0.25, 0.3, 1.0)
BRASS = (0.72, 0.5, 0.2, 1.0)
BRASS_DK = (0.46, 0.3, 0.12, 1.0)
LEATHER = (0.42, 0.25, 0.14)
LEATHER_DK = (0.26, 0.15, 0.09)
GLASS = (0.75, 0.9, 1.0, 0.25)
TEAL = (0.2, 0.95, 1.0)
PURP = (0.75, 0.35, 1.0)
PURP_HOT = (0.95, 0.65, 1.0)
HAZARD = (1.0, 0.6, 0.15)

# ---------------------------------------------------------------- receiver
box(S(0.13, 0.13, 0.36), g(0, 0.0, -0.02), PAINT, B, bevel=0.3)
box(S(0.135, 0.05, 0.3), g(0, -0.07, -0.02), PAINT_DK, B, bevel=0.35)                 # lower frame
box(S(0.11, 0.03, 0.34), g(0, 0.07, -0.02), PAINT_EDGE, B, bevel=0.4)                 # worn top edge
for s in (1, -1):
    # side armor plate with rivets and a teal guide light
    box(S(0.012, 0.085, 0.24), g(0.069 * s, 0.0, -0.05), PAINT_DK, B, bevel=0.3)
    for z in (-0.15, -0.05, 0.05):
        for y in (-0.03, 0.03):
            ball(0.006, g(0.077 * s, y, z), BRASS, B, seg=8, rings=5)
    box(S(0.006, 0.012, 0.16), g(0.077 * s, 0.045, -0.06), TEAL, B, glow=True, bevel=0.3)
# rear cap with a brass pressure gauge
box(S(0.12, 0.12, 0.05), g(0, 0.0, 0.17), PAINT_DK, B, bevel=0.35)
# small pressure gauge on the right shoulder of the receiver, face up
cyl(0.024, 0.02, g(0.05, 0.075, 0.14), BRASS, B, verts=16)
cyl(0.019, 0.004, g(0.05, 0.086, 0.14), (0.2, 0.22, 0.26), B, verts=16)
box(S(0.003, 0.002, 0.014), g(0.053, 0.089, 0.135), TEAL, B, rot=(0, 0, 30), glow=True, bevel=0)
# hazard stripes across the back of the lower frame
for k in range(3):
    box(S(0.02, 0.05, 0.004), g(-0.03 + k * 0.03, -0.065, 0.153), HAZARD if k % 2 == 0 else PAINT_DK, B,
        rot=(0, 30, 0), bevel=0)

# rear face (what you see most in first person): recessed panel, Guppy bond meter, status light
box(S(0.1, 0.09, 0.012), g(0, -0.005, 0.197), PAINT_DK, B, bevel=0.3)
box(S(0.084, 0.024, 0.006), g(0, 0.014, 0.204), (0.05, 0.05, 0.08), B, bevel=0.2)
for k in range(4):
    box(S(0.016, 0.014, 0.004), g(-0.03 + k * 0.02, 0.014, 0.207), PURP if k < 3 else (0.25, 0.18, 0.35), B,
        glow=k < 3, bevel=0.2)
ball(0.008, g(0.03, -0.025, 0.205), TEAL, B, glow=True, seg=8, rings=5)
box(S(0.04, 0.008, 0.004), g(-0.015, -0.025, 0.205), BRASS_DK, B, bevel=0.2)
for x in (-0.045, 0.045):
    for y in (-0.045, 0.035):
        ball(0.0055, g(x, y, 0.203), BRASS, B, seg=8, rings=5)

# ---------------------------------------------------------------- barrel
cyl(0.046, 0.34, g(0, 0.01, -0.36), STEEL_DK, B, rot=FWD, verts=16)                    # inner barrel
cyl(0.056, 0.2, g(0, 0.01, -0.29), PAINT, B, rot=FWD, verts=16)                        # shroud
for k in range(4):                                                                     # cooling vents
    box(S(0.06, 0.012, 0.022), g(0, 0.064, -0.22 - k * 0.04), STEEL_DK, B, bevel=0.3)
for z in (-0.19, -0.39):
    torus(0.058, 0.011, g(0, 0.01, z), BRASS, B, rot=RING, seg=18)
# flared muzzle bell with the teal launch ring
cyl(0.05, 0.08, g(0, 0.01, -0.5), STEEL, B, rot=FWD, r2=0.075, verts=18)
torus(0.072, 0.012, g(0, 0.01, -0.54), STEEL_DK, B, rot=RING, seg=20)
torus(0.055, 0.014, g(0, 0.01, -0.548), TEAL, B, rot=RING, seg=20, glow=True)
cyl(0.045, 0.01, g(0, 0.01, -0.54), (0.05, 0.08, 0.1), B, rot=FWD, verts=18)        # dark bore
# glowing energy canister under the barrel
cyl(0.032, 0.17, g(0, -0.065, -0.3), GLASS, B, rot=FWD, verts=14)
cyl(0.024, 0.15, g(0, -0.065, -0.3), PURP, B, rot=FWD, verts=12, glow=True)
for z in (-0.215, -0.385):
    cyl(0.036, 0.02, g(0, -0.065, z), BRASS_DK, B, rot=FWD, verts=14)
box(S(0.02, 0.03, 0.03), g(0, -0.045, -0.21), PAINT_DK, B, bevel=0.3)                  # canister clamp

# ---------------------------------------------------------------- grip and trigger
box(S(0.068, 0.17, 0.085), g(0, -0.15, 0.13), LEATHER_DK, B, rot=(18, 0, 0), bevel=0.4)
for k in range(4):                                                                     # leather wrap bands
    y = -0.09 - k * 0.036
    z = 0.11 + k * 0.012
    box(S(0.074, 0.016, 0.09), g(0, y, z), LEATHER, B, rot=(18, 0, 0), bevel=0.45)
box(S(0.072, 0.02, 0.095), g(0, -0.235, 0.158), BRASS_DK, B, rot=(18, 0, 0), bevel=0.4)  # pommel cap
torus(0.04, 0.007, g(0, -0.105, 0.05), STEEL_DK, B, rot=(0, 90, 0), scale=(1, 1, 0.8), seg=14)   # trigger guard
box(S(0.012, 0.04, 0.012), g(0, -0.1, 0.05), BRASS, B, rot=(-15, 0, 0), bevel=0.4)    # trigger

# ---------------------------------------------------------------- right side: pressure tank
cyl(0.034, 0.2, g(0.09, -0.02, 0.03), BRASS, B, rot=FWD, verts=14)
for z in (-0.04, 0.1):
    torus(0.035, 0.007, g(0.09, -0.02, z), BRASS_DK, B, rot=RING, seg=14)
tube([g(0.09, -0.02, -0.07), g(0.085, -0.03, -0.12), g(0.06, -0.045, -0.16)], 0.008, COPPER := (0.86, 0.46, 0.28, 1.0), B)

# ---------------------------------------------------------------- left side: Guppy's bond crystal window
box(S(0.016, 0.06, 0.085), g(-0.074, -0.005, 0.04), BRASS_DK, B, bevel=0.35)
box(S(0.01, 0.042, 0.065), g(-0.082, -0.005, 0.04), PURP, B, glow=True, bevel=0.3)
for z in (0.0, 0.08):
    ball(0.006, g(-0.085, 0.022, z), BRASS, B, seg=8, rings=5)

# ---------------------------------------------------------------- top: Guppy's open cradle
for x in (-0.055, 0.055):
    box(S(0.02, 0.026, 0.3), g(x, 0.083, -0.04), BRASS, B, bevel=0.35)
    for z in (-0.16, -0.04, 0.08):
        box(S(0.024, 0.04, 0.02), g(x, 0.072, z), BRASS_DK, B, bevel=0.3)            # rail posts
box(S(0.09, 0.008, 0.26), g(0, 0.068, -0.04), STEEL_DK, B, bevel=0.3)                 # launch track
for k in range(5):                                                                     # track guide lights
    box(S(0.012, 0.006, 0.012), g(0, 0.073, -0.15 + k * 0.05), TEAL, B, glow=True, bevel=0.2)
box(S(0.13, 0.03, 0.022), g(0, 0.083, 0.11), BRASS, B, bevel=0.35)                    # back bumper
box(S(0.13, 0.022, 0.022), g(0, 0.08, -0.19), BRASS, B, bevel=0.35)                   # front lip

rig = kit.skeleton("BlasterRig", bones={"root": ((0, 0, 0), (0, 0.1, 0), None)})
kit.bind(rig, "Blaster")
kit.export(OUT)
