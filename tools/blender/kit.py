"""Grub Shooter character kit for Blender (run headless with `python3 build_x.py`).

Characters are built from simple parts (rounded boxes, spheres, tubes), each
part rigidly bound to one bone of a shared skeleton, colored with vertex
colors, then joined into one mesh with two materials: TOON (vertex color) and
GLOW (emissive, for energy parts). Animations are keyed per bone and exported
as separate glTF animations. Godot swaps the materials for the Toon shader.

Coordinates: meters, Z up, feet on Z = 0, the character faces -Y.
"""
import math
import bpy
import bmesh
from mathutils import Vector, Euler, Matrix

# ------------------------------------------------------------------ scene


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scn = bpy.context.scene
    scn.render.fps = 24
    return scn


# Godot's glTF import gamma-decodes vertex colors a second time. With LIFT on,
# palette values render as written (the Raider was tuned before this, so it's off there).
LIFT = False


def _color_attr(obj, col):
    """RGB = color. Alpha = gloss (1 for metal, 0 for cloth/skin), read by
    the Godot toon shader."""
    me = obj.data
    attr = me.color_attributes.new("Color", 'BYTE_COLOR', 'CORNER')
    c = (col[0], col[1], col[2], col[3] if len(col) > 3 else 0.0)
    if LIFT:
        c = (c[0] ** (1 / 2.2), c[1] ** (1 / 2.2), c[2] ** (1 / 2.2), c[3])
    for i in range(len(attr.data)):
        attr.data[i].color_srgb = c
    me.color_attributes.active_color = attr


_parts = []


def _finish(obj, col, bone, glow, smooth):
    obj.data.materials.clear()
    obj["glow"] = 1 if glow else 0
    _color_attr(obj, col)
    vg = obj.vertex_groups.new(name=bone)
    vg.add(list(range(len(obj.data.vertices))), 1.0, 'REPLACE')
    for p in obj.data.polygons:
        p.use_smooth = smooth
    _parts.append(obj)
    return obj


def _xf(obj, loc, rot, scl):
    obj.location = loc
    obj.rotation_euler = Euler([math.radians(a) for a in rot])
    obj.scale = scl
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.select_set(False)


def box(size, loc, col, bone, rot=(0, 0, 0), bevel=0.25, taper=(1.0, 1.0), glow=False, segs=2):
    """Rounded box. bevel is a fraction of the smallest side. taper scales the
    top (+Z) face in X and Y for wedge shapes (chests, shins)."""
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.active_object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if taper != (1.0, 1.0):
        for v in o.data.vertices:
            if v.co.z > 0:
                v.co.x *= taper[0]
                v.co.y *= taper[1]
    if bevel > 0:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(size) * bevel, segments=segs, affect='EDGES', profile=0.5)
        bm.to_mesh(o.data)
        bm.free()
    _xf(o, loc, rot, (1, 1, 1))
    return _finish(o, col, bone, glow, True)


def ball(r, loc, col, bone, scale=(1, 1, 1), rot=(0, 0, 0), seg=14, rings=9, glow=False):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, segments=seg, ring_count=rings)
    o = bpy.context.active_object
    _xf(o, loc, rot, scale)
    return _finish(o, col, bone, glow, True)


def cyl(r, depth, loc, col, bone, rot=(0, 0, 0), r2=None, verts=12, glow=False, smooth=True, cap=True):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r if r2 is None else r2, depth=depth,
                                    end_fill_type='NGON' if cap else 'NOTHING')
    o = bpy.context.active_object
    _xf(o, loc, rot, (1, 1, 1))
    return _finish(o, col, bone, glow, smooth)


def torus(r_major, r_minor, loc, col, bone, rot=(0, 0, 0), scale=(1, 1, 1), seg=16, glow=False):
    bpy.ops.mesh.primitive_torus_add(major_radius=r_major, minor_radius=r_minor, major_segments=seg, minor_segments=6)
    o = bpy.context.active_object
    _xf(o, loc, rot, scale)
    return _finish(o, col, bone, glow, True)


def tube(points, r, col, bone, verts=8, glow=False):
    """A tube along a list of points (straps, hoses, cables)."""
    pts = [Vector(p) for p in points]
    made = []
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        d = b - a
        mid = (a + b) / 2
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=d.length + r * 0.6)
        o = bpy.context.active_object
        o.rotation_mode = 'QUATERNION'
        o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
        o.location = mid
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        o.select_set(False)
        made.append(_finish(o, col, bone, glow, True))
    return made


