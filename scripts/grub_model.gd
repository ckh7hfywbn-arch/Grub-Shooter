class_name GrubModel
extends RefCounted
## Builds a Grub out of simple shapes. Faces -Z.
## Rest form: chunky segmented body with trim rings, big eyes, little horns.
## Hatched form: bigger, with shards sticking out and its own light.

const OBSIDIAN := Color(0.05, 0.04, 0.08)
const GUPPY_PURPLE := Color(0.72, 0.25, 1.0)
const ROCK_BODY := Color(0.36, 0.22, 0.12)
const ROCK_TRIM := Color(1.0, 0.5, 0.12)


static var _mats := {}
static var _eye_mats: Array = []
static var _meshes := {}


static func _sph(r: float, a: int = 16, b: int = 10) -> Mesh:
	var k := "s%.3f_%d_%d" % [r, a, b]
	if not _meshes.has(k):
		_meshes[k] = Mat.sphere(r, a, b)
	return _meshes[k]


static func _tor(i: float, o: float, seg: int = 16) -> Mesh:
	var k := "t%.3f_%.3f_%d" % [i, o, seg]
	if not _meshes.has(k):
		_meshes[k] = Mat.torus(i, o, seg)
	return _meshes[k]


static func _cyl(t: float, b: float, h: float, seg: int = 12) -> Mesh:
	var k := "c%.3f_%.3f_%.3f_%d" % [t, b, h, seg]
	if not _meshes.has(k):
		_meshes[k] = Mat.cyl(t, b, h, seg)
	return _meshes[k]


static func build(parent: Node3D, body: Color, trim: Color, hatched: bool,
		trim_energy: float = 2.5) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)

	# Materials are shared between every Grub with the same colors, so firing
	# doesn't build (and compile) new materials on each shot.
	var key := "%s|%s|%.2f" % [body.to_html(), trim.to_html(), trim_energy]
	if not _mats.has(key):
		var bm := Mat.std(body, 0.1, 0.35)
		bm.rim_enabled = true
		bm.rim = 0.7
		bm.rim_tint = 0.6
		var sm := Mat.glow(body, trim, 1.4, 0.05)
		sm.metallic = 0.4
		_mats[key] = [bm, Mat.glow(trim.darkened(0.35), trim, trim_energy, 0.3), sm]
	var body_mat: StandardMaterial3D = _mats[key][0]
	var trim_mat: StandardMaterial3D = _mats[key][1]

	# [z offset, radius]
	var segs: Array = [[0.0, 0.16], [0.16, 0.145], [0.30, 0.125], [0.42, 0.1], [0.51, 0.07]]
	for i in segs.size():
		var z: float = segs[i][0]
		var r: float = segs[i][1]
		var y: float = -0.012 * i
		Mat.mesh(root, _sph(r, 14, 8), body_mat, Vector3(0, y, z), Vector3.ZERO,
				Vector3(1.0, 0.86, 1.05))
		if i > 0:
			Mat.mesh(root, _tor(r * 0.9, r * 1.07, 14), trim_mat,
					Vector3(0, y, z - 0.072), Vector3(90, 0, 0))

	# Big friendly eyes
	if _eye_mats.is_empty():
		_eye_mats = [Mat.std(Color(0.96, 0.96, 1.0), 0.25), Mat.std(Color(0.02, 0.02, 0.03), 0.1),
				Mat.glow(Color.WHITE, Color.WHITE, 1.5)]
	var white: StandardMaterial3D = _eye_mats[0]
	var pupil: StandardMaterial3D = _eye_mats[1]
	var shine: StandardMaterial3D = _eye_mats[2]
	for s: float in [-1.0, 1.0]:
		Mat.mesh(root, _sph(0.058, 12, 8), white, Vector3(0.078 * s, 0.07, -0.1))
		Mat.mesh(root, _sph(0.032, 10, 6), pupil, Vector3(0.084 * s, 0.074, -0.148))
		Mat.mesh(root, _sph(0.011, 6, 4), shine, Vector3(0.074 * s, 0.09, -0.172))
		# Little horns
		Mat.mesh(root, _cyl(0.0, 0.028, 0.1, 6), trim_mat,
				Vector3(0.06 * s, 0.175, -0.01), Vector3(-25, 0, -28 * s))

	if hatched:
		var spike_mat: StandardMaterial3D = _mats[key][2]
		var prism := PrismMesh.new()
		prism.size = Vector3(0.09, 0.3, 0.09)
		for i in 12:
			var a := TAU * float(i) / 12.0
			var back := 0.08 + 0.12 * float(i % 3)
			var dir := Vector3(cos(a), sin(a), 0.75).normalized()
			var m := Mat.mesh(root, prism, spike_mat,
					Vector3(cos(a) * 0.12, sin(a) * 0.12, back))
			m.quaternion = Quaternion(Vector3.UP, dir)
		# Tail shard
		var tail := Mat.mesh(root, prism, spike_mat, Vector3(0, 0, 0.62))
		tail.quaternion = Quaternion(Vector3.UP, Vector3(0, 0.2, 1).normalized())
		tail.scale = Vector3(1.4, 1.4, 1.4)
		root.scale = Vector3.ONE * 2.1
		var l := OmniLight3D.new()
		l.light_color = trim
		l.light_energy = 2.5
		l.omni_range = 4.0
		root.add_child(l)
	return root
