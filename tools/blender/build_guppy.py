"""Guppy, the Crystal Newt (approved direction A, refinement pass).
Run: python3 build_guppy.py OUT.glb

A chunky, hand-sized newt with obsidian skin. Fire and water both live in his
body: ember stripes run down his back, his underside is water blue, and a
purple seam glows along each flank where the two meet. Purple is where his
elements combine: crystal roots, back plates, the tail club core.

Signature shapes: swept three-blade crystal fins on each temple, a row of
purple crystal plates down his spine, and a three-blade crystal club on the
tail (purple up, ember left, water right), so he reads from every side.

Meshes: "Body" (always), "Calm" (normal form only: smile, round pupils),
"Obsidian" (powered form only: crown, grown blades and spikes, brows, snarl,
glowing eyes, energy). Faces -Y, Z up, about 1.4 units nose to club tip.
"""
import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import bmesh
import math
from mathutils import Vector, Matrix
import kit
from kit import ball, cyl, tube, box, torus

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/guppy.glb"

OBS = (0.11, 0.08, 0.15, 0.25)        # volcanic glass skin
OBS_HI = (0.21, 0.19, 0.3, 0.25)
OBS_DK = (0.05, 0.045, 0.07, 0.0)
OBS_M = (0.11, 0.08, 0.15, 0.25)      # (skin everywhere is glass now)
BELLY = (0.24, 0.58, 0.88, 0.0)       # water underside
BELLY_DK = (0.17, 0.43, 0.72, 0.0)
BELLY_LT = (0.48, 0.8, 0.98, 0.0)
EMBER_SKIN = (0.98, 0.44, 0.13, 0.0)  # fire markings, not glowing
EMBER = (1.0, 0.5, 0.15)              # glow
EMBER_HOT = (1.0, 0.76, 0.34)
WATER = (0.3, 0.8, 1.0)               # glow
PURPLE = (0.78, 0.36, 1.0)            # glow
PURPLE_HOT = (0.92, 0.7, 1.0)
CRYS_E = (0.99, 0.56, 0.24, 0.5)
CRYS_W = (0.46, 0.8, 1.0, 0.5)
CRYS_P = (0.64, 0.4, 0.98, 0.5)
EYE_W = (0.98, 0.97, 1.0)
IRIS = (0.52, 0.24, 0.88)
PUPIL = (0.03, 0.02, 0.05)
MOUTH = (0.04, 0.025, 0.05)
TOOTH = (0.96, 0.95, 0.92)

BONES = {
    "root": ((0, 0, 0), (0, 0.15, 0), None),
    "pelvis": ((0, 0.14, 0.24), (0, -0.04, 0.27), "root"),
    "chest": ((0, -0.04, 0.27), (0, -0.2, 0.29), "pelvis"),
    "head": ((0, -0.22, 0.3), (0, -0.5, 0.34), "chest"),
    "crest.L": ((0.2, -0.33, 0.42), (0.36, -0.2, 0.52), "head"),
    "crest.R": ((-0.2, -0.33, 0.42), (-0.36, -0.2, 0.52), "head"),
    "tail1": ((0, 0.14, 0.22), (0, 0.34, 0.2), "pelvis"),
    "tail2": ((0, 0.34, 0.2), (0, 0.52, 0.22), "tail1"),
    "tail3": ((0, 0.52, 0.22), (0, 0.7, 0.3), "tail2"),
    "club": ((0, 0.7, 0.3), (0, 0.86, 0.34), "tail3"),
    "arm.L": ((0.15, -0.13, 0.2), (0.25, -0.17, 0.03), "chest"),
    "arm.R": ((-0.15, -0.13, 0.2), (-0.25, -0.17, 0.03), "chest"),
    "leg.L": ((0.14, 0.1, 0.2), (0.25, 0.13, 0.03), "pelvis"),
    "leg.R": ((-0.14, 0.1, 0.2), (-0.25, 0.13, 0.03), "pelvis"),
    # eyelids pivot on the eye centers
    "lid.L": ((0.115, -0.49, 0.43), (0.115, -0.49, 0.48), "head"),
    "lid.R": ((-0.115, -0.49, 0.43), (-0.115, -0.49, 0.48), "head"),
    # Obsidian growth: these scale from 0 to 1 during the transformation
    "grow.crest.L": ((0.24, -0.34, 0.43), (0.24, -0.34, 0.48), "crest.L"),
    "grow.crest.R": ((-0.24, -0.34, 0.43), (-0.24, -0.34, 0.48), "crest.R"),
    "grow.crown": ((0, -0.39, 0.53), (0, -0.39, 0.58), "head"),
    "grow.p1": ((0, -0.17, 0.42), (0, -0.17, 0.47), "chest"),
    "grow.p2": ((0, -0.05, 0.425), (0, -0.05, 0.475), "chest"),
    "grow.p3": ((0, 0.07, 0.39), (0, 0.07, 0.44), "pelvis"),
    "grow.p4": ((0, 0.18, 0.35), (0, 0.18, 0.4), "pelvis"),
    "grow.club": ((0, 0.79, 0.33), (0, 0.79, 0.38), "club"),
}
GROW = ["grow.crest.L", "grow.crest.R", "grow.crown", "grow.p1", "grow.p2", "grow.p3", "grow.p4", "grow.club"]

kit.reset()
kit.LIFT = True


def decal(o, offset=0.005):
    """A painted detail (stripe, seam, mouth line): projected onto the
    sculpted skin so it sits flush."""
    for x in (o if isinstance(o, list) else [o]):
        x["decal"] = offset
    return o


def skin(o):
    """Marks a part as skin: all skin parts are fused into one sculpted body."""
    for x in (o if isinstance(o, list) else [o]):
        x["skin"] = 1
    return o


def _smooth_weights(obj, repeat=4, keep=0.5):
    """Blur bone weights across neighbouring vertices, then normalise."""
    import numpy as np
    me = obj.data
    nv = len(me.vertices)
    ng = len(obj.vertex_groups)
    W = np.zeros((nv, ng))
    for v in me.vertices:
        for g in v.groups:
            W[v.index, g.group] = g.weight
    e = np.array([ed.vertices[:] for ed in me.edges])
    deg = np.bincount(e.ravel(), minlength=nv).astype(float)[:, None]
    for _ in range(repeat):
        acc = np.zeros_like(W)
        np.add.at(acc, e[:, 0], W[e[:, 1]])
        np.add.at(acc, e[:, 1], W[e[:, 0]])
        W = keep * W + (1 - keep) * acc / np.maximum(deg, 1)
    W[W < 0.02] = 0
    W /= np.maximum(W.sum(1, keepdims=True), 1e-6)
    for gi, g in enumerate(obj.vertex_groups):
        g.remove(list(range(nv)))
        idx = np.nonzero(W[:, gi])[0]
        for i in idx:
            g.add([int(i)], float(W[i, gi]), 'REPLACE')


