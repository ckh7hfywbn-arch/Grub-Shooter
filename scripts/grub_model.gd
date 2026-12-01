class_name GrubModel
extends RefCounted
## Builds a Grub out of simple shapes. Faces -Z.
## Rest form: chunky segmented body with trim rings, big eyes, little horns.
## Hatched form: bigger, with shards sticking out and its own light.

const OBSIDIAN := Color(0.05, 0.04, 0.08)
const GUPPY_PURPLE := Color(0.72, 0.25, 1.0)
const ROCK_BODY := Color(0.36, 0.22, 0.12)
const ROCK_TRIM := Color(1.0, 0.5, 0.12)


static func build(parent: Node3D, body: Color, trim: Color, hatched: bool,
		trim_energy: float = 2.5) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)

	var body_mat := Mat.std(body, 0.1, 0.35)
	body_mat.rim_enabled = true
	body_mat.rim = 0.7
	body_mat.rim_tint = 0.6
	var trim_mat := Mat.glow(trim.darkened(0.35), trim, trim_energy, 0.3)

	# [z offset, radius]
	var segs: Array = [[0.0, 0.16], [0.16, 0.145], [0.30, 0.125], [0.42, 0.1], [0.51, 0.07]]
	for i in segs.size():
		var z: float = segs[i][0]
		var r: float = segs[i][1]
		var y: float = -0.012 * i
		Mat.mesh(root, Mat.sphere(r, 14, 8), body_mat, Vector3(0, y, z), Vector3.ZERO,
				Vector3(1.0, 0.86, 1.05))
		if i > 0:
			Mat.mesh(root, Mat.torus(r * 0.9, r * 1.07, 14), trim_mat,
					Vector3(0, y, z - 0.072), Vector3(90, 0, 0))

	# Big friendly eyes
	var white := Mat.std(Color(0.96, 0.96, 1.0), 0.25)
	var pupil := Mat.std(Color(0.02, 0.02, 0.03), 0.1)
	var shine := Mat.glow(Color.WHITE, Color.WHITE, 1.5)
	for s: float in [-1.0, 1.0]:
		Mat.mesh(root, Mat.sphere(0.058, 12, 8), white, Vector3(0.078 * s, 0.07, -0.1))
		Mat.mesh(root, Mat.sphere(0.032, 10, 6), pupil, Vector3(0.084 * s, 0.074, -0.148))
		Mat.mesh(root, Mat.sphere(0.011, 6, 4), shine, Vector3(0.074 * s, 0.09, -0.172))
		# Little horns
		Mat.mesh(root, Mat.cyl(0.0, 0.028, 0.1, 6), trim_mat,
				Vector3(0.06 * s, 0.175, -0.01), Vector3(-25, 0, -28 * s))

	if hatched:
		var spike_mat := Mat.glow(body, trim, 1.4, 0.05)
		spike_mat.metallic = 0.4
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
