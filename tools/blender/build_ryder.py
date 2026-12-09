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


import math

# Dec 2026 pass: fuller, smoother clips. Gestures are one-shots that ease in,
# hold and settle back to rest (nothing loops forever by accident).
# Sign note for this rig: arms raise outward with -Z on the left, +Z on the right.

# comfy breathing, a slow weight shift, his Grub's sleepy breath on top
act("idle", 144, [
    (0, m(REST, {"head": (0, -4, 2), "grub": (0, 0, 0), "hips": (0, 0, 1.5), "spine": (0, 0, -1)})),
    (48, m(REST, {"spine": (-2, 0, 0), "chest": (-3, 2, 0), "head": (-3, 5, -2), "grub": (-7, 0, 0),
                  "upper_arm_L": (2, 0, 6), "upper_arm_R": (2, 0, -6), "hips": (0, 1, 0)})),
    (96, m(REST, {"spine": (-1, 0, 1), "chest": (-1, -2, 0), "head": (1, -2, 1), "grub": (-2, 0, 0), "hips": (0, -1, -1.5)})),
])


def gait(name, frames, stride=22, swing=16, bob=0.03, twist=6, lean=3):
    """An 8-beat walk with his waddle: hips sway, shoulders counter, head steady."""
    q = frames / 8.0
    S = stride
    beats = [(-S, 6, S * 0.75, 20, 0.0), (-S * 0.6, 22, S * 0.55, 28, -bob),
             (-S * 0.15, 8, -S * 0.35, 48, bob * 0.3), (S * 0.45, 6, -S * 0.85, 22, bob)]
    keys = []
    for half in (0, 1):
        for i, (tl, sl, tr, sr, hy) in enumerate(beats):
            if half:
                tl, sl, tr, sr = tr, sr, tl, sl
            ph = half * 4 + i
            sw = math.cos(ph / 8.0 * 2 * math.pi)
            lag = math.cos((ph - 1) / 8.0 * 2 * math.pi)
            d = m(REST, {"thigh_L": (tl, 0, 0), "shin_L": (sl, 0, 0), "thigh_R": (tr, 0, 0), "shin_R": (sr, 0, 0),
                         "hips_loc": (0, hy, 0), "hips": (0, twist * sw, 2.5 * sw), "spine": (lean, -twist * 0.4 * sw, -1.5 * sw),
                         "chest": (0, -twist * 0.8 * sw, 0), "head": (0, twist * 0.5 * sw, 0),
                         "upper_arm_L": (swing * sw, 0, 6), "upper_arm_R": (-swing * sw, 0, -6),
                         "forearm_L": (-16 - 12 * max(0, -lag), 0, 0), "forearm_R": (-16 - 12 * max(0, lag), 0, 0),
                         "grub": (3 * abs(sw), 0, 0)})
            keys.append((round(ph * q), d))
    act(name, frames, keys)


gait("walk", 36)
# a run, from the shared gait: a big man's heavy jog, his Grub bouncing on his head
kit.gait(act, "run", 20, REST, stride=34, swing=30, bob=0.06, lean=8, knee=88, twist=8, sway=0.03, tilt=3.5, run=True,
         extra=lambda p: {"grub": (6 * abs(math.cos(2 * math.pi * p)), 0, 0)})
LOCO = ["walk", "run"]