def sculpt(voxel=0.0085, target_faces=9000):
    """Fuse every skin part into one smooth organic body. The colors and bone
    weights of the original parts are copied onto the new surface, then the
    weights are blurred so the neck, legs and tail bend softly."""
    parts = [o for o in kit._parts if o.get("skin")]
    dups = []
    for o in parts:
        d = o.copy()
        d.data = o.data.copy()
        bpy.context.scene.collection.objects.link(d)
        dups.append(d)
    bpy.ops.object.select_all(action='DESELECT')
    for d in dups:
        d.select_set(True)
    bpy.context.view_layer.objects.active = dups[0]
    bpy.ops.object.join()
    src = bpy.context.active_object
    tgt = src.copy()
    tgt.data = src.data.copy()
    bpy.context.scene.collection.objects.link(tgt)
    tgt.vertex_groups.clear()
    for a in list(tgt.data.color_attributes):
        tgt.data.color_attributes.remove(a)
    bpy.ops.object.select_all(action='DESELECT')
    tgt.select_set(True)
    bpy.context.view_layer.objects.active = tgt
    m = tgt.modifiers.new("rm", 'REMESH')
    m.mode = 'VOXEL'
    m.voxel_size = voxel
    bpy.ops.object.modifier_apply(modifier="rm")
    sm = tgt.modifiers.new("sm", 'LAPLACIANSMOOTH')
    sm.lambda_factor = 0.5
    sm.iterations = 5
    sm.use_volume_preserve = True
    bpy.ops.object.modifier_apply(modifier="sm")
    faces = len(tgt.data.polygons)
    if faces > target_faces:
        dc = tgt.modifiers.new("dc", 'DECIMATE')
        dc.ratio = target_faces / faces
        bpy.ops.object.modifier_apply(modifier="dc")
    # colors and weights from the parts: each new vertex takes the color and
    # bone of the nearest original part surface, then both are blurred a
    # little so color edges (the belly line) read as soft gradients
    import numpy as np
    from mathutils.bvhtree import BVHTree
    bm = bmesh.new()
    bm.from_mesh(src.data)
    bm.faces.ensure_lookup_table()
    bvh = BVHTree.FromBMesh(bm)
    sattr = src.data.color_attributes[0]
    face_col = [tuple(sattr.data[p.loop_start].color) for p in src.data.polygons]
    gnames = [g.name for g in src.vertex_groups]
    face_grp = []
    for p in src.data.polygons:
        v = src.data.vertices[p.vertices[0]]
        face_grp.append(v.groups[0].group if len(v.groups) else 0)
    nv = len(tgt.data.vertices)
    C = np.zeros((nv, 4))
    G = np.zeros(nv, dtype=int)
    for v in tgt.data.vertices:
        loc, nrm, fi, d = bvh.find_nearest(v.co)
        C[v.index] = face_col[fi]
        G[v.index] = face_grp[fi]
    bm.free()
    e = np.array([ed.vertices[:] for ed in tgt.data.edges])
    deg = np.bincount(e.ravel(), minlength=nv).astype(float)[:, None]
    for _ in range(2):
        acc = np.zeros_like(C)
        np.add.at(acc, e[:, 0], C[e[:, 1]])
        np.add.at(acc, e[:, 1], C[e[:, 0]])
        C = 0.5 * C + 0.5 * acc / np.maximum(deg, 1)
    tattr = tgt.data.color_attributes.new("Color", 'BYTE_COLOR', 'CORNER')
    for loop in tgt.data.loops:
        tattr.data[loop.index].color = tuple(C[loop.vertex_index])
    tgt.data.color_attributes.active_color = tattr
    for gname in gnames:
        tgt.vertex_groups.new(name=gname)
    for gi in range(len(gnames)):
        idx = np.nonzero(G == gi)[0]
        if len(idx):
            tgt.vertex_groups[gi].add([int(i) for i in idx], 1.0, 'REPLACE')
    _smooth_weights(tgt, repeat=4)
    # painted details hug the new skin
    for o in list(kit._parts):
        if o.get("decal") is None:
            continue
        sw = o.modifiers.new("sw", 'SHRINKWRAP')
        sw.target = tgt
        sw.wrap_method = 'NEAREST_SURFACEPOINT'
        sw.wrap_mode = 'ON_SURFACE'
        sw.offset = float(o["decal"])
        bpy.ops.object.select_all(action='DESELECT')
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.modifier_apply(modifier="sw")
    for p in tgt.data.polygons:
        p.use_smooth = True
    tgt.data.materials.clear()
    tgt["glow"] = 0
    tgt["skin"] = 0
    for o in parts + [src]:
        if o in kit._parts:
            kit._parts.remove(o)
        bpy.data.objects.remove(o, do_unlink=True)
    kit._parts.append(tgt)
    print("SCULPT faces", len(tgt.data.polygons), "groups", [g.name for g in tgt.vertex_groups])
    return tgt


def split(o, name):
    for x in (o if isinstance(o, list) else [o]):
        x["split"] = name
    return o


def spike(p0, p1, r, col, bone, verts=5, glow=False, r_tip=0.0, smooth=False):
    a, b = Vector(p0), Vector(p1)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r_tip, depth=d.length)
    o = bpy.context.active_object
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    o.location = (a + b) / 2
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.select_set(False)
    return kit._finish(o, col, bone, glow, smooth)


