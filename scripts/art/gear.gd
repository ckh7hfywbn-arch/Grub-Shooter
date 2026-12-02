class_name Gear
extends RefCounted
## Gear that actually sits on the body. Body parts are described as
## shapes (soft boxes); straps, belts and bands are computed on their
## surface so they wrap around instead of cutting through.

## A body shape: matches Shapes.blob exactly so surface math lines up.
static func shape(size: Vector3, center: Vector3, e: float = 0.42,
		taper: Vector2 = Vector2.ONE, rot: Vector3 = Vector3.ZERO, ev: float = -1.0) -> Dictionary:
	return {"size": size, "center": center, "e": e, "ev": e if ev < 0.0 else ev,
			"taper": taper, "basis": Basis.from_euler(rot * PI / 180.0)}


static func build(p: Node3D, s: Dictionary, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Shapes.blob(s.size, s.e, s.taper, 26, 20, s.ev)
	mi.material_override = mat
	mi.transform = Transform3D(s.basis, s.center)
	p.add_child(mi)
	return mi


## Implicit function: < 1 inside, 1 on the surface.
static func _f(s: Dictionary, q: Vector3) -> float:
	var h: Vector3 = s.size * 0.5
	var t := clampf((q.y / h.y + 1.0) * 0.5, 0.0, 1.0)
	var tp: Vector2 = s.taper
	var ax := h.x * lerpf(1.0, tp.x, t)
	var az := h.z * lerpf(1.0, tp.y, t)
	var e: float = s.e
	var ev: float = s.ev
	var xz := pow(absf(q.x / ax), 2.0 / e) + pow(absf(q.z / az), 2.0 / e)
	return pow(xz, e / ev) + pow(absf(q.y / h.y), 2.0 / ev)


## Surface point hit by a ray from a point inside the shape (parent space).
## Returns [point, outward normal].
static func hit(s: Dictionary, from: Vector3, dir: Vector3) -> Array:
	var inv: Basis = s.basis.inverse()
	var o: Vector3 = inv * (from - s.center)
	var d: Vector3 = (inv * dir).normalized()
	var lo := 0.0
	var hi := (s.size as Vector3).length()
	for i in 40:
		var m := (lo + hi) * 0.5
		if _f(s, o + d * m) < 1.0:
			lo = m
		else:
			hi = m
	var q := o + d * lo
	var eps := 0.002
	var n := Vector3(
			_f(s, q + Vector3(eps, 0, 0)) - _f(s, q - Vector3(eps, 0, 0)),
			_f(s, q + Vector3(0, eps, 0)) - _f(s, q - Vector3(0, eps, 0)),
			_f(s, q + Vector3(0, 0, eps)) - _f(s, q - Vector3(0, 0, eps))).normalized()
	return [s.basis * q + s.center, (s.basis * n).normalized()]


## Points around a shape where a plane cuts it. plane_point must be inside.
## Returns {"pts": [...], "nrm": [...]} offset out by `lift`.
static func loop(s: Dictionary, plane_point: Vector3, normal: Vector3, lift: float,
		count: int = 48, a0: float = 0.0, a1: float = TAU) -> Dictionary:
	var n := normal.normalized()
	var u := n.cross(Vector3.FORWARD if absf(n.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u).normalized()
	var pts: Array = []
	var nrm: Array = []
	var closed := is_equal_approx(a1 - a0, TAU)
	var steps := count if closed else count - 1
	for i in count:
		var a := lerpf(a0, a1, float(i) / float(steps))
		var r := hit(s, plane_point, u * cos(a) + v * sin(a))
		pts.append(r[0] + r[1] * lift)
		nrm.append(r[1])
	return {"pts": pts, "nrm": nrm, "closed": closed}


## Ring around a tube-like limb (axis point + direction) at radius r.
static func ring(center: Vector3, axis: Vector3, r: float, count: int = 24) -> Dictionary:
	var a := axis.normalized()
	var u := a.cross(Vector3.FORWARD if absf(a.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var v := a.cross(u).normalized()
	var pts: Array = []
	var nrm: Array = []
	for i in count:
		var t := TAU * float(i) / float(count)
		var d := u * cos(t) + v * sin(t)
		pts.append(center + d * r)
		nrm.append(d)
	return {"pts": pts, "nrm": nrm, "closed": true}


## Flat strap mesh along points, lying on the surface (normals = surface
## normals). width runs across the surface, thick sticks out of it.
static func strap(p: Node3D, path: Dictionary, width: float, thick: float, mat: Material) -> MeshInstance3D:
	var pts: Array = path.pts
	var nrm: Array = path.nrm
	var closed: bool = path.closed
	var n := pts.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# rounded-rect cross-section
	var prof: Array = []
	var sides := 12
	for k in sides:
		var a := TAU * float(k) / float(sides)
		var cx := signf(cos(a)) * pow(absf(cos(a)), 0.35)
		var cy := signf(sin(a)) * pow(absf(sin(a)), 0.35)
		prof.append(Vector2(cx * width * 0.5, cy * thick * 0.5))
	for i in n:
		var pa: Vector3 = pts[(i - 1 + n) % n] if (closed or i > 0) else pts[i]
		var pb: Vector3 = pts[(i + 1) % n] if (closed or i < n - 1) else pts[i]
		var tan := (pb - pa).normalized()
		var nn: Vector3 = nrm[i]
		nn = (nn - tan * nn.dot(tan)).normalized()
		var side := tan.cross(nn).normalized()
		var c: Vector3 = pts[i] + nn * thick * 0.5
		for pr in prof:
			var off: Vector3 = side * pr.x + nn * pr.y
			st.set_normal((side * pr.x / width + nn * pr.y / thick).normalized())
			st.add_vertex(c + off)
	var segs := n if closed else n - 1
	for i in segs:
		var j := (i + 1) % n
		for k in sides:
			var k2 := (k + 1) % sides
			var a := i * sides + k
			var b := i * sides + k2
			var c2 := j * sides + k
			var d := j * sides + k2
			st.add_index(a)
			st.add_index(b)
			st.add_index(c2)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c2)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	p.add_child(mi)
	return mi


## Frame at a strap point: [position on top of strap, normal, tangent, across].
static func frame(path: Dictionary, i: int, thick: float) -> Array:
	var pts: Array = path.pts
	var n := pts.size()
	var tan: Vector3 = (pts[(i + 1) % n] - pts[(i - 1 + n) % n]).normalized()
	var nn: Vector3 = path.nrm[i]
	nn = (nn - tan * nn.dot(tan)).normalized()
	return [pts[i] + nn * thick, nn, tan, tan.cross(nn).normalized()]


## Node oriented so local +Y = up_dir, -Z = out (for mounting items).
static func mount(p: Node3D, pos: Vector3, out: Vector3, up_dir: Vector3) -> Node3D:
	var n := Node3D.new()
	var z := -out.normalized()
	var x := up_dir.cross(z).normalized()
	var y := z.cross(x).normalized()
	n.transform = Transform3D(Basis(x, y, z), pos)
	p.add_child(n)
	return n
