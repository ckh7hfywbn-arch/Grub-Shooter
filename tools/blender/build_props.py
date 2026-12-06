"""Home props for Ryder's cabin (Dec 2026). Run: python3 build_props.py OUT_DIR

Each prop is its own GLB in the game's axes (Godot: +Y up, the side facing
you in the room listed per prop), origin on the floor or wall where it's placed,
built in the same toon style as the characters so the room and the people in it
look like one game.

  bed       origin = bed_pos, length along X, headboard at -X (against the west wall)
  shelves   origin = wall point (x -7.3, y 0, z 3.9), shelves face +X into the room
  door      origin = doorway center on the floor, faces +Z into the room
  sketches  origin = wall center, faces +Z: pinned drawings of Grubs
"""
import sys
import os
import math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import box, ball, cyl, torus, tube

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/props"
os.makedirs(OUT, exist_ok=True)
B = "root"


def g(x, y, z):
    return (x, -z, y)


def S(sx, sy, sz):
    return (sx, sz, sy)


WOOD = (0.42, 0.27, 0.17)
WOOD_DK = (0.27, 0.17, 0.11)
WOOD_HI = (0.55, 0.37, 0.23)
BRASS = (0.72, 0.5, 0.2, 1.0)
IRON = (0.22, 0.22, 0.26, 1.0)
GLASS = (0.8, 0.92, 1.0, 0.25)
PAPER = (0.93, 0.88, 0.75)
INK = (0.18, 0.14, 0.2)


def finish(name):
    rig = kit.skeleton(name + "Rig", bones={"root": ((0, 0, 0), (0, 0.1, 0), None)})
    kit.bind(rig, name)
    kit.export(os.path.join(OUT, name + ".glb"))
    print("PROP", name)


# ================================================================ bed
def bed():
    kit.reset()
    kit.LIFT = True
    L, W = 2.3, 1.5
    # frame: side rails, legs, chunky headboard and footboard with round posts
    for z in (-W / 2 + 0.05, W / 2 - 0.05):
        box(S(L, 0.18, 0.1), g(0, 0.28, z), WOOD, B, bevel=0.3)
    for x in (-L / 2 + 0.06, L / 2 - 0.06):
        for z in (-W / 2 + 0.06, W / 2 - 0.06):
            cyl(0.06, 0.32, g(x, 0.16, z), WOOD_DK, B, verts=10)
    box(S(0.12, 1.05, W), g(-L / 2, 0.62, 0), WOOD, B, bevel=0.25)                  # headboard
    box(S(0.14, 0.1, W + 0.08), g(-L / 2, 1.16, 0), WOOD_HI, B, bevel=0.35)
    for k in range(4):                                                               # carved slats
        box(S(0.04, 0.55, 0.16), g(-L / 2 + 0.07, 0.68, -0.48 + k * 0.32), WOOD_DK, B, bevel=0.3)
    box(S(0.1, 0.55, W), g(L / 2, 0.42, 0), WOOD, B, bevel=0.25)                     # footboard
    for x, h in ((-L / 2, 1.25), (L / 2, 0.75)):
        for z in (-W / 2, W / 2):
            cyl(0.07, h, g(x, h / 2, z), WOOD_DK, B, verts=12)
            ball(0.085, g(x, h + 0.03, z), WOOD_HI, B)
    # mattress
    box(S(L - 0.16, 0.2, W - 0.12), g(0.0, 0.44, 0), (0.92, 0.9, 0.86), B, bevel=0.45)
    # patchwork quilt draped over the foot two thirds, hanging over the sides
    cols = [(0.55, 0.22, 0.6), (0.2, 0.58, 0.6), (0.95, 0.6, 0.2), (0.4, 0.3, 0.68), (0.85, 0.35, 0.4), (0.3, 0.55, 0.35)]
    nx, nz = 5, 4
    x0, x1 = -0.25, L / 2 - 0.1
    for i in range(nx):
        for j in range(nz):
            c = cols[(i * 2 + j) % len(cols)]
            box(S((x1 - x0) / nx - 0.005, 0.05, (W + 0.04) / nz - 0.005),
                g(x0 + (i + 0.5) * (x1 - x0) / nx, 0.565, -W / 2 - 0.02 + (j + 0.5) * (W + 0.04) / nz), c, B, bevel=0.45)
    for z in (-W / 2 - 0.02, W / 2 + 0.02):
        box(S(x1 - x0, 0.22, 0.05), g((x0 + x1) / 2, 0.45, z), cols[0] if z < 0 else cols[1], B, bevel=0.45)
    box(S(0.22, 0.09, W + 0.06), g(x0 - 0.05, 0.585, 0), (0.95, 0.88, 0.7), B, bevel=0.5)   # folded top edge
    # pillow and a folded blanket at the foot
    box(S(0.45, 0.16, 0.95), g(-L / 2 + 0.35, 0.62, 0), (0.95, 0.94, 0.98), B, bevel=0.6)
    box(S(0.4, 0.12, 0.5), g(L / 2 - 0.32, 0.65, 0.35), (0.25, 0.5, 0.55), B, bevel=0.5)
    finish("bed")