def blade(p0, p1, w, col, bone, side=(0, 1, 0), flat=0.34, glow=False, bulge=0.45):
    """A flat faceted crystal blade from p0 to p1. It is widest a little way
    up from the root (bulge), and lies flat in the plane of its direction and
    `side`."""
    a, b = Vector(p0), Vector(p1)
    dn = (b - a).normalized()
    L = (b - a).length
    sv = Vector(side)
    wide = (sv - dn * sv.dot(dn)).normalized()
    third = dn.cross(wide)
    # diamond cross-section; ring at `bulge` along the length, points at both ends
    verts = [a + dn * L * 0.0 + wide * 0 + third * 0]
    mid = a + dn * L * bulge
    ring = [mid + wide * w, mid + third * w * flat, mid - wide * w, mid - third * w * flat]
    verts = [a] + ring + [b]
    faces = []
    for i in range(4):
        j = (i + 1) % 4
        faces.append((0, 1 + j, 1 + i))
        faces.append((5, 1 + i, 1 + j))
    me = bpy.data.meshes.new("blade")
    me.from_pydata([tuple(v) for v in verts], [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.update()
    o = bpy.data.objects.new("blade", me)
    bpy.context.scene.collection.objects.link(o)
    kit._finish(o, col, bone, glow, False)
    if not glow:
        # depth: the root sits darker in the skin, the tip catches the light
        attr = o.data.color_attributes[0]
        shade = {0: 0.55, 1: 0.92, 2: 1.0, 3: 0.92, 4: 0.78, 5: 1.22}
        for loop in o.data.loops:
            k = shade[loop.vertex_index]
            c = attr.data[loop.index].color_srgb
            attr.data[loop.index].color_srgb = (min(c[0] * k, 1), min(c[1] * k, 1), min(c[2] * k, 1), c[3])
    return o


def mirror(fn):
    out = []
    for s, side in ((1, "L"), (-1, "R")):
        r = fn(s, side)
        if isinstance(r, list):
            out += r
        elif r is not None:
            out.append(r)
    return out


def m3(p, s):
    return (p[0] * s, p[1], p[2])


# ================================================================ body
HEAD_C = (0, -0.36, 0.36)
HS = (1.25, 1.0, 0.92)
skin(ball(0.2, HEAD_C, OBS, "head", scale=HS, seg=24, rings=16))
skin(ball(0.17, (0, -0.4, 0.29), OBS, "head", scale=(1.27, 0.95, 0.7), seg=20, rings=12)) # jaw
skin(ball(0.19, (0, -0.12, 0.25), OBS, "chest", scale=(1.08, 1.0, 0.95), seg=20, rings=14))
skin(ball(0.18, (0, 0.06, 0.235), OBS, "pelvis", scale=(1.05, 1.15, 0.9), seg=20, rings=14))

# water underside: chin, throat and belly, wrapping a little up the flanks
skin(ball(0.16, (0, -0.42, 0.255), BELLY, "head", scale=(1.3, 0.92, 0.5), seg=20, rings=12))
skin(ball(0.19, (0, -0.13, 0.19), BELLY, "chest", scale=(1.06, 0.95, 0.62), seg=20, rings=12))
skin(ball(0.18, (0, 0.06, 0.185), BELLY, "pelvis", scale=(1.03, 1.12, 0.6), seg=20, rings=12))
skin(ball(0.1, (0, -0.08, 0.13), BELLY_LT, "chest", scale=(1.2, 1.9, 0.4))) # paler middle

# the seam: purple glows where water skin meets the dark fire-marked back
def seam(s, side):
    pts = [(0.27, -0.42, 0.29), (0.21, -0.27, 0.255), (0.205, -0.13, 0.235), (0.195, 0.02, 0.225), (0.18, 0.15, 0.22), (0.1, 0.27, 0.205)]
    return decal(tube([m3(p, s) for p in pts], 0.008, PURPLE, "chest", verts=6, glow=True))
mirror(seam)

# ember stripes: forward-pointing chevrons down the back, a crack over the skull
for y, zc, bone in ((-0.21, 0.428, "chest"), (-0.1, 0.43, "chest"), (0.02, 0.4, "pelvis"), (0.13, 0.37, "pelvis")):
    for s in (1, -1):
        pts = [(0.17 * s, y + 0.05, zc - 0.075), (0.1 * s, y + 0.015, zc - 0.022), (0.035 * s, y - 0.02, zc + 0.002)]
        decal(tube(pts, 0.012, EMBER_SKIN, bone, verts=6))
        split(decal(tube(pts, 0.012, EMBER_HOT, bone, verts=6, glow=True), 0.009), "ObsFace")
decal(tube([(0, -0.5, 0.49), (0, -0.44, 0.535), (0.015, -0.36, 0.55), (-0.01, -0.28, 0.535)], 0.014, EMBER_SKIN, "head", verts=6))
decal(tube([(0.015, -0.36, 0.55), (0.06, -0.31, 0.535)], 0.011, EMBER_SKIN, "head", verts=6))
# ember rings on the tail
for y, z, r, b in ((0.3, 0.215, 0.105, "tail1"), (0.46, 0.215, 0.085, "tail2")):
    decal(torus(r, 0.012, (0, y, z), EMBER_SKIN, b, rot=(90, 0, 0)))

def lid(center, bone, rest_tilt=-78.0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.086, location=(0, 0, 0))
    o = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -1e-4], context='VERTS')
    bm.to_mesh(o.data)
    bm.free()
    M = Matrix.Translation(Vector(center)) @ Matrix.Rotation(math.radians(rest_tilt), 4, 'X') @ Matrix.Diagonal((1.03, 0.97, 1.1, 1.0))
    o.data.transform(M)
    return kit._finish(o, OBS_M, bone, False, True)


# (belly bands removed: the sculpted belly has a soft gradient edge instead)

# ================================================================ face
for s in (1, -1):
    ex = 0.115 * s
    ball(0.08, (ex, -0.49, 0.43), EYE_W, "head", scale=(1.0, 0.75, 1.1), seg=18, rings=12)
    ball(0.052, (ex * 1.02, -0.538, 0.425), IRIS, "head", scale=(1.0, 0.45, 1.15), seg=16, rings=10)
    split(ball(0.028, (ex * 1.03, -0.556, 0.425), PUPIL, "head", scale=(1.0, 0.4, 1.15)), "Calm")
    ball(0.012, (ex * 1.03 - 0.013 * s, -0.559, 0.444), EYE_W, "head", glow=True)
    ball(0.007, (ex * 1.03 + 0.011 * s, -0.56, 0.408), EYE_W, "head", glow=True)
    decal(ball(0.028, (ex * 1.55, -0.485, 0.33), EMBER, "head", scale=(1.3, 0.4, 0.8), glow=True))      # ember blush
    # Obsidian eyes: glowing purple iris, slit pupil, heavy angled brows
    split(ball(0.05, (ex * 1.02, -0.542, 0.425), (0.5, 0.16, 0.85), "head", scale=(1.0, 0.42, 1.12), glow=True), "ObsFace")
    # focused pupils, a touch narrower than his calm round ones
    split(ball(0.026, (ex * 1.0, -0.56, 0.423), PUPIL, "head", scale=(0.62, 0.4, 1.1)), "ObsFace")
    # brows in a low V, inner ends down (the lids narrow the eyes by animation)
    split(box((0.115, 0.032, 0.028), (ex * 1.02, -0.542, 0.505), OBS_HI, "head", rot=(0, -16 * s, 0), bevel=0.4), "ObsFace")
    # eyelid: a shell around the eye on its own bone. At rest it sits tucked
    # up and back like an upper lid; rotating it forward closes the eye.
    lid((ex, -0.49, 0.43), "lid." + ("L" if s > 0 else "R"))
    # nostrils
    decal(ball(0.011, (0.024 * s, -0.553, 0.355), OBS_DK, "head", scale=(1.3, 0.6, 0.8)))
# calm: small friendly smile
pts = []
for k in range(9):
    t = (k - 4) / 4.0
    pts.append((0.062 * t, -0.551 + 0.012 * t * t, 0.302 + 0.022 * t * t))
