class_name GuppyArt
extends RefCounted
## Guppy, the Obsidian Grit Grub. Chunky cartoon version.
## Faces -Z, sits on y = 0. About 0.62 long at scale 1.

const BLACK := Color(0.075, 0.055, 0.14)
const BELLY := Color(0.26, 0.2, 0.36)
const GLOW := Color(0.74, 0.32, 1.0)
const HOT := Color(1.0, 0.45, 0.85)
const IRIS := Color(0.45, 0.16, 0.85)
const MUZZLE := Color(0.36, 0.28, 0.5)


static func build(parent: Node3D, battle: bool = false, tint: Color = Color(0, 0, 0, 0)) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var body_c := BLACK
	var glow_c := GLOW
	if tint.a > 0.0:
		body_c = tint.darkened(0.55)
		glow_c = tint

	var gr := Vector2(0.0, 0.7)
	var shell := Toon.mat(body_c, {"gloss": 1.3, "gloss_size": 0.988, "rim": 0.7,
			"rim_color": Color(0.72, 0.42, 1.0), "shade": Color(0.035, 0.02, 0.08),
			"grad": gr, "grad_amt": 0.35, "grain": 0.1,
			"pattern": 3, "pat_a": Color(0.1, 0.07, 0.18), "pat_scale": 26.0})
	var belly := Toon.mat(BELLY, {"rim": 0.25, "grad": gr})
	var seam := Toon.lit(glow_c, 1.6 if battle else 1.0, 1.4)
	var core := Toon.lit(HOT, 2.2 if battle else 1.5, 0.0)
	var crystal := Toon.mat(Color(0.3, 0.16, 0.5), {"gloss": 1.4, "gloss_size": 0.96,
			"glow": GLOW, "energy": 0.3, "rim": 0.9, "rim_color": Color(1.0, 0.55, 0.95),
			"shade": Color(0.08, 0.03, 0.18), "grad": gr, "grad_amt": -0.5})

	# Body segments from the head back. [z, size]
	var segs := [
		[0.0, Vector3(0.36, 0.31, 0.32)],
		[0.2, Vector3(0.32, 0.25, 0.2)],
		[0.34, Vector3(0.27, 0.21, 0.18)],
		[0.47, Vector3(0.21, 0.17, 0.16)],
	]
	for i in segs.size():
		var z: float = segs[i][0]
		var s: Vector3 = segs[i][1]
		var y := s.y * 0.5 + 0.03 - i * 0.005
		Kit.box(root, s, shell, Vector3(0, y, z), Vector3.ZERO, 0.85 if i == 0 else 0.55, Vector2(0.9, 0.95))
		if i > 0:
			# Glowing seam between segments
			Kit.blob(root, Vector3(s.x * 0.94, s.y * 0.92, 0.04), seam,
					Vector3(0, y, z - s.z * 0.42), Vector3.ZERO, 0.6)
			Kit.blob(root, Vector3(s.x * 0.97, s.y * 0.5, 0.025), core,
					Vector3(0, y + s.y * 0.05, z - s.z * 0.42), Vector3.ZERO, 0.6)

	# Tail curling up into a crystal tip
	var tail := [Vector3(0, 0.1, 0.52), Vector3(0, 0.1, 0.62), Vector3(0, 0.16, 0.7),
			Vector3(0, 0.26, 0.73)]
	Kit.tube(root, tail, 0.07, 0.03, shell, 5, 10)
	var tip := Kit.crystal(root, Vector3(0, 0.26, 0.73), Vector3(0.08, 0.17, 0.08), crystal,
			Vector3(15, 0, 0), 6)
	tip.name = "TailTip"

	# Soft belly/foot that he slides on
	Kit.box(root, Vector3(0.3, 0.06, 0.62), belly, Vector3(0, 0.035, 0.22), Vector3.ZERO, 0.45)
	# Little front nubs
	for s: float in [-1.0, 1.0]:
		Kit.box(root, Vector3(0.09, 0.055, 0.1), belly, Vector3(0.13 * s, 0.03, -0.08), Vector3(0, 15 * s, 0), 0.5)

	# Faceted crystal ridge down the back
	var ridge := [[0.02, 0.15, -8.0], [0.2, 0.12, -22.0], [0.34, 0.1, -30.0], [0.47, 0.075, -36.0]]
	for i in ridge.size():
		var r: Array = ridge[i]
		var h: float = r[1] * (1.5 if battle else 1.0)
		var top: float = segs[i][1].y + 0.02
		Kit.crystal(root, Vector3(0, top, r[0] + 0.02), Vector3(0.075, h, 0.1), crystal,
				Vector3(r[2], 0, 0), 5)
		for sd: float in [-1.0, 1.0]:
			if i < 3:
				Kit.crystal(root, Vector3(0.05 * sd, top - 0.02, r[0] + 0.03), Vector3(0.045, h * 0.5, 0.06),
						crystal, Vector3(r[2], 0, -28 * sd), 5)

	# Horns: faceted obsidian crystals swept back, glowing tips
	for sd: float in [-1.0, 1.0]:
		var base := Vector3(0.1 * sd, 0.27, -0.02)
		var horn := Kit.crystal(root, base, Vector3(0.07, 0.17, 0.07), crystal, Vector3(38, 0, -24 * sd), 6)
		Kit.box(horn.get_parent(), Vector3(0.028, 0.05, 0.028), Toon.lit(HOT, 2.0, 0.0),
				Vector3(0, 0.15, 0), Vector3.ZERO, 0.8, Vector2(0.2, 0.2))

	# Water side of his element: a few cool teal freckles on top of the head
	var water := Toon.lit(Color(0.25, 0.9, 1.0), 1.1, 0.0)
	for f in [Vector3(-0.06, 0.305, 0.02), Vector3(-0.025, 0.312, 0.05), Vector3(0.05, 0.306, 0.035)]:
		Kit.blob(root, Vector3(0.022, 0.008, 0.022), water, f)

	# Face
	var face_z := -0.15
	var eye_size := Vector3(0.115, 0.13, 0.07)
	for s: float in [-1.0, 1.0]:
		var e := Kit.eye(root, Vector3(0.075 * s, 0.2, face_z), eye_size, IRIS, 0.74,
				Vector2(-0.4 * s, 0.1))
		e.rotation_degrees = Vector3(0, -14 * s, 6 * s)
		if battle:
			# Angry brow ridge over the eye, glowing edge
			var bx := Vector3(0.08 * s, 0.275, face_z - 0.02)
			Kit.lock_to(root, bx + Vector3(0.065 * s, 0.035, 0.02), Vector3(-s, -0.55, -0.2),
					Vector3(0.04, 0.14, 0.025), crystal, 0.2, 90.0)
		# Glowing cheek marks
		Kit.blob(root, Vector3(0.045, 0.018, 0.02), Toon.lit(HOT, 1.4, 0.0),
				Vector3(0.12 * s, 0.13, face_z + 0.02), Vector3(0, -40 * s, 0))
	# Muzzle: a softer patch so the mouth reads on the black shell
	var muz := Toon.mat(MUZZLE, {"rim": 0.25, "outline": 1.6, "grad": gr})
	Kit.blob(root, Vector3(0.17, 0.09, 0.06), muz, Vector3(0, 0.105, face_z + 0.005),
			Vector3(8, 0, 0), 0.8)
	var mouth := Toon.mat(Color(0.12, 0.03, 0.12), {"rim": 0.0, "outline": 0.0})
	if battle:
		Kit.blob(root, Vector3(0.1, 0.045, 0.03), mouth, Vector3(0, 0.1, face_z - 0.02),
				Vector3.ZERO, 0.6)
		var fang := Toon.mat(Color(0.95, 0.92, 1.0), {"outline": 1.0, "rim": 0.0})
		for s: float in [-1.0, 1.0]:
			Kit.blob(root, Vector3(0.018, 0.04, 0.018), fang,
					Vector3(0.034 * s, 0.11, face_z - 0.03), Vector3(180, 0, 0), 0.7,
					Vector2(0.15, 0.15))
	else:
		var smile := [Vector3(-0.04, 0.118, face_z - 0.026), Vector3(-0.02, 0.1, face_z - 0.03),
				Vector3(0.0, 0.108, face_z - 0.031), Vector3(0.02, 0.1, face_z - 0.03),
				Vector3(0.04, 0.118, face_z - 0.026)]
		Kit.tube(root, smile, 0.008, 0.008, mouth, 4, 6)
		# tiny tongue peeking
		Kit.blob(root, Vector3(0.026, 0.018, 0.012), Toon.mat(Color(1.0, 0.45, 0.65), {"outline": 0.0, "rim": 0.0}),
				Vector3(0.012, 0.096, face_z - 0.032))

	if battle:
		# Battle form: shards burst out, everything glows harder
		var spike := crystal
		for i in 10:
			var a := TAU * float(i) / 10.0 + 0.3
			var dir := Vector3(cos(a), sin(a) * 0.8 + 0.35, 0.5).normalized()
			var z := 0.12 + 0.11 * float(i % 3)
			var sp := Kit.crystal(root, Vector3(cos(a) * 0.15, 0.17 + sin(a) * 0.12, z) + dir * 0.04,
					Vector3(0.07, 0.26, 0.07), spike, Vector3.ZERO, 5)
			sp.get_parent().quaternion = Quaternion(Vector3.UP, dir)
		var l := OmniLight3D.new()
		l.light_color = GLOW
		l.light_energy = 2.0
		l.omni_range = 2.5
		l.position = Vector3(0, 0.3, 0.1)
		root.add_child(l)
	return root