def limb(bone_name, r1, r2, col, verts=12, inset=0.0, rig_bones=None):
    """A tapered tube along a skeleton bone (sleeves, legs)."""
    h, t, _ = (rig_bones or HUMAN_BONES)[bone_name]
    a, b = Vector(h), Vector(t)
    d = b - a
    a = a + d.normalized() * inset
    b = b - d.normalized() * inset
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=d.length)
    o = bpy.context.active_object
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    o.location = (a + b) / 2
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.select_set(False)
    return _finish(o, col, bone_name, False, True)


def joint(bone_name, r, col, at="head", scale=(1, 1, 1), rig_bones=None):
    h, t, _ = (rig_bones or HUMAN_BONES)[bone_name]
    return ball(r, h if at == "head" else t, col, bone_name, scale=scale)


def stripes(loc, size, col_a, col_b, bone, count=5, rot=(0, 0, 0), axis=0):
    """Hazard stripes: alternating thin slabs laid side by side."""
    for i in range(count):
        s = list(size)
        s[axis] = size[axis] / count
        p = list(loc)
        p[axis] = loc[axis] - size[axis] / 2 + s[axis] * (i + 0.5)
        box(s, p, col_a if i % 2 == 0 else col_b, bone, rot=rot, bevel=0.05, segs=1)


# ------------------------------------------------------------------ skeleton

HUMAN_BONES = {
    # name: (head, tail, parent)
    "root": ((0, 0, 0), (0, 0.25, 0), None),
    "hips": ((0, 0, 0.92), (0, 0, 1.06), "root"),
    "spine": ((0, 0, 1.06), (0, 0, 1.26), "hips"),
    "chest": ((0, 0, 1.26), (0, 0, 1.56), "spine"),
    "neck": ((0, 0, 1.56), (0, 0, 1.66), "chest"),
    "head": ((0, 0, 1.66), (0, 0, 1.98), "neck"),
    "shoulder.L": ((0.08, 0, 1.52), (0.3, 0, 1.54), "chest"),
    "upper_arm.L": ((0.34, 0, 1.52), (0.46, 0, 1.22), "shoulder.L"),
    "forearm.L": ((0.46, 0, 1.22), (0.52, -0.02, 0.94), "upper_arm.L"),
    "hand.L": ((0.52, -0.02, 0.94), (0.54, -0.03, 0.8), "forearm.L"),
    "shoulder.R": ((-0.08, 0, 1.52), (-0.3, 0, 1.54), "chest"),
    "upper_arm.R": ((-0.34, 0, 1.52), (-0.46, 0, 1.22), "shoulder.R"),
    "forearm.R": ((-0.46, 0, 1.22), (-0.52, -0.02, 0.94), "upper_arm.R"),
    "hand.R": ((-0.52, -0.02, 0.94), (-0.54, -0.03, 0.8), "forearm.R"),
    "thigh.L": ((0.15, 0, 0.92), (0.16, 0, 0.5), "hips"),
    "shin.L": ((0.16, 0, 0.5), (0.16, 0.02, 0.1), "thigh.L"),
    "foot.L": ((0.16, 0.02, 0.1), (0.16, -0.16, 0.04), "shin.L"),
    "thigh.R": ((-0.15, 0, 0.92), (-0.16, 0, 0.5), "hips"),
    "shin.R": ((-0.16, 0, 0.5), (-0.16, 0.02, 0.1), "thigh.R"),
    "foot.R": ((-0.16, 0.02, 0.1), (-0.16, -0.16, 0.04), "shin.R"),
    "pack": ((0, 0.22, 1.3), (0, 0.22, 1.6), "chest"),
    "prop.R": ((-0.54, -0.03, 0.86), (-0.54, -0.25, 0.86), "hand.R"),
}


def skeleton(name="Rig", bones=None, scale=1.0):
    bones = bones or HUMAN_BONES
    arm = bpy.data.armatures.new(name)
    obj = bpy.data.objects.new(name, arm)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.edit_bones
    for n, (h, t, par) in bones.items():
        b = eb.new(n)
        b.head = Vector(h) * scale
        b.tail = Vector(t) * scale
        b.roll = 0.0
        if par:
            b.parent = eb[par]
    bpy.ops.object.mode_set(mode='OBJECT')
    return obj