split(decal(tube(pts, 0.008, MOUTH, "head", verts=6)), "Calm")
# obsidian: a confident closed smirk, one side pulled up, two little fangs
# showing over the lip
pts = []
for k in range(9):
    t = (k - 4) / 4.0
    lift = 0.036 * t * t + 0.026 * t * t * (t > 0)
    pts.append((0.078 * t, -0.551 + 0.014 * t * t, 0.292 + lift))
split(decal(tube(pts, 0.009, MOUTH, "head", verts=6)), "ObsFace")
for x, z in ((0.05, 0.322), (-0.048, 0.312)):
    split(spike((x, -0.551, z), (x * 0.96, -0.555, z - 0.022), 0.011, TOOTH, "head", verts=6, smooth=True), "ObsFace")

# ================================================================ legs
def legs(s, side):
    for bone in ("arm." + side, "leg." + side):
        h, t, _ = BONES[bone]
        skin(kit.limb(bone, 0.06, 0.046, OBS_M, verts=12, rig_bones=BONES))
        skin(kit.joint(bone, 0.072, OBS_M, rig_bones=BONES))
        fx, fy, fz = t
        skin(ball(0.056, (fx, fy - 0.03, 0.035), OBS_M, bone, scale=(1.15, 1.3, 0.55)))
        skin(ball(0.04, (fx, fy - 0.03, 0.022), BELLY, bone, scale=(1.2, 1.3, 0.35))) # water pads
        for k, ang in ((-1.5, -0.5), (-0.5, -0.16), (0.5, 0.16), (1.5, 0.5)):
            tx, ty = fx + k * 0.024, fy - 0.06
            skin(spike((tx, ty, 0.03), (tx + math.sin(ang) * 0.05, ty - math.cos(ang) * 0.05, 0.016), 0.017, OBS_M, bone, verts=8, r_tip=0.011, smooth=True))
            ball(0.012, (tx + math.sin(ang) * 0.052, ty - math.cos(ang) * 0.052, 0.016), OBS_HI, bone)   # claw tip
        decal(ball(0.018, (fx + 0.012 * s, fy - 0.02, 0.07), EMBER_SKIN, bone, scale=(1.4, 1.6, 0.4)))  # ember spot
mirror(legs)

# ================================================================ head fins
# A dark mound grows out of each temple; three crystal blades sweep back from
# it: water on top, ember in the middle (longest), purple below.
def fins(s, side):
    c = "crest." + side
    skin(ball(0.062, m3((0.215, -0.335, 0.425), s), OBS_M, c, scale=(0.75, 1.25, 1.05)))
    root = Vector(m3((0.24, -0.34, 0.43), s))
    blade(root + Vector((0, -0.02, 0.03)), m3((0.33, -0.15, 0.63), s), 0.075, CRYS_W, c, side=(0, -0.3, 1), flat=0.24, bulge=0.35)
    blade(root, m3((0.42, -0.06, 0.5), s), 0.085, CRYS_E, c, side=(0, -0.2, 1), flat=0.24, bulge=0.35)
    blade(root + Vector((0, 0.0, -0.03)), m3((0.35, -0.12, 0.33), s), 0.06, CRYS_P, c, side=(0, 0, 1), flat=0.24, bulge=0.35)
    # Obsidian: the blades grow into a swept crown
    g = "grow.crest." + side
    split(blade(root + Vector((0, -0.02, 0.03)), m3((0.42, -0.08, 0.84), s), 0.09, CRYS_W, g, side=(0, -0.3, 1), flat=0.24, bulge=0.35), "Obsidian")
    split(blade(root, m3((0.6, 0.06, 0.56), s), 0.1, CRYS_E, g, side=(0, -0.2, 1), flat=0.24, bulge=0.35), "Obsidian")
    split(blade(root + Vector((0, 0, -0.03)), m3((0.48, -0.02, 0.28), s), 0.075, CRYS_P, g, side=(0, 0, 1), flat=0.24, bulge=0.35), "Obsidian")
    split(blade(root + Vector((0, 0.01, 0.0)), m3((0.4, -0.06, 0.5), s), 0.035, PURPLE, g, side=(0, 0, 1), flat=0.3, glow=True), "Obsidian")
mirror(fins)
# Obsidian crown: three crystals rising from the skull crack, center tallest
split(blade((0, -0.4, 0.53), (0, -0.33, 0.78), 0.05, CRYS_P, "grow.crown"), "Obsidian")
split(blade((0.05, -0.37, 0.53), (0.1, -0.28, 0.68), 0.035, CRYS_E, "grow.crown"), "Obsidian")
split(blade((-0.05, -0.37, 0.53), (-0.1, -0.28, 0.68), 0.035, CRYS_W, "grow.crown"), "Obsidian")
split(ball(0.03, (0, -0.39, 0.54), PURPLE, "grow.crown", glow=True), "Obsidian")

# ================================================================ back plates
# four purple plates, largest at the shoulders, leaning back
plates = [(-0.17, 0.43, 0.17, "chest"), (-0.05, 0.435, 0.155, "chest"), (0.07, 0.4, 0.125, "pelvis"), (0.18, 0.36, 0.09, "pelvis")]
for i, (y, z, h, bone) in enumerate(plates):
    g = "grow.p%d" % (i + 1)
    ball(0.032, (0, y, z - 0.012), OBS_HI, bone, scale=(0.9, 1.6, 0.6))
    ball(0.02, (0, y, z - 0.002), PURPLE, bone, scale=(1.0, 1.7, 0.5), glow=True)
    blade((0, y - 0.035, z - 0.01), (0, y + 0.08, z + h), 0.065, CRYS_P, bone, side=(0, 1, 0), flat=0.28, bulge=0.35)
    # Obsidian: tall swept spikes with hot cores
    split(blade((0, y - 0.035, z - 0.01), (0, y + 0.16, z + h * 2.4), 0.06, CRYS_P, g, side=(0, 1, 0), flat=0.3), "Obsidian")
    split(blade((0, y - 0.01, z), (0, y + 0.08, z + h * 1.3), 0.026, PURPLE_HOT, g, side=(0, 1, 0), flat=0.5, glow=True), "Obsidian")

# ================================================================ tail and club
pts = [(0, 0.12, 0.23), (0, 0.3, 0.215), (0, 0.46, 0.215), (0, 0.6, 0.25), (0, 0.7, 0.3)]
bones = ["tail1", "tail1", "tail2", "tail3", "tail3"]
for i in range(4):
    r1 = 0.12 + (0.058 - 0.12) * (i / 4)
    r2 = 0.12 + (0.058 - 0.12) * ((i + 1) / 4)
    skin(spike(pts[i], pts[i + 1], r1, OBS_M, bones[i + 1], verts=14, r_tip=r2, smooth=True))
    skin(ball(r2, pts[i + 1], OBS_M, bones[i + 1], seg=14, rings=9))
