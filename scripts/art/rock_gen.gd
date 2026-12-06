class_name RockGen
extends RefCounted
## Faceted stylized rocks: a jittered, chiseled sphere with flat faces, moss on
## the upward faces and a little shade variation per face, so boulders read as
## solid stone instead of smooth glowing blobs.

const SLATE := Color(0.34, 0.32, 0.4)
const SLATE_DK := Color(0.24, 0.23, 0.3)
const MOSS := Color(0.3, 0.56, 0.32)
const MOSS_HI := Color(0.45, 0.68, 0.36)

static var _cache := {}


## A unit-radius rock (bottom flattened). Same seed -> same rock.
static func mesh(seed: int, moss := true) -> ArrayMesh:
	var key := "%d_%s" % [seed, moss]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 1.4
	# icosphere, subdivided once
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
			Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
			Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in v.size():
		v[i] = v[i].normalized()
	var f := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
			[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5],
			[2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var mid := {}
	var f2 := []
	for tri in f:
		var m := []
		for k in 3:
			var a: int = tri[k]
			var b: int = tri[(k + 1) % 3]
			var key2 := "%d_%d" % [mini(a, b), maxi(a, b)]
			if not mid.has(key2):
				v.append(((v[a] + v[b]) * 0.5).normalized())
				mid[key2] = v.size() - 1
			m.append(mid[key2])
		f2.append([tri[0], m[0], m[2]])
		f2.append([tri[1], m[1], m[0]])
		f2.append([tri[2], m[2], m[1]])
		f2.append([m[0], m[1], m[2]])
	# displace: lumpy, chiseled, flat-ish bottom
	for i in v.size():
		var d := v[i]
		var r := 1.0 + 0.24 * noise.get_noise_3dv(d * 1.7) + rng.randf_range(-0.05, 0.05)
		var p := d * r
		if p.y < -0.35:
			p.y = -0.35 + (p.y + 0.35) * 0.25
		v[i] = p
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in f2:
		var a: Vector3 = v[tri[0]]
		var b: Vector3 = v[tri[1]]
		var c: Vector3 = v[tri[2]]
		var n := (b - a).cross(c - a).normalized()
		if n.dot(a + b + c) < 0.0:
			var tmp := b
			b = c
			c = tmp
			n = -n
		var col := SLATE.lerp(SLATE_DK, rng.randf() * 0.5)
		col = col.lerp(SLATE_DK, clampf(-n.y, 0.0, 1.0) * 0.6)
		if moss and n.y > 0.5:
			col = MOSS.lerp(MOSS_HI, rng.randf() * 0.6)
		elif moss and n.y > 0.3:
			col = col.lerp(MOSS, 0.45)
		st.set_normal(n)
		st.set_color(col)
		# Godot faces are clockwise from the front
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
	var am := st.commit()
	_cache[key] = am
	return am


static func material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	return m
