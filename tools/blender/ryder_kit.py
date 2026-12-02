"""Extra modeling tools for hero characters (first used for Ryder).

  mesh()    raw mesh with per-face colors and per-vertex bone weights
  sheet()   a curved cloth surface from a function, with thickness, a color
            pattern (e.g. a woven zigzag) and smooth weights across bones
  sculpt()  fuse every part tagged with o["skin"] == tag into one smooth
            organic surface (voxel remesh), keeping colors and bones
  torso_w() soft weights for clothing that spans chest, belly, hips and legs
"""
import math
import bpy
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import kit


def lift(c):
    a = c[3] if len(c) > 3 else 0.0
    if kit.LIFT:
        return (c[0] ** (1 / 2.2), c[1] ** (1 / 2.2), c[2] ** (1 / 2.2), a)
    return (c[0], c[1], c[2], a)


def _apply(o, mod):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    o.select_set(False)


def mesh(name, verts, faces, face_cols, vgroups, smooth=True, glow=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    attr = me.color_attributes.new("Color", 'BYTE_COLOR', 'CORNER')
    for p in me.polygons:
        c = lift(face_cols[p.index])
        for li in p.loop_indices:
            attr.data[li].color_srgb = c
    me.color_attributes.active_color = attr
    groups = {}
    for vi, ws in enumerate(vgroups):
        for b, w in ws:
            if w <= 0:
                continue
            if b not in groups:
                groups[b] = o.vertex_groups.new(name=b)
            groups[b].add([vi], w, 'REPLACE')
    for p in me.polygons:
        p.use_smooth = smooth
    o["glow"] = 1 if glow else 0
    kit._parts.append(o)
    return o


def sheet(fn, nu, nv, colfn, groupfn, thick=0.012, closed_u=False, smooth=True, name="sheet"):
    """fn(u, v) -> point, u and v in [0, 1]. colfn(u, v) -> color for the face
    whose center is (u, v). groupfn(point) -> [(bone, weight), ...]."""
    us = [i / nu for i in range(nu)] if closed_u else [i / nu for i in range(nu + 1)]
    vs = [j / nv for j in range(nv + 1)]
    verts, vg = [], []
    for u in us:
        for v in vs:
            p = Vector(fn(u, v))
            verts.append(p)
            vg.append(groupfn(p))
    cols, faces = [], []
    rows = len(vs)
    nU = len(us)
    for i in range(nu if closed_u else nu):
        i2 = (i + 1) % nU
        for j in range(nv):
            a, b = i * rows + j, i2 * rows + j
            faces.append((a, b, b + 1, a + 1))
            cols.append(colfn((i + 0.5) / nu, (j + 0.5) / nv))
    o = mesh(name, verts, faces, cols, vg, smooth)
    if thick > 0:
        m = o.modifiers.new("sol", 'SOLIDIFY')
        m.thickness = thick
        m.offset = 0.0
        m.use_even_offset = True
        _apply(o, m)
    return o


def _smooth_weights(obj, repeat=3, keep=0.5):
    me = obj.data
    nv = len(me.vertices)
    ng = len(obj.vertex_groups)
    if ng < 2:
        return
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
    W /= np.maximum(W.sum(1, keepdims=True), 1e-6)
    for gi, g in enumerate(obj.vertex_groups):
        g.remove(list(range(nv)))
        idx = np.nonzero(W[:, gi] > 0.01)[0]
        for i in idx:
            g.add([int(i)], float(W[i, gi]), 'REPLACE')


def skin(o, tag):
    for x in (o if isinstance(o, list) else [o]):
        x["skin"] = tag
    return o


def soft_normals(o, iterations=40):
    """Anime-style shading: copy normals from a heavily smoothed duplicate,
    so toon light bands follow the big forms instead of small ripples."""
    d = o.copy()
    d.data = o.data.copy()
    bpy.context.scene.collection.objects.link(d)
    sm = d.modifiers.new("ns", 'SMOOTH')
    sm.factor = 1.0
    sm.iterations = iterations
    _apply(d, sm)
    dt = o.modifiers.new("dt", 'DATA_TRANSFER')
    dt.object = d
    dt.use_loop_data = True
    dt.data_types_loops = {'CUSTOM_NORMAL'}
    dt.loop_mapping = 'TOPOLOGY'
    _apply(o, dt)
    bpy.data.objects.remove(d, do_unlink=True)


def sculpt(tag, voxel=0.006, target_faces=5000, smooth_iter=4, blur=1, weight_blur=0, normals=0):
    """Fuse all parts tagged `tag` into one smooth surface. Each new vertex
    takes the color and bone of the nearest original part."""
    parts = [o for o in kit._parts if o.get("skin") == tag]
    if not parts:
        return None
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
    if len(dups) > 1:
        bpy.ops.object.join()
    src = bpy.context.active_object
    tgt = src.copy()
    tgt.data = src.data.copy()
    bpy.context.scene.collection.objects.link(tgt)
    tgt.vertex_groups.clear()
    for a in list(tgt.data.color_attributes):
        tgt.data.color_attributes.remove(a)
    m = tgt.modifiers.new("rm", 'REMESH')
    m.mode = 'VOXEL'
    m.voxel_size = voxel
    _apply(tgt, m)
    if smooth_iter:
        sm = tgt.modifiers.new("sm", 'LAPLACIANSMOOTH')
        sm.lambda_factor = 0.5
        sm.iterations = smooth_iter
        sm.use_volume_preserve = True
        _apply(tgt, sm)
    faces = len(tgt.data.polygons)
    if faces > target_faces:
        dc = tgt.modifiers.new("dc", 'DECIMATE')
        dc.ratio = target_faces / faces
        dc.use_collapse_triangulate = True
        _apply(tgt, dc)
        sm2 = tgt.modifiers.new("sm2", 'SMOOTH')
        sm2.factor = 0.35
        sm2.iterations = 2
        _apply(tgt, sm2)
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
        best = max(v.groups, key=lambda g: g.weight) if len(v.groups) else None
        face_grp.append(best.group if best else 0)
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
    for _ in range(blur):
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
    if weight_blur:
        _smooth_weights(tgt, repeat=weight_blur)
    for p in tgt.data.polygons:
        p.use_smooth = True
    tgt.data.materials.clear()
    if normals:
        soft_normals(tgt, normals)
    tgt["glow"] = 0
    tgt["skin"] = ""
    tgt.name = "sculpt_" + tag
    for o in parts + [src]:
        if o in kit._parts:
            kit._parts.remove(o)
        bpy.data.objects.remove(o, do_unlink=True)
    kit._parts.append(tgt)
    print("SCULPT", tag, len(tgt.data.polygons))
    return tgt


def _ramp(z, z0, z1):
    return min(max((z - z0) / (z1 - z0), 0.0), 1.0)


def torso_w(p, legs=True):
    """Soft weights for torso clothing by height (and side, for coat tails)."""
    x, y, z = p
    if z >= 1.34:
        return [("chest", 1.0)]
    if z >= 1.18:
        t = _ramp(z, 1.18, 1.34)
        return [("chest", t), ("spine", 1 - t)]
    if z >= 1.0:
        t = _ramp(z, 1.0, 1.18)
        return [("spine", t), ("hips", 1 - t)]
    if not legs or z >= 0.9:
        return [("hips", 1.0)]
    # coat tails: follow the hips, with a little of the thigh on each side
    t = _ramp(0.9 - z, 0.0, 0.4) * min(abs(x) / 0.18, 1.0) * 0.45
    side = "thigh.L" if x > 0 else "thigh.R"
    return [("hips", 1.0 - t), (side, t)]


def weave(base, edge, zig, dot, n=14, rows=(0.14, 0.86)):
    """Woven blanket pattern: teal edge bands with a thin gold line, an orange
    field and one bold red zigzag through the middle."""
    def f(u, v):
        if v < rows[0] or v > rows[1]:
            return edge
        if v < rows[0] + 0.07 or v > rows[1] - 0.07:
            return dot
        tri = abs((u * n) % 2.0 - 1.0)
        c = 0.32 + 0.36 * tri
        if abs(v - c) < 0.09:
            return zig
        return base
    return f
