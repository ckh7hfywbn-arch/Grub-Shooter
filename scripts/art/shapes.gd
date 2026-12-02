class_name Shapes
extends RefCounted
## Mesh builders for chunky cartoon parts: rounded blobs (anything from a
## ball to a soft box, optionally tapered) and tubes along a curve (straps,
## brows, mouths, hair, cables, tails).

static var _cache := {}


static func _sp(v: float, e: float) -> float:
	return signf(v) * pow(absf(v), e)


## A soft box/ball. size = full extents. e: 1.0 = round, 0.25 = boxy.
## taper scales the top (x, z) relative to the bottom. bulge pushes the
## middle outward on x/z.
static func blob(size: Vector3, e: float = 1.0, taper: Vector2 = Vector2.ONE,
		segs: int = 22, rings: int = 14, ev: float = -1.0, flat: bool = false) -> ArrayMesh:
	if ev < 0.0:
		ev = e
	var key := "b%s%s%s%s%s%s%s" % [size, e, taper, segs, rings, ev, flat]
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size * 0.5
	var pts: Array[Vector3] = []
	pts.append(Vector3(0, h.y, 0))
	for i in range(1, rings):
		var phi := PI * 0.5 - PI * float(i) / float(rings)
		var y := _sp(sin(phi), ev)
		var r := _sp(cos(phi), ev)
		var t := (y + 1.0) * 0.5
		var sx := lerpf(1.0, taper.x, t)
		var sz := lerpf(1.0, taper.y, t)
		for j in segs:
			var th := TAU * float(j) / float(segs)
			pts.append(Vector3(r * _sp(cos(th), e) * h.x * sx, y * h.y,
					r * _sp(sin(th), e) * h.z * sz))
	pts.append(Vector3(0, -h.y, 0))
	for p in pts:
		st.add_vertex(p)
	var last := pts.size() - 1
	for j in segs:
		var a := 1 + j
		var b := 1 + (j + 1) % segs
		st.add_index(0)
		st.add_index(a)
		st.add_index(b)
	for i in rings - 2:
		for j in segs:
			var a := 1 + i * segs + j
			var b := 1 + i * segs + (j + 1) % segs
			var c := a + segs
			var d := b + segs
			st.add_index(a)
			st.add_index(c)
			st.add_index(b)
			st.add_index(b)
			st.add_index(c)
			st.add_index(d)
	var base := 1 + (rings - 2) * segs
	for j in segs:
		var a := base + j
		var b := base + (j + 1) % segs
		st.add_index(a)
		st.add_index(last)
		st.add_index(b)
	if flat:
		st.deindex()
	st.generate_normals()
	var m := st.commit()
	_cache[key] = m
	return m


## A tube through points with a radius per point (or one radius for all).
## Ends are capped with a rounded tip.
static func tube(points: PackedVector3Array, radii: PackedFloat32Array,
		sides: int = 10) -> ArrayMesh:
	var n := points.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP
	var frames: Array = []
	for i in n:
		var tan: Vector3
		if i == 0:
			tan = points[1] - points[0]
		elif i == n - 1:
			tan = points[n - 1] - points[n - 2]
		else:
			tan = points[i + 1] - points[i - 1]
		tan = tan.normalized()
		if absf(tan.dot(up)) > 0.95:
			up = Vector3.FORWARD
		var side := tan.cross(up).normalized()
		up = side.cross(tan).normalized()
		frames.append([side, up, tan])
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	for i in n:
		var r: float = radii[i] if radii.size() > 1 else radii[0]
		var f: Array = frames[i]
		for k in sides:
			var a := TAU * float(k) / float(sides)
			var d: Vector3 = f[0] * cos(a) + f[1] * sin(a)
			verts.append(points[i] + d * r)
			norms.append(d)
	# end caps
	var r0: float = radii[0]
	var r1: float = radii[radii.size() - 1]
	var t0: Vector3 = frames[0][2]
	var t1: Vector3 = frames[n - 1][2]
	verts.append(points[0] - t0 * r0 * 0.8)
	norms.append(-t0)
	verts.append(points[n - 1] + t1 * r1 * 0.8)
	norms.append(t1)
	for i in verts.size():
		st.set_normal(norms[i])
		st.add_vertex(verts[i])
	for i in n - 1:
		for k in sides:
			var a := i * sides + k
			var b := i * sides + (k + 1) % sides
			var c := a + sides
			var d := b + sides
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	var cs := n * sides
	for k in sides:
		st.add_index(cs)
		st.add_index((k + 1) % sides)
		st.add_index(k)
		var a := (n - 1) * sides + k
		var b := (n - 1) * sides + (k + 1) % sides
		st.add_index(cs + 1)
		st.add_index(a)
		st.add_index(b)
	return st.commit()


## Smooth curve through control points (Catmull-Rom), for tubes.
static func curve(ctrl: Array, steps: int = 6) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := ctrl.size()
	for i in n - 1:
		var p0: Vector3 = ctrl[maxi(i - 1, 0)]
		var p1: Vector3 = ctrl[i]
		var p2: Vector3 = ctrl[i + 1]
		var p3: Vector3 = ctrl[mini(i + 2, n - 1)]
		for s in steps:
			var t := float(s) / float(steps)
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t
					+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
					+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(ctrl[n - 1])
	return out


## Radii that go from a to b along a tube with this many points.
static func taper(count: int, a: float, b: float, ease_pow: float = 1.0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in count:
		var t := float(i) / float(maxi(count - 1, 1))
		out.append(lerpf(a, b, pow(t, ease_pow)))
	return out