# talking: both hands gesture, brows act, head bobs; varied so it never looks like a loop
act("talk", 96, [
    (0, m(REST, UP, {"upper_arm_L": (-25, 0, -18), "forearm_L": (-55, 0, 0), "head": (4, 0, 0)})),
    (14, m(REST, {"upper_arm_L": (-35, 0, -28), "forearm_L": (-70, 0, 20), "upper_arm_R": (-20, 0, 12), "forearm_R": (-45, 0, 0),
                  "head": (-3, 6, 0), "chest": (-2, 4, 0)})),
    (30, m(REST, WRY, {"upper_arm_L": (-20, 0, -14), "forearm_L": (-50, 0, -10), "head": (5, -4, 0)})),
    (46, m(REST, UP, {"upper_arm_L": (-38, 0, -24), "forearm_L": (-80, 0, 0), "upper_arm_R": (-28, 0, 16), "forearm_R": (-60, 0, 0),
                      "head": (-2, 2, 3), "chest": (-1, -3, 0)})),
    (62, m(REST, {"upper_arm_L": (-14, 0, -10), "forearm_L": (-40, 0, 0), "head": (6, -6, -2), "chest": (1, -2, 0)})),
    (78, m(REST, WRY, {"upper_arm_R": (-32, 0, 20), "forearm_R": (-70, 0, 0), "upper_arm_L": (-22, 0, -16), "forearm_L": (-48, 0, 0),
                       "head": (0, 4, 2)})),
])
# thinking: strokes his beard, eyes up, Grub stirs
act("think", 84, [
    (0, m(REST, {})),
    (14, m(REST, WRY, {"upper_arm_R": (-38, 0, -22), "forearm_R": (-118, 0, 0), "head": (-8, -10, 4)})),
    (26, m(REST, WRY, {"upper_arm_R": (-40, 0, -22), "forearm_R": (-124, 0, 0), "hand_R": (10, 0, 0), "head": (-10, -12, 6), "grub": (6, 0, 0)})),
    (38, m(REST, WRY, {"upper_arm_R": (-38, 0, -22), "forearm_R": (-118, 0, 0), "hand_R": (-6, 0, 0), "head": (-9, -11, 5)})),
    (50, m(REST, WRY, {"upper_arm_R": (-40, 0, -22), "forearm_R": (-124, 0, 0), "hand_R": (10, 0, 0), "head": (-10, -12, 6)})),
    (68, m(REST, UP, {"head": (4, 0, 0), "upper_arm_R": (-6, 0, -6)})),
    (84, m(REST, {})),
], loop=False)
# a friendly wave: arm up, three easy waggles at the wrist, arm back down
WUP = {"upper_arm_L": (-22, 0, -122), "forearm_L": (-38, 0, 0), "head": (0, 8, 4), "chest": (0, 4, -4)}
act("wave", 64, [
    (0, m(REST, {})),
    (10, m(REST, UP, WUP)),
    (17, m(REST, UP, WUP, {"upper_arm_L": (-22, 0, -128), "hand_L": (0, 0, -22)})),
    (24, m(REST, UP, WUP, {"upper_arm_L": (-22, 0, -116), "hand_L": (0, 0, 18)})),
    (31, m(REST, UP, WUP, {"upper_arm_L": (-22, 0, -128), "hand_L": (0, 0, -22)})),
    (38, m(REST, UP, WUP, {"upper_arm_L": (-22, 0, -116), "hand_L": (0, 0, 18)})),
    (46, m(REST, UP, WUP)),
    (58, m(REST, {"upper_arm_L": (-4, 0, 0)})),
    (64, m(REST, {})),
], loop=False)
LA = {"chest": (6, 0, 0), "head": (-14, 0, 0), "upper_arm_L": (-10, 0, -10), "forearm_L": (-70, 0, 0),
      "upper_arm_R": (-10, 0, 10), "forearm_R": (-70, 0, 0), "brow_L": (-16, 0, 0), "brow_R": (-16, 0, 0)}
LB = {"chest": (2, 0, 0), "spine": (3, 0, 0), "head": (-20, 0, 0), "upper_arm_L": (-12, 0, -8), "forearm_L": (-75, 0, 0),
      "upper_arm_R": (-12, 0, 8), "forearm_R": (-75, 0, 0), "hips_loc": (0, -0.02, 0), "grub": (12, 0, 0),
      "brow_L": (-18, 0, 0), "brow_R": (-18, 0, 0)}
# a belly laugh that winds down
act("laugh", 60, [(0, m(REST, {})), (6, m(REST, LA)), (12, m(REST, LB)), (18, m(REST, LA)), (24, m(REST, LB)),
                  (31, m(REST, LA)), (40, m(REST, LB, {"head": (-10, 0, 0)})), (52, m(REST, UP, {"head": (2, 0, 0)})), (60, m(REST, {}))],
    loop=False)