# water stripe under the tail
skin(tube([(0, 0.14, 0.13), (0, 0.3, 0.13), (0, 0.46, 0.15), (0, 0.6, 0.2)], 0.03, BELLY, "tail2", verts=8))

# club: an obsidian collar, a hex crystal core with a purple heart, and three
# blades (purple up, ember left, water right) like a crystal tail-fin
cyl(0.07, 0.04, (0, 0.71, 0.305), OBS_HI, "club", rot=(-74, 0, 0))
torus(0.068, 0.014, (0, 0.73, 0.31), PURPLE, "club", rot=(-74, 0, 0), glow=True)
spike((0, 0.72, 0.305), (0, 0.84, 0.34), 0.06, CRYS_P, "club", verts=6, r_tip=0.05)
spike((0, 0.84, 0.34), (0, 0.93, 0.365), 0.05, CRYS_P, "club", verts=6)
ball(0.035, (0, 0.79, 0.325), PURPLE, "club", glow=True)
C = Vector((0, 0.79, 0.33))
blade(C, (0, 0.92, 0.6), 0.085, CRYS_P, "club", side=(0, 1, 0), flat=0.28, bulge=0.38)
blade(C, (0.2, 0.94, 0.22), 0.07, CRYS_E, "club", side=(0, 1, 0), flat=0.28, bulge=0.38)
blade(C, (-0.2, 0.94, 0.22), 0.07, CRYS_W, "club", side=(0, 1, 0), flat=0.28, bulge=0.38)
# Obsidian: the club's blades double in size, energy core flares
split(blade(C, (0, 1.04, 0.8), 0.1, CRYS_P, "grow.club", side=(0, 1, 0), flat=0.28, bulge=0.38), "Obsidian")
split(blade(C, (0.32, 1.06, 0.18), 0.085, CRYS_E, "grow.club", side=(0, 1, 0), flat=0.28, bulge=0.38), "Obsidian")
split(blade(C, (-0.32, 1.06, 0.18), 0.085, CRYS_W, "grow.club", side=(0, 1, 0), flat=0.28, bulge=0.38), "Obsidian")
split(ball(0.055, (0, 0.8, 0.33), PURPLE_HOT, "grow.club", glow=True), "Obsidian")

# ================================================================ Obsidian energy
# the seam blazes: thick purple, with ember above and water below
def surge(s, side):
    base = [(0.272, -0.42, 0.292), (0.214, -0.27, 0.258), (0.209, -0.13, 0.238), (0.199, 0.02, 0.228), (0.184, 0.15, 0.223)]
    o = decal(tube([m3(p, s) for p in base], 0.012, PURPLE, "chest", verts=6, glow=True), 0.01)
    o += tube([m3((p[0] - 0.01, p[1], p[2] + 0.04), s) for p in base[1:]], 0.007, EMBER, "chest", verts=5, glow=True)
    o += tube([m3((p[0] - 0.005, p[1], p[2] - 0.04), s) for p in base[1:]], 0.007, WATER, "chest", verts=5, glow=True)
    return split(o, "ObsFace")
mirror(surge)

sculpt()
rig = kit.skeleton("GuppyRig", BONES)
kit.bind(rig, "Body")
# ================================================================ animations
# Rotations are in armature space about each bone's own pivot, in degrees:
#   X+ tips forward/down (head nods down, tail lifts up, legs swing back)
#   Y  rolls around the forward axis (crest.L: Y- raises it, crest.R: Y+)
#   Z+ turns toward his left (+X); on the tail it swings the tip to his right
# Lids: X+ closes (168 = shut, 36 = Obsidian focus). Growth bones scale 0..1.
from mathutils import Euler, Quaternion
bpy.context.scene.render.fps = 24
ALL = list(BONES.keys())
LID = ["lid.L", "lid.R"]


def clip(name, frames, tracks, loop=True, lids=0.0, grow=1.0, lid_y=0.0):
    """tracks: {bone: [(frame, rot, loc?, scale?)]}. Bones left out hold rest
    (lids and growth bones hold the given defaults) for the whole clip."""
    ad = rig.animation_data or rig.animation_data_create()
    act = bpy.data.actions.new(name)
    ad.action = act
    for bn in ALL:
        pb = rig.pose.bones[bn]
        pb.rotation_mode = 'QUATERNION'
        rb = rig.data.bones[bn].matrix_local.to_3x3()
        rbi = rb.inverted()
        keys = tracks.get(bn)
        if keys is None:
            if bn in LID:
                keys = [(0, (lids, -lid_y if bn == "lid.L" else lid_y, 0))]
            elif bn in GROW:
                keys = [(0, (0, 0, 0), (0, 0, 0), grow)]
            else:
                keys = [(0, (0, 0, 0))]
        keys = sorted(keys, key=lambda k: k[0])
        if loop and keys[-1][0] != frames:
            keys = keys + [(frames,) + tuple(keys[0][1:])]
        if not loop and len(keys) == 1:
            keys = keys + [(frames,) + tuple(keys[0][1:])]
        for k in keys:
            f = k[0]
            rot = k[1] if len(k) > 1 else (0, 0, 0)
            loc = k[2] if len(k) > 2 else (0, 0, 0)
            sc = k[3] if len(k) > 3 else (grow if bn in GROW else 1.0)
            rw = Euler([math.radians(a) for a in rot], 'XYZ').to_matrix()
            pb.rotation_quaternion = (rbi @ rw @ rb).to_quaternion()
            pb.location = rbi @ Vector(loc)
            pb.scale = (sc, sc, sc)
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("location", frame=f)
            pb.keyframe_insert("scale", frame=f)
    track = ad.nla_tracks.new()
    track.name = name
    st = track.strips.new(name, 0, act)
    st.name = name
    ad.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = (0, 0, 0)
        pb.scale = (1, 1, 1)


def blinks(frames_at, base=0.0, total=None, yaw=0.0):
    out = {}
    for bn, y in (("lid.L", -yaw), ("lid.R", yaw)):
        k = [(0, (base, y, 0))]
        for f in frames_at:
            k += [(f - 3, (base, y, 0)), (f, (168, 0, 0)), (f + 3, (base, y, 0))]
        out[bn] = k
    return out


def both(d, side_key, keys_L, mirror_y=True, mirror_z=False):
    """Add a crest/leg track to both sides; mirror Y (and Z) for the right."""
    d[side_key + ".L"] = keys_L
    out = []
    for k in keys_L:
        r = k[1]
        out.append((k[0], (r[0], -r[1] if mirror_y else r[1], -r[2] if mirror_z else r[2])) + tuple(k[2:]))
    d[side_key + ".R"] = out
    return d


