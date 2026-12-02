"""Ryder, final (approved Dec 2, 2026): Field Professor look with the brass pod pack.
Run: python3 build_ryder.py OUT.glb   (geometry lives in ryder_design.py, direction 4)

Long canvas field coat over a henley, woven serape slung across the chest,
work gloves, rolled pants, wool socks in trail sandals, brass goggles with a
loupe, wild swept-back white hair and a spade beard. Round brass pod pack with
porthole windows onto his glowing brew, a dish antenna and a folding claw arm.
His sleepy old Grub naps on top of his head on its own bone ("grub").
Clips: idle, walk, talk, think, wave, laugh, point, give, nod.
"""
import sys
import os
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/ryder.glb"
sys.argv = [sys.argv[0], "4", OUT]
RYDER_FINAL = True
exec(open(os.path.join(HERE, "ryder_design.py")).read())

import kit

ALLK = [b.replace(".L", "_L").replace(".R", "_R") for b in BONES] + ["hips_loc"]
REST = {"upper_arm_L": (0, 0, 4), "upper_arm_R": (0, 0, -4), "forearm_L": (-14, 0, 0), "forearm_R": (-14, 0, 0)}
UP = {"brow_L": (-10, 0, 0), "brow_R": (-10, 0, 0)}            # brows lifted (interested)
WRY = {"brow_L": (-14, 0, -6), "brow_R": (4, 0, 4)}            # one up, one down (wry)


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


# comfy breathing; his Grub's sleepy breath on top
act("idle", 72, [
    (0, m(REST, {"head": (0, -4, 2), "grub": (0, 0, 0)})),
    (36, m(REST, {"spine": (-2, 0, 0), "chest": (-3, 0, 0), "head": (-3, 4, -2), "grub": (-7, 0, 0),
                  "upper_arm_L": (2, 0, 6), "upper_arm_R": (2, 0, -6)})),
])
# a waddle: short steps, hips and shoulders sway
q = 8
act("walk", 32, [
    (0, m(REST, {"thigh_L": (-22, 0, 0), "shin_L": (6, 0, 0), "thigh_R": (16, 0, 0), "shin_R": (22, 0, 0),
                 "hips": (0, 6, 0), "chest": (0, -5, 0), "upper_arm_L": (16, 0, 6), "upper_arm_R": (-16, 0, -6)})),
    (q, m(REST, {"thigh_R": (-4, 0, 0), "shin_R": (40, 0, 0), "hips_loc": (0, 0.03, 0)})),
    (2 * q, m(REST, {"thigh_R": (-22, 0, 0), "shin_R": (6, 0, 0), "thigh_L": (16, 0, 0), "shin_L": (22, 0, 0),
                     "hips": (0, -6, 0), "chest": (0, 5, 0), "upper_arm_L": (-16, 0, 6), "upper_arm_R": (16, 0, -6)})),
    (3 * q, m(REST, {"thigh_L": (-4, 0, 0), "shin_L": (40, 0, 0), "hips_loc": (0, 0.03, 0)})),
])
# talking: both hands gesture, brows act, head bobs
act("talk", 48, [
    (0, m(REST, UP, {"upper_arm_L": (-25, 0, -18), "forearm_L": (-55, 0, 0), "head": (4, 0, 0)})),
    (12, m(REST, {"upper_arm_L": (-35, 0, -28), "forearm_L": (-70, 0, 20), "upper_arm_R": (-20, 0, 12), "forearm_R": (-45, 0, 0),
                  "head": (-3, 6, 0), "chest": (-2, 4, 0)})),
    (24, m(REST, WRY, {"upper_arm_L": (-20, 0, -14), "forearm_L": (-50, 0, -10), "head": (5, -4, 0)})),
    (36, m(REST, UP, {"upper_arm_L": (-38, 0, -24), "forearm_L": (-80, 0, 0), "upper_arm_R": (-28, 0, 16), "forearm_R": (-60, 0, 0),
                      "head": (-2, 2, 3), "chest": (-1, -3, 0)})),
])
# thinking: strokes his beard, eyes up, Grub stirs
act("think", 72, [
    (0, m(REST, {})),
    (14, m(REST, WRY, {"upper_arm_R": (-38, 0, -22), "forearm_R": (-118, 0, 0), "head": (-8, -10, 4)})),
    (30, m(REST, WRY, {"upper_arm_R": (-40, 0, -22), "forearm_R": (-124, 0, 0), "head": (-10, -12, 6), "grub": (6, 0, 0)})),
    (46, m(REST, WRY, {"upper_arm_R": (-38, 0, -22), "forearm_R": (-118, 0, 0), "head": (-8, -10, 4)})),
    (62, m(REST, UP, {"head": (4, 0, 0)})),
    (72, m(REST, {})),
], loop=False)
act("wave", 40, [
    (0, m(REST, UP, {"upper_arm_L": (0, 0, -132), "forearm_L": (0, 0, 15), "head": (0, 8, 4), "chest": (0, 0, -4)})),
    (10, m(REST, UP, {"upper_arm_L": (0, 0, -136), "forearm_L": (0, 0, 50), "head": (0, 8, 4), "chest": (0, 0, -4)})),
    (20, m(REST, UP, {"upper_arm_L": (0, 0, -132), "forearm_L": (0, 0, 15), "head": (0, 8, 4), "chest": (0, 0, -4)})),
    (30, m(REST, UP, {"upper_arm_L": (0, 0, -136), "forearm_L": (0, 0, 50), "head": (0, 8, 4), "chest": (0, 0, -4)})),
])
LA = {"chest": (6, 0, 0), "head": (-14, 0, 0), "upper_arm_L": (-10, 0, -10), "forearm_L": (-70, 0, 0),
      "upper_arm_R": (-10, 0, 10), "forearm_R": (-70, 0, 0), "brow_L": (-16, 0, 0), "brow_R": (-16, 0, 0)}
