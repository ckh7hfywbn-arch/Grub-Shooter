class_name Kit
extends RefCounted
## Small helpers so character builders read like a description of the
## character instead of a pile of mesh code.


static func part(p: Node3D, m: Mesh, mat: Material, pos: Vector3,
		rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	p.add_child(mi)
	return mi


## Soft box or ball. e: 1 = round, lower = boxier.
static func blob(p: Node3D, size: Vector3, mat: Material, pos: Vector3,
		rot: Vector3 = Vector3.ZERO, e: float = 1.0,
		taper: Vector2 = Vector2.ONE) -> MeshInstance3D:
	return part(p, Shapes.blob(size, e, taper), mat, pos, rot)


## Tube through control points, radius going from r0 to r1.
static func tube(p: Node3D, ctrl: Array, r0: float, r1: float, mat: Material,
		steps: int = 6, sides: int = 10, ease_pow: float = 1.0) -> MeshInstance3D:
	var pts := Shapes.curve(ctrl, steps) if ctrl.size() > 2 else PackedVector3Array(ctrl)
	if ctrl.size() == 2:
		pts = PackedVector3Array()
		for i in 5:
			pts.append((ctrl[0] as Vector3).lerp(ctrl[1], float(i) / 4.0))
	return part(p, Shapes.tube(pts, Shapes.taper(pts.size(), r0, r1, ease_pow), sides),
			mat, Vector3.ZERO)


## Cartoon eye on a face that points along -Z. Returns the pivot so the
## eye can be turned to look around.
static func eye(p: Node3D, pos: Vector3, size: Vector3, iris: Color,
		iris_scale: float = 0.62, look: Vector2 = Vector2.ZERO) -> Node3D:
	var piv := Node3D.new()
	piv.position = pos
	p.add_child(piv)
	var white := Toon.mat(Color(0.97, 0.96, 1.0), {"rim": 0.0, "outline": 1.4,
			"shade": Color(0.72, 0.68, 0.9), "grain": 0.0, "grad_amt": 0.0})
	blob(piv, size, white, Vector3.ZERO)
	var ir := Vector3(size.x * iris_scale, size.y * iris_scale, size.z * 0.5)
	var off := Vector3(look.x * size.x * 0.18, look.y * size.y * 0.18, -size.z * 0.36)
	var flat := {"rim": 0.0, "outline": 0.0, "grain": 0.0, "grad_amt": 0.0}
	var dark_ring := flat.duplicate()
	dark_ring["shade"] = iris.darkened(0.6)
	blob(piv, ir * Vector3(1.0, 1.0, 1.0), Toon.mat(iris.darkened(0.45), dark_ring), off)
	var inner := flat.duplicate()
	inner["shade"] = iris.darkened(0.2)
	blob(piv, ir * Vector3(0.86, 0.86, 1.0), Toon.mat(iris, inner), off + Vector3(0, 0, -0.002))
	# lighter crescent low in the iris
	blob(piv, ir * Vector3(0.6, 0.42, 1.0), Toon.lit(iris.lightened(0.45), 0.5, 0.0),
			off + Vector3(0, -ir.y * 0.22, -0.004))
	blob(piv, ir * Vector3(0.58, 0.58, 1.0), Toon.mat(Color(0.03, 0.02, 0.05),
			{"rim": 0.0, "outline": 0.0}), off + Vector3(0, 0, -size.z * 0.07))
	var shine := Toon.lit(Color.WHITE, 1.2, 0.0)
	blob(piv, ir * Vector3(0.34, 0.34, 0.6), shine,
			off + Vector3(-ir.x * 0.26, ir.y * 0.26, -size.z * 0.14))
	blob(piv, ir * Vector3(0.14, 0.14, 0.5), shine,
			off + Vector3(ir.x * 0.24, -ir.y * 0.22, -size.z * 0.13))
	return piv


## Arm or leg segment between two joints.
static func limb(p: Node3D, a: Vector3, b: Vector3, ra: float, rb: float,
		mat: Material) -> MeshInstance3D:
	return tube(p, [a, b], ra, rb, mat, 1, 12)


static func pivot(p: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	return n


## Rounded box with crisp edges. e around 0.3 = clean planes, soft corners.
static func box(p: Node3D, size: Vector3, mat: Material, pos: Vector3,
		rot: Vector3 = Vector3.ZERO, e: float = 0.32, taper: Vector2 = Vector2.ONE) -> MeshInstance3D:
	return part(p, Shapes.blob(size, e, taper, 24, 18), mat, pos, rot)


## A tapered, flattened clump that ends in a point (hair locks, brows,
## fins, spikes). Grows along +Y from its base.
static func lock(p: Node3D, base: Vector3, size: Vector3, mat: Material,
		rot: Vector3, point: float = 0.12) -> MeshInstance3D:
	var piv := pivot(p, base)
	piv.rotation_degrees = rot
	return part(piv, Shapes.blob(size, 0.62, Vector2(point, point * 1.6), 16, 12, 0.9),
			mat, Vector3(0, size.y * 0.5, 0))


## Faceted crystal: few sides, flat shaded, pointed top.
static func crystal(p: Node3D, base: Vector3, size: Vector3, mat: Material,
		rot: Vector3 = Vector3.ZERO, sides: int = 6) -> MeshInstance3D:
	var piv := pivot(p, base)
	piv.rotation_degrees = rot
	return part(piv, Shapes.blob(size, 1.0, Vector2(0.02, 0.02), sides, 4, 1.4, true),
			mat, Vector3(0, size.y * 0.5, 0))


## Tube through control points with its own radius at each point.
static func tube_r(p: Node3D, ctrl: Array, radii: Array, mat: Material,
		steps: int = 5, sides: int = 14) -> MeshInstance3D:
	var pts := Shapes.curve(ctrl, steps)
	var r := PackedFloat32Array()
	for i in pts.size():
		var t := float(i) / float(pts.size() - 1) * float(radii.size() - 1)
		var a := int(floor(t))
		var b := mini(a + 1, radii.size() - 1)
		r.append(lerpf(radii[a], radii[b], smoothstep(0.0, 1.0, t - a)))
	return part(p, Shapes.tube(pts, r, sides), mat, Vector3.ZERO)


## Same as lock, but aimed along a direction instead of euler angles.
static func lock_to(p: Node3D, base: Vector3, dir: Vector3, size: Vector3, mat: Material,
		point: float = 0.12, roll: float = 0.0) -> MeshInstance3D:
	var piv := pivot(p, base)
	piv.quaternion = Quaternion(Vector3.UP, dir.normalized()) * Quaternion(Vector3.UP, deg_to_rad(roll))
	return part(piv, Shapes.blob(size, 0.62, Vector2(point, point * 1.6), 16, 12, 0.9),
			mat, Vector3(0, size.y * 0.5, 0))


## Faces in cel style read cleaner without cast shadows from the nose/brows.
static func no_shadows(n: Node) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A flat, tapering lock of hair along a curve. `center` is the head
## center so the flat side faces outward. width tapers from w0 to w1.
static func hair_lock(p: Node3D, ctrl: Array, w0: float, w1: float, thick: float,
		center: Vector3, mat: Material) -> MeshInstance3D:
	var pts := Shapes.curve(ctrl, 6)
	var n := pts.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 10
	for i in n:
		var t := float(i) / float(n - 1)
		var tan: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var out := (pts[i] - center)
		out = (out - tan * out.dot(tan)).normalized()
		var side := tan.cross(out).normalized()
		var w := lerpf(w0, w1, pow(t, 1.3)) * 0.5
		var th := lerpf(thick, thick * 0.4, t) * 0.5
		if i == n - 1:
			w = 0.001
			th = 0.001
		for k in sides:
			var a := TAU * float(k) / float(sides)
			var cx := signf(cos(a)) * pow(absf(cos(a)), 0.6)
			var cy := signf(sin(a)) * pow(absf(sin(a)), 0.6)
			st.set_normal((side * cx * th + out * cy * w).normalized())
			st.add_vertex(pts[i] + side * cx * w + out * cy * th)
	for i in n - 1:
		for k in sides:
			var a := i * sides + k
			var b := i * sides + (k + 1) % sides
			st.add_index(a)
			st.add_index(b)
			st.add_index(a + sides)
			st.add_index(b)
			st.add_index(b + sides)
			st.add_index(a + sides)
	# cap the root
	st.set_normal(-(pts[1] - pts[0]).normalized())
	st.add_vertex(pts[0])
	var cap := n * sides
	for k in sides:
		st.add_index(cap)
		st.add_index(k)
		st.add_index((k + 1) % sides)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	p.add_child(mi)
	return mi