# ---- idle: breathing, a slow look shift, tail sway, one blink
t = {
    "root": [(0, (0, 0, 0), (0, 0, 0)), (36, (0, 0, 0), (0, 0, 0.008))],
    "chest": [(0, (0, 0, 0)), (36, (-3, 0, 0))],
    "head": [(0, (3, 0, -4)), (36, (-2, 0, 4))],
    "tail1": [(0, (0, 0, 6)), (36, (3, 0, -6))],
    "tail2": [(0, (2, 0, 8)), (36, (4, 0, -8))],
    "tail3": [(0, (5, 0, 9)), (36, (7, 0, -9))],
    "club": [(0, (0, 0, 6)), (36, (0, 0, -6))],
}
both(t, "crest", [(0, (0, -3, 0)), (36, (0, 4, 0))])
t.update(blinks([54]))
clip("idle", 72, t)

# ---- look: curious head turns and tilts
t = {
    "head": [(0, (0, 0, 0)), (18, (-8, 0, 30)), (34, (-8, 16, 30)), (52, (0, 0, 0)), (70, (-5, 0, -32)), (86, (-5, -18, -32)), (108, (0, 0, 0))],
    "chest": [(0, (0, 0, 0)), (18, (0, 0, 9)), (52, (0, 0, 0)), (70, (0, 0, -9)), (108, (0, 0, 0))],
    "tail1": [(0, (0, 0, 0)), (18, (4, 0, 12)), (52, (0, 0, 0)), (70, (4, 0, -12)), (108, (0, 0, 0))],
    "tail2": [(0, (0, 0, 0)), (20, (4, 0, 12)), (54, (0, 0, 0)), (72, (4, 0, -12)), (108, (0, 0, 0))],
}
both(t, "crest", [(0, (0, 0, 0)), (30, (0, -14, 0)), (40, (0, -6, 0)), (82, (0, 6, 0)), (92, (0, -10, 0)), (108, (0, 0, 0))], mirror_y=False)
t.update(blinks([46, 96]))
clip("look", 120, t)

# ---- bounce: excited hops
t = {
    "root": [(0, (0, 0, 0), (0, 0, -0.025)), (8, (0, 0, 0), (0, 0, 0.15)), (14, (0, 0, 0), (0, 0, 0.0)), (17, (0, 0, 0), (0, 0, -0.03))],
    "chest": [(0, (7, 0, 0)), (8, (-10, 0, 0)), (14, (4, 0, 0)), (17, (8, 0, 0))],
    "head": [(0, (4, 0, 0)), (8, (-10, 0, 0)), (17, (5, 0, 0))],
    "tail1": [(0, (-4, 0, 0)), (8, (18, 0, 0)), (17, (-6, 0, 0))],
    "tail2": [(0, (-2, 0, 0)), (9, (16, 0, 0)), (17, (-4, 0, 0))],
    "tail3": [(0, (0, 0, 0)), (10, (14, 0, 0)), (17, (0, 0, 0))],
}
both(t, "arm", [(0, (8, 0, 0)), (8, (-30, 0, 0)), (17, (8, 0, 0))], mirror_y=False)
both(t, "leg", [(0, (-6, 0, 0)), (8, (30, 0, 0)), (17, (-6, 0, 0))], mirror_y=False)
both(t, "crest", [(0, (0, 6, 0)), (8, (0, -18, 0)), (17, (0, 6, 0))])
clip("bounce", 20, t)