LB = {"chest": (2, 0, 0), "spine": (3, 0, 0), "head": (-20, 0, 0), "upper_arm_L": (-12, 0, -8), "forearm_L": (-75, 0, 0),
      "upper_arm_R": (-12, 0, 8), "forearm_R": (-75, 0, 0), "hips_loc": (0, -0.02, 0), "grub": (12, 0, 0),
      "brow_L": (-18, 0, 0), "brow_R": (-18, 0, 0)}
act("laugh", 36, [(0, m(REST, LA)), (6, m(REST, LB)), (12, m(REST, LA)), (18, m(REST, LB)), (24, m(REST, LA)), (30, m(REST, LB))])
act("point", 30, [
    (0, m(REST, {})),
    (8, m(REST, UP, {"upper_arm_L": (-75, 0, -28), "forearm_L": (-6, 0, 0), "chest": (0, -10, 0), "head": (2, -4, 0)})),
    (30, m(REST, UP, {"upper_arm_L": (-73, 0, -28), "forearm_L": (-6, 0, 0), "chest": (0, -10, 0), "head": (2, -4, 0)})),
], loop=False)
act("give", 36, [
    (0, m(REST, {})),
    (12, m(REST, UP, {"upper_arm_L": (-58, 0, -4), "forearm_L": (-30, 0, 0), "upper_arm_R": (-58, 0, 4), "forearm_R": (-30, 0, 0),
                      "chest": (6, 0, 0), "head": (6, 0, 0)})),
    (36, m(REST, UP, {"upper_arm_L": (-60, 0, -4), "forearm_L": (-28, 0, 0), "upper_arm_R": (-60, 0, 4), "forearm_R": (-28, 0, 0),
                      "chest": (8, 0, 0), "head": (4, 0, 0)})),
], loop=False)
act("nod", 24, [
    (0, m(REST, {})),
    (6, m(REST, {"head": (14, 0, 0), "brow_L": (6, 0, 0), "brow_R": (6, 0, 0)})),
    (12, m(REST, {"head": (-2, 0, 0)})),
    (18, m(REST, {"head": (10, 0, 0)})),
    (24, m(REST, {})),
], loop=False)

kit.export(OUT)