def bind(rig, name="Body"):
    """Join every part into two meshes-in-one (toon + glow materials) and
    skin them to the rig. Parts with obj['split'] are kept separate (mask
    variants) so the game can show one at a time."""
    toon = bpy.data.materials.new("TOON")
    glow = bpy.data.materials.new("GLOW")
    glow.use_nodes = True
    groups = {}
    for p in _parts:
        key = p.get("split", name)
        groups.setdefault(key, []).append(p)
    out = []
    for key, objs in groups.items():
        objs.sort(key=lambda o: o["glow"])   # a toon part first, so slot 0 = TOON
        for o in objs:
            o.data.materials.append(glow if o["glow"] else toon)
        bpy.ops.object.select_all(action='DESELECT')
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        body = bpy.context.active_object
        body.name = key
        mod = body.modifiers.new("Armature", 'ARMATURE')
        mod.object = rig
        body.parent = rig
        out.append(body)
    _parts.clear()
    return out


def fix_material_slots(objs_with_flags):
    pass


# ------------------------------------------------------------------ animation

def pose(rig, frame, **rots):
    """Key bone rotations in degrees: pose(rig, 0, thigh_L=(20,0,0), ...).
    Underscore-L/R names map to .L/.R bones. 'hips_loc' keys hips location."""
    for k, v in rots.items():
        if k == "hips_loc":
            pb = rig.pose.bones["hips"]
            pb.location = Vector(v)
            pb.keyframe_insert("location", frame=frame)
            continue
        n = k.replace("_L", ".L").replace("_R", ".R")
        pb = rig.pose.bones[n]
        pb.rotation_mode = 'XYZ'
        pb.rotation_euler = Euler([math.radians(a) for a in v])
        pb.keyframe_insert("rotation_euler", frame=frame)


def clear_pose(rig):
    for pb in rig.pose.bones:
        pb.rotation_mode = 'XYZ'
        pb.rotation_euler = (0, 0, 0)
        pb.location = (0, 0, 0)


def _fcurves(act):
    """All F-curves of an action (Blender 4.4+ keeps them in layered channelbags)."""
    if hasattr(act, "fcurves"):
        return list(act.fcurves)
    out = []
    for layer in act.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                out.extend(bag.fcurves)
    return out


def action(rig, name, frames, keys, loop=True):
    """keys: list of (frame, {bone: rot}). Every bone used anywhere gets keyed
    at every key frame (missing ones at rest) so clips don't leak poses."""
    ad = rig.animation_data or rig.animation_data_create()
    act = bpy.data.actions.new(name)
    ad.action = act
    used = set()
    for _, d in keys:
        used.update(d.keys())
    for f, d in keys:
        clear_pose(rig)
        full = {b: (0, 0, 0) if b != "hips_loc" else (0, 0, 0) for b in used}
        full.update(d)
        pose(rig, f, **full)
    if loop:
        f0, d0 = keys[0]
        clear_pose(rig)
        full = {b: (0, 0, 0) for b in used}
        full.update(d0)
        pose(rig, frames, **full)
    # Smooth motion: loops get continuous auto handles that wrap around the
    # seam (a Cycles modifier makes Blender treat the curve as cyclic), so a
    # walk or breath never eases to a stop at each key pose. One-shots keep
    # clamped handles (they ease in and out of their holds without overshoot).
    for fc in _fcurves(act):
        for kp in fc.keyframe_points:
            kp.interpolation = 'BEZIER'
            kp.handle_left_type = kp.handle_right_type = ('AUTO' if loop else 'AUTO_CLAMPED')
        if loop:
            fc.modifiers.new('CYCLES')
        fc.update()
    act.use_frame_range = True
    act.frame_start = 0
    act.frame_end = frames if loop else max(f for f, _ in keys)
    track = ad.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 0, act)
    strip.name = name
    ad.action = None
    clear_pose(rig)
    return act


def export(path):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_apply=False,
                              export_animations=True, export_animation_mode='NLA_TRACKS',
                              export_vertex_color='ACTIVE', export_skins=True,
                              export_force_sampling=True, export_yup=True)