# ---- happy: two little hops, fast tail wag, head tilts side to side
t = {
    "root": [(0, (0, 0, 0), (0, 0, 0)), (6, (0, 0, 0), (0, 0, 0.08)), (12, (0, 0, 0), (0, 0, 0)), (18, (0, 0, 0), (0, 0, 0.08)), (24, (0, 0, 0), (0, 0, 0)), (48, (0, 0, 0), (0, 0, 0))],
    "head": [(0, (0, 14, 0)), (12, (-6, -14, 0)), (24, (0, 14, 0)), (36, (-6, -14, 0))],
    "chest": [(0, (0, 0, 0)), (6, (-8, 0, 0)), (12, (2, 0, 0)), (18, (-8, 0, 0)), (24, (0, 0, 0))],
    "tail1": [(f, (10, 0, 24 if (f // 6) % 2 == 0 else -24)) for f in range(0, 48, 6)],
    "tail2": [(f + 2, (8, 0, 28 if (f // 6) % 2 == 0 else -28)) for f in range(0, 46, 6)],
    "tail3": [(f + 3, (6, 0, 30 if (f // 6) % 2 == 0 else -30)) for f in range(0, 45, 6)],
}
both(t, "crest", [(0, (0, -12, 0)), (12, (0, 4, 0)), (24, (0, -12, 0)), (36, (0, 4, 0))])
both(t, "arm", [(0, (0, 0, 0)), (6, (-18, 0, 0)), (12, (0, 0, 0)), (18, (-18, 0, 0)), (24, (0, 0, 0))], mirror_y=False)
clip("happy", 48, t)

# ---- alert: snaps up and holds (one-shot)
t = {
    "root": [(0, (0, 0, 0), (0, 0, 0)), (5, (0, 0, 0), (0, 0, 0.045)), (16, (0, 0, 0), (0, 0, 0.03))],
    "chest": [(0, (0, 0, 0)), (5, (-14, 0, 0)), (16, (-10, 0, 0))],
    "head": [(0, (0, 0, 0)), (5, (-18, 0, 0)), (16, (-12, 0, 0))],
    "tail1": [(0, (0, 0, 0)), (6, (16, 0, 0)), (16, (12, 0, 0))],
    "tail2": [(0, (0, 0, 0)), (7, (14, 0, 0)), (16, (10, 0, 0))],
}
both(t, "crest", [(0, (0, 0, 0)), (5, (0, -28, 0)), (16, (0, -22, 0))])
both(t, "arm", [(0, (0, 0, 0)), (5, (-8, 0, 0)), (16, (-6, 0, 0))], mirror_y=False)
clip("alert", 16, t, loop=False)

# ---- anticipate: crouched, rear up, tail lashing (combat ready)
t = {
    "root": [(0, (0, 0, 0), (0, 0, -0.03)), (16, (0, 0, 0), (0.006, 0, -0.035))],
    "pelvis": [(0, (-5, 0, 0)), (16, (-6, 0, 0))],
    "chest": [(0, (10, 0, 0)), (16, (12, 0, 0))],
    "head": [(0, (-14, 0, 0)), (16, (-12, 0, 3))],
    "tail1": [(0, (10, 0, 18)), (16, (10, 0, -18))],
    "tail2": [(2, (8, 0, 24)), (18, (8, 0, -24))],
    "tail3": [(4, (6, 0, 26)), (20, (6, 0, -26))],
}
both(t, "crest", [(0, (0, 14, 0)), (16, (0, 10, 0))])
both(t, "arm", [(0, (-12, 0, 0))], mirror_y=False)
both(t, "leg", [(0, (10, 0, 0))], mirror_y=False)
t.update({"lid.L": [(0, (20, 0, 0))], "lid.R": [(0, (20, 0, 0))]})
clip("anticipate", 32, t)

# ---- hit: a quick flinch (one-shot)
t = {
    "root": [(0, (0, 0, 0), (0, 0, 0)), (3, (0, -8, 0), (0, 0.05, 0.01)), (12, (0, 0, 0), (0, 0, 0))],
    "head": [(0, (0, 0, 0)), (3, (12, 0, 16)), (12, (0, 0, 0))],
    "lid.L": [(0, (0, 0, 0)), (2, (168, 0, 0)), (8, (168, 0, 0)), (12, (0, 0, 0))],
}
t["lid.R"] = list(t["lid.L"])
clip("hit", 12, t, loop=False)

# ---- ko: tips onto his side, eyes shut (one-shot, holds)
t = {
    "root": [(0, (0, 0, 0), (0, 0, 0)), (8, (0, 30, 0), (-0.05, 0, 0.05)), (16, (0, 92, 0), (-0.24, 0, 0.19)), (20, (0, 86, 0), (-0.24, 0, 0.17)), (30, (0, 90, 0), (-0.24, 0, 0.18))],
    "head": [(0, (0, 0, 0)), (16, (14, 0, 0)), (30, (16, 0, 0))],
    "tail1": [(0, (0, 0, 0)), (16, (-4, 0, 12)), (30, (-4, 0, 14))],
    "tail2": [(0, (0, 0, 0)), (18, (-4, 0, 14)), (30, (-4, 0, 16))],
    "lid.L": [(0, (0, 0, 0)), (10, (168, 0, 0)), (30, (168, 0, 0))],
}
t["lid.R"] = list(t["lid.L"])
both(t, "arm", [(0, (0, 0, 0)), (16, (-26, 0, 0)), (30, (-30, 0, 0))], mirror_y=False)
both(t, "leg", [(0, (0, 0, 0)), (16, (26, 0, 0)), (30, (30, 0, 0))], mirror_y=False)
both(t, "crest", [(0, (0, 0, 0)), (16, (0, 14, 0))])
clip("ko", 30, t, loop=False)

# ---- recover: rolls back up and shakes it off (one-shot)
t = {
    "root": [(0, (0, 90, 0), (-0.24, 0, 0.18)), (10, (0, 20, 0), (-0.04, 0, 0.06)), (14, (0, -6, 0), (0, 0, 0.0)), (18, (0, 0, 0), (0, 0, 0))],
    "head": [(0, (16, 0, 0)), (14, (0, 0, 0)), (20, (0, 0, 22)), (23, (0, 0, -22)), (26, (0, 0, 18)), (29, (0, 0, -14)), (34, (0, 0, 0))],
    "lid.L": [(0, (168, 0, 0)), (12, (168, 0, 0)), (16, (0, 0, 0)), (34, (0, 0, 0))],
}
t["lid.R"] = list(t["lid.L"])
both(t, "crest", [(18, (0, 0, 0)), (21, (0, -16, 0)), (24, (0, 10, 0)), (30, (0, 0, 0))])
clip("recover", 36, t, loop=False)

# ---- walk: diagonal gait with body sway
t = {
    "root": [(0, (0, 0, 0), (0, 0, 0)), (5, (0, 0, 0), (0, 0, 0.014)), (10, (0, 0, 0), (0, 0, 0)), (15, (0, 0, 0), (0, 0, 0.014))],
    "arm.L": [(0, (-28, 0, 0)), (10, (26, 0, 0))],
    "arm.R": [(0, (26, 0, 0)), (10, (-28, 0, 0))],
    "leg.R": [(0, (-26, 0, 0)), (10, (24, 0, 0))],
    "leg.L": [(0, (24, 0, 0)), (10, (-26, 0, 0))],
    "chest": [(0, (0, 0, 7)), (10, (0, 0, -7))],
    "pelvis": [(0, (0, 0, -5)), (10, (0, 0, 5))],
    "head": [(0, (0, 0, -5)), (10, (0, 0, 5))],
    "tail1": [(2, (2, 0, -12)), (12, (2, 0, 12))],
    "tail2": [(4, (2, 0, -15)), (14, (2, 0, 15))],
    "tail3": [(6, (4, 0, -16)), (16, (4, 0, 16))],
}
clip("walk", 20, t)

# ---- ride: on the shoulder; low, gripping, tail curled round, looking about
t = {
    "root": [(0, (0, 0, 0), (0, 0, -0.03)), (48, (0, 0, 0), (0, 0, -0.024))],
    "chest": [(0, (2, 0, 0)), (48, (-1, 0, 0))],
    "head": [(0, (-4, 0, 0)), (24, (-8, 4, 22)), (56, (-4, 0, 0)), (78, (-2, -6, -18))],
    "tail1": [(0, (-6, 0, 24))], "tail2": [(0, (-8, 0, 34))], "tail3": [(0, (-6, 0, 34)), (48, (-6, 0, 28))],
    "club": [(0, (0, 0, 10)), (48, (0, 0, 2))],
}
both(t, "arm", [(0, (-12, 10, 0))])
both(t, "leg", [(0, (14, 10, 0))])
both(t, "crest", [(0, (0, 2, 0)), (24, (0, -6, 0)), (56, (0, 2, 0))])
t.update(blinks([40, 86]))
clip("ride", 96, t)

# ---- fly: streamlined, legs swept back, fins laid flat, tail fluttering
t = {
    "root": [(0, (0, -5, 0)), (6, (0, 5, 0))],
    "head": [(0, (-6, 0, 0))],
    "tail1": [(0, (-2, 0, 5)), (6, (-2, 0, -5))],
    "tail2": [(1, (0, 0, 7)), (7, (0, 0, -7))],
    "tail3": [(2, (0, 0, 9)), (8, (0, 0, -9))],
}
both(t, "arm", [(0, (55, 0, 0))], mirror_y=False)
both(t, "leg", [(0, (60, 0, 0))], mirror_y=False)
both(t, "crest", [(0, (0, 22, 0)), (6, (0, 16, 0))])
t.update({"lid.L": [(0, (16, 0, 0))], "lid.R": [(0, (16, 0, 0))]})
clip("fly", 12, t)

# ---- chamber: loaded on the blaster; compact, tail curled, ready
t = {
    "root": [(0, (0, 0, 0), (0, 0, -0.035)), (36, (0, 0, 0), (0, 0, -0.03))],
    "chest": [(0, (2, 0, 0)), (36, (-1, 0, 0))],
    "head": [(0, (-4, 0, 0)), (36, (-6, 0, 3))],
    "tail1": [(0, (-4, 0, 30))], "tail2": [(0, (-6, 0, 42))], "tail3": [(0, (-4, 0, 40)), (36, (-4, 0, 34))],
}
both(t, "arm", [(0, (-18, 6, 0))])
both(t, "leg", [(0, (22, 6, 0))])
t.update(blinks([44]))
clip("chamber", 72, t)

# ---- charge: braced and trembling while the Burst charges
t = {
    "root": [(f, (0, 0, 0), ((0.006 if f % 4 == 0 else -0.006), 0, -0.045)) for f in range(0, 16, 2)],
    "chest": [(0, (12, 0, 0))],
    "head": [(0, (-10, 0, 0))],
    "tail1": [(0, (20, 0, 0))], "tail2": [(0, (16, 0, 0))],
}
both(t, "crest", [(0, (0, -18, 0)), (8, (0, -24, 0))])
both(t, "arm", [(0, (-14, 0, 0))], mirror_y=False)
both(t, "leg", [(0, (12, 0, 0))], mirror_y=False)
t.update({"lid.L": [(0, (24, 0, 0))], "lid.R": [(0, (24, 0, 0))]})
clip("charge", 16, t)

# ---- transform: crouch and shake, then burst up as the crystals grow out
t = {
    "root": [(0, (0, 0, 0), (0, 0, 0)), (10, (0, 0, 0), (0, 0, -0.045))]
        + [(f, (0, 0, 0), ((0.012 if f % 2 else -0.012), 0, -0.05)) for f in range(12, 21)]
        + [(24, (0, 0, 0), (0, 0, 0.16)), (32, (0, 0, 0), (0, 0, -0.02)), (40, (0, 0, 0), (0, 0, 0.01)), (60, (0, 0, 0), (0, 0, 0.01))],
    "chest": [(0, (0, 0, 0)), (10, (14, 0, 0)), (20, (14, 0, 0)), (24, (-20, 0, 0)), (32, (6, 0, 0)), (44, (-8, 0, 0)), (60, (-8, 0, 0))],
    "head": [(0, (0, 0, 0)), (10, (18, 0, 0)), (20, (18, 0, 0)), (25, (-26, 0, 0)), (34, (-4, 0, 0)), (46, (-6, 0, 6)), (60, (-6, 0, 6))],
    "tail1": [(0, (0, 0, 0)), (10, (-6, 0, 0)), (24, (24, 0, 0)), (34, (6, 0, 0)), (60, (8, 0, 0))],
    "tail2": [(0, (0, 0, 0)), (11, (-6, 0, 0)), (25, (22, 0, 0)), (35, (4, 0, 0)), (60, (6, 0, 0))],
    "lid.L": [(0, (0, 0, 0)), (8, (168, 0, 0)), (22, (168, 0, 0)), (26, (50, -12, 0)), (60, (50, -12, 0))],
    "lid.R": [(0, (0, 0, 0)), (8, (168, 0, 0)), (22, (168, 0, 0)), (26, (50, 12, 0)), (60, (50, 12, 0))],
}
both(t, "crest", [(0, (0, 0, 0)), (10, (0, 14, 0)), (20, (0, 14, 0)), (24, (0, -30, 0)), (34, (0, -6, 0)), (60, (0, -10, 0))])
both(t, "arm", [(0, (0, 0, 0)), (10, (-14, 0, 0)), (24, (-22, 0, 0)), (32, (-4, 0, 0)), (60, (-6, 0, 0))], mirror_y=False)
for g in GROW:
    t[g] = [(0, (0, 0, 0), (0, 0, 0), 0.01), (21, (0, 0, 0), (0, 0, 0), 0.01), (27, (0, 0, 0), (0, 0, 0), 1.25), (33, (0, 0, 0), (0, 0, 0), 0.92), (39, (0, 0, 0), (0, 0, 0), 1.0), (60, (0, 0, 0), (0, 0, 0), 1.0)]
clip("transform", 60, t, loop=False)

# ---- obs_idle: chest out, slow confident scan, fins flicking
t = {
    "root": [(0, (0, 0, 0), (0, 0, 0.012)), (32, (0, 0, 0), (0, 0, 0.02))],
    "chest": [(0, (-8, 0, 0)), (32, (-11, 0, 0))],
    "head": [(0, (-6, 0, 8)), (32, (-8, 0, -8))],
    "tail1": [(0, (8, 0, 6)), (32, (10, 0, -6))],
    "tail2": [(0, (6, 0, 8)), (32, (8, 0, -8))],
    "tail3": [(0, (6, 0, 8)), (32, (8, 0, -10))],
    "club": [(0, (0, 0, 8)), (32, (0, 0, -8))],
}
both(t, "crest", [(0, (0, -10, 0)), (16, (0, -15, 0)), (32, (0, -8, 0)), (48, (0, -14, 0))])
t.update(blinks([50], base=50, yaw=12))
clip("obs_idle", 64, t, lids=50, lid_y=12)

# ---- obs_attack: wind up and lunge (one-shot)
t = {
    "root": [(0, (0, 0, 0), (0, 0, 0.012)), (6, (0, 0, 0), (0, 0.06, -0.02)), (10, (0, 0, 0), (0, -0.14, 0.03)), (18, (0, 0, 0), (0, -0.04, 0.01)), (24, (0, 0, 0), (0, 0, 0.012))],
    "chest": [(0, (-8, 0, 0)), (6, (12, 0, 0)), (10, (-14, 0, 0)), (24, (-8, 0, 0))],
    "head": [(0, (-6, 0, 0)), (6, (8, 0, 0)), (10, (-12, 0, 0)), (24, (-6, 0, 0))],
    "tail1": [(0, (8, 0, 0)), (6, (24, 0, 0)), (10, (-8, 0, 30)), (18, (4, 0, 10)), (24, (8, 0, 0))],
    "tail2": [(0, (6, 0, 0)), (7, (20, 0, 0)), (11, (-8, 0, 34)), (24, (6, 0, 0))],
}
both(t, "crest", [(0, (0, -10, 0)), (6, (0, 8, 0)), (10, (0, -32, 0)), (24, (0, -10, 0))])
clip("obs_attack", 24, t, loop=False, lids=50, lid_y=12)

# ---- obs_charge: the powered form bracing, energy building
t = {
    "root": [(f, (0, 0, 0), ((0.008 if f % 4 == 0 else -0.008), 0, -0.03)) for f in range(0, 16, 2)],
    "chest": [(0, (10, 0, 0))], "head": [(0, (-14, 0, 0))],
    "tail1": [(0, (24, 0, 0))], "tail2": [(0, (20, 0, 0))],
}
both(t, "crest", [(0, (0, -26, 0)), (8, (0, -32, 0))])
clip("obs_charge", 16, t, lids=50, lid_y=12)

kit.export(OUT)
print("EXPORTED", OUT)