# ================================================================ shelves
def shelves():
    kit.reset()
    kit.LIFT = True
    # two wooden shelves on iron brackets, items along Z facing +X
    for row, y in enumerate((1.5, 2.25)):
        box(S(0.3, 0.06, 2.0), g(0.05, y, 0), WOOD, B, bevel=0.3)
        box(S(0.04, 0.04, 2.0), g(0.19, y + 0.0, 0), WOOD_DK, B, bevel=0.3)
        for z in (-0.8, 0.8):
            box(S(0.22, 0.03, 0.03), g(0.03, y - 0.08, z), IRON, B, rot=(0, 0, 0), bevel=0.3)
            box(S(0.03, 0.18, 0.03), g(-0.07, y - 0.12, z), IRON, B, bevel=0.3)
    jar_cols = [(1.0, 0.65, 0.2), (0.4, 0.8, 1.0), (0.7, 0.35, 1.0), (0.4, 1.0, 0.6)]
    # bottom shelf: glass jars with glowing goo, cork or brass lids, paper labels
    for i in range(4):
        z = -0.75 + i * 0.4
        h = [0.24, 0.18, 0.26, 0.2][i]
        r = [0.075, 0.09, 0.07, 0.085][i]
        c = jar_cols[i]
        # tinted glass jar, glowing goo inside showing through the top
        cyl(r, h, g(0.05, 1.53 + h / 2, z), (c[0] * 0.55 + 0.2, c[1] * 0.55 + 0.2, c[2] * 0.55 + 0.25, 0.25), B, verts=14)
        cyl(r * 0.9, 0.05, g(0.05, 1.53 + h * 0.72, z), c, B, verts=12, glow=True)
        cyl(r * 1.02, h * 0.18, g(0.05, 1.53 + h * 0.3, z), c, B, verts=14, glow=True)
        cyl(r * 0.85, 0.04, g(0.05, 1.53 + h + 0.02, z), (0.6, 0.45, 0.3) if i % 2 else BRASS, B, verts=12)
        box(S(0.004, h * 0.35, r * 1.2), g(0.05 + r + 0.002, 1.53 + h * 0.5, z), PAPER, B, bevel=0.1)
    # top shelf: a row of leaning books, a little potted plant, a brass gadget
    bcols = [(0.6, 0.2, 0.25), (0.2, 0.4, 0.55), (0.85, 0.6, 0.2), (0.3, 0.5, 0.3), (0.45, 0.25, 0.55), (0.7, 0.35, 0.2)]
    z = -0.9
    for i, bc in enumerate(bcols):
        w = [0.05, 0.065, 0.045, 0.06, 0.055, 0.07][i]
        h = [0.28, 0.24, 0.3, 0.26, 0.22, 0.27][i]
        tilt = 12 if i == 5 else 0
        box(S(0.2, h, w), g(0.05, 2.28 + h / 2, z + w / 2), bc, B, rot=(tilt, 0, 0), bevel=0.25)
        box(S(0.205, 0.02, w + 0.002), g(0.05, 2.28 + h * 0.75, z + w / 2), (0.9, 0.78, 0.4), B, rot=(tilt, 0, 0), bevel=0.1)
        z += w + 0.004
    cyl(0.09, 0.14, g(0.05, 2.35, 0.25), (0.62, 0.32, 0.22), B, r2=0.07, verts=12)
    for k in range(5):
        a = k * 2 * math.pi / 5
        ball(0.07, g(0.05 + 0.05 * math.cos(a), 2.5 + 0.03 * (k % 2), 0.25 + 0.05 * math.sin(a)), (0.25, 0.6, 0.35), B,
             scale=(0.7, 1.3, 0.7))
    cyl(0.06, 0.08, g(0.05, 2.32, 0.65), BRASS, B, verts=14)                         # a brass gizmo
    torus(0.05, 0.012, g(0.05, 2.38, 0.65), IRON, B, rot=(0, 0, 90))
    ball(0.02, g(0.05, 2.44, 0.65), (0.3, 1.0, 0.85), B, glow=True)
    finish("shelves")


