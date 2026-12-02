"""Ryder, final (Concept A "Poncho Classic", approved Dec 2, 2026).
Run: python3 build_ryder.py OUT.glb

Goofy, wise woods hermit who is secretly a genius: striped poncho, bell-bottoms,
socks with sandals, round beard, bead headband with brass goggles, glowing tea.
His sleepy old Grub naps in his beard on its own bone ("grub").
Clips: idle, walk, talk, sip, wave, laugh, point, give, nod.
"""
import sys
import os
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/ryder.glb"
sys.argv = [sys.argv[0], "a", OUT]
RYDER_FINAL = True
exec(open(os.path.join(HERE, "ryder_concepts.py")).read())

import kit

ALLK = [b.replace(".L", "_L").replace(".R", "_R") for b in BONES] + ["hips_loc"]
REST = {"upper_arm_L": (0, 0, 10), "upper_arm_R": (0, 0, -10), "forearm_L": (-14, 0, 0),
        "forearm_R": (-40, 0, 0), "hand_R": (0, 0, 0)}   # right hand holds his tea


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


# comfy breathing, his Grub snoozing along
act("idle", 72, [
    (0, m(REST, {"spine": (0, 0, 0), "chest": (0, 0, 0), "head": (0, -4, 2), "grub": (0, 0, 0)})),
    (36, m(REST, {"spine": (-2, 0, 0), "chest": (-3, 0, 0), "head": (-3, 4, -2), "grub": (-8, 0, 0),
                  "upper_arm_L": (2, 0, 12), "forearm_R": (-44, 0, 0)})),
])
# waddle: little steps, hips sway side to side
q = 8
WALK_L = {"thigh_L": (-22, 0, 0), "shin_L": (6, 0, 0), "thigh_R": (16, 0, 0), "shin_R": (22, 0, 0)}
WALK_R = {"thigh_R": (-22, 0, 0), "shin_R": (6, 0, 0), "thigh_L": (16, 0, 0), "shin_L": (22, 0, 0)}
act("walk", 32, [
    (0, m(REST, WALK_L, {"hips": (0, 6, 0), "chest": (0, -5, 0), "upper_arm_L": (14, 0, 12), "hips_loc": (0, 0, 0)})),
    (q, m(REST, {"thigh_R": (-4, 0, 0), "shin_R": (40, 0, 0), "hips": (0, 0, 0), "hips_loc": (0, 0.03, 0)})),
    (2 * q, m(REST, WALK_R, {"hips": (0, -6, 0), "chest": (0, 5, 0), "upper_arm_L": (-14, 0, 12), "hips_loc": (0, 0, 0)})),
    (3 * q, m(REST, {"thigh_L": (-4, 0, 0), "shin_L": (40, 0, 0), "hips": (0, 0, 0), "hips_loc": (0, 0.03, 0)})),
])
# talking: free left hand gestures, head bobs
act("talk", 48, [
    (0, m(REST, {"upper_arm_L": (-25, 0, -18), "forearm_L": (-55, 0, 0), "head": (4, 0, 0)})),
    (12, m(REST, {"upper_arm_L": (-35, 0, -28), "forearm_L": (-70, 0, 20), "head": (-3, 6, 0), "chest": (-2, 4, 0)})),
    (24, m(REST, {"upper_arm_L": (-20, 0, -14), "forearm_L": (-50, 0, -10), "head": (5, -4, 0)})),
    (36, m(REST, {"upper_arm_L": (-38, 0, -24), "forearm_L": (-80, 0, 0), "head": (-2, 2, 3), "chest": (-1, -3, 0)})),
])
# a slow sip of glowing tea
act("sip", 60, [
    (0, m(REST, {})),
    (16, m(REST, {"upper_arm_R": (-30, 0, 8), "forearm_R": (-110, 0, 0), "head": (-12, 0, 0), "neck": (-4, 0, 0)})),
    (38, m(REST, {"upper_arm_R": (-32, 0, 8), "forearm_R": (-112, 0, 0), "head": (-18, 0, 0), "neck": (-6, 0, 0)})),
    (52, m(REST, {"head": (4, 0, 0), "chest": (-3, 0, 0)})),
    (60, m(REST, {})),
], loop=False)
act("wave", 40, [
    (0, m(REST, {"upper_arm_L": (0, 0, -132), "forearm_L": (0, 0, 15), "head": (0, 8, 4), "chest": (0, 0, -4)})),
    (10, m(REST, {"upper_arm_L": (0, 0, -136), "forearm_L": (0, 0, 50), "head": (0, 8, 4), "chest": (0, 0, -4)})),
    (20, m(REST, {"upper_arm_L": (0, 0, -132), "forearm_L": (0, 0, 15), "head": (0, 8, 4), "chest": (0, 0, -4)})),
    (30, m(REST, {"upper_arm_L": (0, 0, -136), "forearm_L": (0, 0, 50), "head": (0, 8, 4), "chest": (0, 0, -4)})),
])
act("laugh", 36, [
    (0, m(REST, {"chest": (6, 0, 0), "head": (-14, 0, 0), "upper_arm_L": (-10, 0, 26), "forearm_L": (-70, 0, 0), "grub": (0, 0, 0)})),
    (6, m(REST, {"chest": (2, 0, 0), "spine": (3, 0, 0), "head": (-20, 0, 0), "upper_arm_L": (-12, 0, 22), "forearm_L": (-75, 0, 0), "hips_loc": (0, -0.02, 0), "grub": (10, 0, 0)})),
    (12, m(REST, {"chest": (6, 0, 0), "head": (-14, 0, 0), "upper_arm_L": (-10, 0, 26), "forearm_L": (-70, 0, 0)})),
    (18, m(REST, {"chest": (2, 0, 0), "spine": (3, 0, 0), "head": (-20, 0, 0), "upper_arm_L": (-12, 0, 22), "forearm_L": (-75, 0, 0), "hips_loc": (0, -0.02, 0), "grub": (10, 0, 0)})),
    (24, m(REST, {"chest": (6, 0, 0), "head": (-14, 0, 0), "upper_arm_L": (-10, 0, 26), "forearm_L": (-70, 0, 0)})),
    (30, m(REST, {"chest": (2, 0, 0), "spine": (3, 0, 0), "head": (-20, 0, 0), "upper_arm_L": (-12, 0, 22), "forearm_L": (-75, 0, 0), "hips_loc": (0, -0.02, 0)})),
])
act("point", 30, [
    (0, m(REST, {})),
    (8, m(REST, {"upper_arm_L": (-75, 0, -28), "forearm_L": (-6, 0, 0), "chest": (0, -10, 0), "head": (2, -4, 0)})),
    (30, m(REST, {"upper_arm_L": (-73, 0, -28), "forearm_L": (-6, 0, 0), "chest": (0, -10, 0), "head": (2, -4, 0)})),
], loop=False)
act("give", 36, [
    (0, m(REST, {})),
    (12, m(REST, {"upper_arm_L": (-55, 0, -18), "forearm_L": (-30, 0, 0), "chest": (6, 0, 0), "head": (6, 0, 0)})),
    (36, m(REST, {"upper_arm_L": (-58, 0, -18), "forearm_L": (-28, 0, 0), "chest": (8, 0, 0), "head": (4, 0, 0)})),
], loop=False)
act("nod", 24, [
    (0, m(REST, {})),
    (6, m(REST, {"head": (14, 0, 0)})),
    (12, m(REST, {"head": (-2, 0, 0)})),
    (18, m(REST, {"head": (10, 0, 0)})),
    (24, m(REST, {})),
], loop=False)

kit.export(OUT)