act("point", 48, [
    (0, m(REST, {})),
    (8, m(REST, UP, {"upper_arm_L": (-75, 0, -28), "forearm_L": (-6, 0, 0), "chest": (0, -10, 0), "head": (2, -4, 0)})),
    (32, m(REST, UP, {"upper_arm_L": (-73, 0, -28), "forearm_L": (-6, 0, 0), "chest": (0, -10, 0), "head": (2, -4, 0)})),
    (48, m(REST, {})),
], loop=False)
act("give", 48, [
    (0, m(REST, {})),
    (12, m(REST, UP, {"upper_arm_L": (-58, 0, -4), "forearm_L": (-30, 0, 0), "upper_arm_R": (-58, 0, 4), "forearm_R": (-30, 0, 0),
                      "chest": (6, 0, 0), "head": (6, 0, 0)})),
    (30, m(REST, UP, {"upper_arm_L": (-60, 0, -4), "forearm_L": (-28, 0, 0), "upper_arm_R": (-60, 0, 4), "forearm_R": (-28, 0, 0),
                      "chest": (8, 0, 0), "head": (4, 0, 0)})),
    (48, m(REST, {})),
], loop=False)
act("nod", 30, [
    (0, m(REST, {})),
    (6, m(REST, {"head": (14, 0, 0), "brow_L": (6, 0, 0), "brow_R": (6, 0, 0)})),
    (12, m(REST, {"head": (-2, 0, 0)})),
    (18, m(REST, {"head": (10, 0, 0)})),
    (30, m(REST, {})),
], loop=False)
# kneeling to the kid's height
KN = {"hips_loc": (0, -0.33, 0), "thigh_L": (-80, 0, 0), "shin_L": (80, 0, 0), "thigh_R": (-10, 0, 0), "shin_R": (110, 0, 0),
      "foot_R": (-30, 0, 0), "spine": (10, 0, 0), "chest": (6, 0, 0), "head": (8, 0, 0),
      "upper_arm_L": (-40, 0, 2), "forearm_L": (-40, 0, 0)}
act("kneel", 40, [
    (0, m(REST, {})),
    (8, m(REST, {"thigh_R": (14, 0, 0), "shin_R": (20, 0, 0), "spine": (6, 0, 0), "hips_loc": (0, -0.03, 0)})),
    (22, m(REST, KN, {"hips_loc": (0, -0.36, 0), "chest": (10, 0, 0)})),
    (30, m(REST, KN)),
    (40, m(REST, KN)),
], loop=False)
act("kneel_idle", 144, [
    (0, m(REST, KN)),
    (72, m(REST, KN, {"chest": (8, 2, 0), "head": (10, 4, 2), "grub": (-6, 0, 0)})),
])
act("kneel_talk", 96, [
    (0, m(REST, KN, UP, {"upper_arm_R": (-30, 0, 14), "forearm_R": (-60, 0, 0), "head": (8, 0, 0)})),
    (24, m(REST, KN, {"upper_arm_R": (-38, 0, 20), "forearm_R": (-72, 0, 0), "head": (4, 6, 2), "chest": (5, 3, 0)})),
    (48, m(REST, KN, WRY, {"upper_arm_R": (-24, 0, 10), "forearm_R": (-48, 0, 0), "head": (10, -4, 0)})),
    (72, m(REST, KN, UP, {"upper_arm_R": (-34, 0, 18), "forearm_R": (-64, 0, 0), "head": (6, 2, -2), "chest": (7, -2, 0)})),
])
# kneeling, he reaches out and tucks the locket under the kid's collar
act("kneel_tuck", 60, [
    (0, m(REST, KN)),
    (14, m(REST, KN, {"upper_arm_R": (-70, 0, -6), "forearm_R": (-30, 0, 0), "head": (14, 0, 0), "chest": (12, 0, 0)})),
    (26, m(REST, KN, {"upper_arm_R": (-64, 0, -10), "forearm_R": (-44, 0, 0), "hand_R": (-20, 0, 0), "head": (16, 0, 0), "chest": (12, 0, 0)})),
    (40, m(REST, KN, {"upper_arm_R": (-66, 0, -8), "forearm_R": (-38, 0, 0), "hand_R": (10, 0, 0), "head": (14, 0, 0), "chest": (12, 0, 0)})),
    (60, m(REST, KN)),
], loop=False)

import json
json.dump(kit.measure_speeds(rig, LOCO), open(OUT + ".speeds.json", "w"), indent=1)
kit.export(OUT)