# ================================================================ door
def door():
    kit.reset()
    kit.LIFT = True
    Wd, Hd = 1.62, 2.32
    # vertical planks with gaps, two cross boards and a diagonal brace
    n = 6
    for i in range(n):
        x = -Wd / 2 + (i + 0.5) * Wd / n
        c = WOOD if i % 2 else WOOD_HI
        box(S(Wd / n - 0.012, Hd, 0.06), g(x, Hd / 2, 0), c, B, bevel=0.15)
    for y in (0.45, 1.85):
        box(S(Wd - 0.08, 0.14, 0.04), g(0, y, 0.05), WOOD_DK, B, bevel=0.3)
    ln = math.hypot(Wd - 0.2, 1.3)
    ang = math.degrees(math.atan2(1.3, Wd - 0.2))
    box(S(ln, 0.12, 0.035), g(0, 1.15, 0.055), WOOD_DK, B, rot=(0, -ang, 0), bevel=0.3)
    # iron strap hinges with rivets
    for y in (0.45, 1.85):
        box(S(0.55, 0.07, 0.015), g(-Wd / 2 + 0.3, y, 0.075), IRON, B, bevel=0.3)
        for k in range(3):
            ball(0.012, g(-Wd / 2 + 0.1 + k * 0.18, y, 0.085), IRON, B, seg=8, rings=5)
    # round porthole window with warm light coming through
    torus(0.17, 0.035, g(0, 1.55, 0.04), BRASS, B, rot=(90, 0, 0), seg=20)
    cyl(0.15, 0.03, g(0, 1.55, 0.02), (1.0, 0.85, 0.55), B, rot=(90, 0, 0), verts=20, glow=True)
    box(S(0.3, 0.02, 0.01), g(0, 1.55, 0.045), BRASS, B, bevel=0.2)
    box(S(0.02, 0.3, 0.01), g(0, 1.55, 0.045), BRASS, B, bevel=0.2)
    # ring handle and keyhole plate
    box(S(0.08, 0.16, 0.015), g(Wd / 2 - 0.18, 1.05, 0.075), BRASS, B, bevel=0.3)
    torus(0.05, 0.01, g(Wd / 2 - 0.18, 1.0, 0.09), BRASS, B, rot=(90, 0, 0), seg=14)
    # a warm glow line under the door (the outside is bright)
    box(S(Wd - 0.1, 0.02, 0.02), g(0, 0.01, 0.0), (1.0, 0.85, 0.55), B, glow=True, bevel=0.0)
    finish("door")


# ================================================================ sketches
def sketches():
    kit.reset()
    kit.LIFT = True
    # Pinned paper drawings of Grubs on a cork board
    box(S(3.0, 1.05, 0.04), g(0, 0, -0.02), (0.62, 0.45, 0.3), B, bevel=0.2)
    box(S(3.08, 0.06, 0.06), g(0, 0.55, 0), WOOD_DK, B, bevel=0.3)
    box(S(3.08, 0.06, 0.06), g(0, -0.55, 0), WOOD_DK, B, bevel=0.3)
    gcols = [(0.7, 0.3, 1.0), (1.0, 0.55, 0.2), (0.3, 0.8, 0.5), (0.3, 0.7, 1.0)]
    for i in range(4):
        x = -1.1 + i * 0.72
        rot = (i - 1.5) * 4.0
        box(S(0.52, 0.66, 0.01), g(x, 0.0, 0.01), PAPER, B, rot=(0, rot, 0), bevel=0.1)
        # a simple doodled Grub: body blob, head, eye, colored crest
        c = gcols[i]
        # (scale is in Blender axes: Godot depth is Blender Y)
        ball(0.12, g(x + 0.02, -0.08, 0.02), c, B, scale=(1.3, 0.08, 0.75))
        ball(0.075, g(x - 0.12, 0.0, 0.022), c, B, scale=(1.0, 0.08, 1.0))
        ball(0.022, g(x - 0.14, 0.02, 0.03), INK, B, scale=(1, 0.3, 1))
        ball(0.008, g(x - 0.135, 0.028, 0.034), PAPER, B, scale=(1, 0.3, 1))
        for k in range(3):
            box(S(0.018, 0.08, 0.004), g(x - 0.04 + k * 0.06, 0.08, 0.024), c, B, rot=(0, 20 - k * 10, 0), bevel=0.1)
        # scribbled notes
        for k in range(3):
            box(S(0.3 - k * 0.06, 0.012, 0.003), g(x, -0.24 - k * 0.04, 0.02), INK, B, bevel=0.0)
        box(S(0.38, 0.012, 0.003), g(x, 0.26, 0.02), INK, B, bevel=0.0)
        ball(0.018, g(x, 0.3, 0.03), (0.9, 0.2, 0.2), B)                             # push pin
    finish("sketches")


for fn in (bed, shelves, door, sketches):
    fn()
