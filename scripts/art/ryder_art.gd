class_name RyderArt
extends RefCounted
## Ryder: goofy, wise woods hippie who is secretly a genius scientist.
## Woven striped poncho, bell-bottoms, socks with sandals, big grey beard,
## brass lab goggles pushed up on a bead headband, mug of glowing tea.
## Faces -Z, feet on y = 0, about 1.92 tall.

const SKIN := Color(0.86, 0.62, 0.48)
const BEARD := Color(0.82, 0.8, 0.86)
const BEARD_DARK := Color(0.6, 0.56, 0.64)
const PONCHO := Color(0.86, 0.55, 0.18)
const STRIPE_A := Color(0.12, 0.5, 0.5)
const STRIPE_B := Color(0.66, 0.22, 0.16)
const SHIRT := Color(0.36, 0.3, 0.5)
const PANTS := Color(0.34, 0.4, 0.22)
const PATCH := Color(0.62, 0.3, 0.6)
const SOCK := Color(0.92, 0.88, 0.8)
const SANDAL := Color(0.42, 0.25, 0.13)
const BRASS := Color(0.95, 0.7, 0.3)


static func build(parent: Node3D) -> Node3D:
	# the rigged Ryder (models/ryder.glb) when it's there
	var rigged := RyderModel.make(parent)
	if rigged:
		return rigged
	return build_legacy(parent)


## The original hand-built Ryder (kept as a fallback).
static func build_legacy(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var skin := Toon.mat(SKIN, {"rim": 0.3, "rim_color": Color(1.0, 0.75, 0.6)})
	var poncho := Toon.mat(PONCHO, {"rim": 0.3, "grain": 0.12, "pattern": 1,
			"pat_a": STRIPE_A, "pat_b": STRIPE_B, "pat_scale": 7.0})
	var fringe := Toon.mat(PONCHO.darkened(0.1), {"grain": 0.1})
	var st_a := Toon.mat(STRIPE_A)
	var st_b := Toon.mat(STRIPE_B)
	var shirt := Toon.mat(SHIRT)
	var pants := Toon.mat(PANTS, {"grain": 0.12})
	var patch := Toon.mat(PATCH)
	var sock := Toon.mat(SOCK)
	var sandal := Toon.mat(SANDAL)
	var brass := Toon.mat(BRASS, {"gloss": 1.2, "gloss_size": 0.95, "rim": 0.3})
	var beard := Toon.mat(BEARD, {"rim": 0.4, "grain": 0.1})
	var beard_d := Toon.mat(BEARD_DARK, {"grain": 0.1})
	var cord := Toon.mat(Color(0.3, 0.18, 0.1))

	for s: float in [-1.0, 1.0]:
		# Socks with sandals
		Kit.blob(root, Vector3(0.17, 0.15, 0.3), sock, Vector3(0.14 * s, 0.09, -0.04),
				Vector3.ZERO, 0.7, Vector2(0.9, 0.8))
		Kit.blob(root, Vector3(0.2, 0.045, 0.34), sandal, Vector3(0.14 * s, 0.022, -0.04),
				Vector3.ZERO, 0.4)
		for z: float in [-0.12, 0.02]:
			Kit.blob(root, Vector3(0.19, 0.035, 0.05), sandal, Vector3(0.14 * s, 0.11, z),
					Vector3(0, 0, 0), 0.5)
		# Bell-bottoms: narrow at the knee, flared at the ankle
		var hip := Vector3(0.13 * s, 0.86, 0.0)
		var knee := Vector3(0.14 * s, 0.5, -0.02)
		var ankle := Vector3(0.145 * s, 0.17, 0.0)
		Kit.limb(root, hip, knee, 0.12, 0.09, pants)
		Kit.limb(root, knee, ankle, 0.09, 0.15, pants)
	# Knee patches, mismatched
	Kit.blob(root, Vector3(0.12, 0.12, 0.05), patch, Vector3(0.14, 0.52, -0.1), Vector3(0, 0, 12), 0.45)
	Kit.blob(root, Vector3(0.1, 0.09, 0.05), st_a, Vector3(-0.15, 0.36, -0.12), Vector3(0, 0, -8), 0.45)
	Kit.blob(root, Vector3(0.42, 0.22, 0.28), pants, Vector3(0, 0.88, 0), Vector3.ZERO, 0.7)

	# Shirt and a bit of belly under the poncho
	Kit.blob(root, Vector3(0.44, 0.5, 0.34), shirt, Vector3(0, 1.12, 0.0), Vector3.ZERO, 0.85)
	Kit.blob(root, Vector3(0.4, 0.3, 0.3), shirt, Vector3(0, 1.0, -0.05), Vector3.ZERO, 1.0)

	# Poncho: wide woven triangle with stripes and fringe
	var py := 1.12
	var ph := 0.66
	Kit.blob(root, Vector3(0.84, ph, 0.5), poncho, Vector3(0, py, 0.0), Vector3.ZERO, 0.6,
			Vector2(0.4, 0.58))
	# Fringe along the bottom edge
	for i in 22:
		var a := TAU * float(i) / 22.0
		var x := cos(a) * 0.4
		var z := sin(a) * 0.24
		var top := Vector3(x * 1.04, py - ph * 0.47, z * 1.06)
		Kit.tube(root, [top, top + Vector3(x * 0.05, -0.09, z * 0.05)], 0.012, 0.008, fringe, 1, 5)
	# Hood/collar roll
	Kit.blob(root, Vector3(0.34, 0.09, 0.28), st_b, Vector3(0, py + ph * 0.48, 0.0), Vector3.ZERO, 0.8)

	# Arms come out the sides of the poncho, sleeves rolled up
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(0.3 * s, 1.24, 0.0)
		var el := Vector3(0.4 * s, 1.02, 0.02)
		var wr := Vector3(0.36 * s, 0.82, -0.12)
		Kit.limb(root, sh, el, 0.085, 0.08, shirt)
		Kit.blob(root, Vector3(0.18, 0.08, 0.18), shirt, el, Vector3(0, 0, 20 * s), 0.8)
		Kit.limb(root, el, wr, 0.07, 0.06, skin)
		var hand := Kit.pivot(root, wr + Vector3(0.0, -0.07, -0.03))
		Kit.blob(hand, Vector3(0.11, 0.12, 0.1), skin, Vector3.ZERO, Vector3.ZERO, 0.75)
		Kit.blob(hand, Vector3(0.04, 0.07, 0.04), skin, Vector3(-0.05 * s, 0.01, -0.04),
				Vector3(0, 0, 25 * s), 0.8)
		if s > 0.0:
			# Mug of glowing tea
			var mug := Kit.pivot(root, wr + Vector3(-0.04, -0.03, -0.11))
			Kit.blob(mug, Vector3(0.12, 0.15, 0.12), Toon.mat(Color(0.3, 0.55, 0.62)),
					Vector3.ZERO, Vector3.ZERO, 0.35)
			Kit.blob(mug, Vector3(0.1, 0.02, 0.1), Toon.lit(Color(0.3, 1.0, 0.6), 1.0, 0.0),
					Vector3(0, 0.07, 0), Vector3.ZERO, 0.6)
			Kit.tube(mug, [Vector3(0.06, 0.04, 0), Vector3(0.1, 0.0, 0), Vector3(0.06, -0.04, 0)],
					0.014, 0.014, Toon.mat(Color(0.3, 0.55, 0.62)), 4, 6)
			for k in 2:
				Kit.tube(mug, [Vector3(-0.02 + k * 0.03, 0.09, 0), Vector3(0.01 + k * 0.02, 0.15, 0),
						Vector3(-0.02 + k * 0.03, 0.22, 0)], 0.01, 0.003,
						Toon.lit(Color(0.6, 1.0, 0.8), 0.6, 0.0), 4, 5)

	# Patched satchel slung across to the hip, full of tools
	Kit.tube(root, [Vector3(0.2, 1.46, -0.05), Vector3(0.0, 1.2, -0.27), Vector3(-0.24, 0.95, -0.2)],
			0.025, 0.025, Toon.mat(SANDAL), 6, 6)
	var bag := Kit.pivot(root, Vector3(-0.3, 0.82, -0.12))
	bag.rotation_degrees = Vector3(0, 25, 0)
	Kit.blob(bag, Vector3(0.24, 0.22, 0.1), Toon.mat(Color(0.5, 0.36, 0.22), {"grain": 0.15}), Vector3.ZERO, Vector3.ZERO, 0.5)
	Kit.blob(bag, Vector3(0.25, 0.1, 0.11), Toon.mat(Color(0.42, 0.28, 0.16)), Vector3(0, 0.07, -0.005), Vector3.ZERO, 0.5)
	Kit.blob(bag, Vector3(0.08, 0.07, 0.02), patch, Vector3(0.05, -0.04, -0.055), Vector3(0, 0, -10), 0.5)
	Kit.blob(bag, Vector3(0.03, 0.03, 0.02), brass, Vector3(0, 0.04, -0.06))
	# wrench and a glowing vial poking out
	Kit.blob(bag, Vector3(0.03, 0.16, 0.03), Toon.mat(Color(0.55, 0.58, 0.64), {"gloss": 1.0, "gloss_size": 0.95}),
			Vector3(-0.06, 0.15, 0.02), Vector3(0, 0, 10), 0.8)
	Kit.blob(bag, Vector3(0.045, 0.1, 0.045), Toon.lit(Color(1.0, 0.4, 0.8), 1.2, 1.2), Vector3(0.06, 0.13, 0.02))
	# Homemade wrist gadget on the left arm (the only hint he's a scientist)
	var gad := Kit.pivot(root, Vector3(-0.37, 0.87, -0.09))
	gad.rotation_degrees = Vector3(0, 0, 10)
	Kit.blob(gad, Vector3(0.13, 0.08, 0.13), Toon.mat(Color(0.5, 0.36, 0.22)), Vector3.ZERO, Vector3.ZERO, 0.6)
	Kit.blob(gad, Vector3(0.07, 0.04, 0.07), brass, Vector3(0, 0.0, -0.06), Vector3(90, 0, 0), 0.8)
	Kit.blob(gad, Vector3(0.05, 0.02, 0.05), Toon.lit(Color(0.3, 1.0, 0.6), 1.2, 0.0), Vector3(0, 0.0, -0.08), Vector3(90, 0, 0))

	# Necklace with a glowing crystal
	Kit.tube(root, [Vector3(-0.15, 1.44, -0.02), Vector3(-0.08, 1.33, -0.2),
			Vector3(0.0, 1.29, -0.235), Vector3(0.08, 1.33, -0.2), Vector3(0.15, 1.44, -0.02)],
			0.008, 0.008, cord, 5, 5)
	Kit.blob(root, Vector3(0.05, 0.08, 0.04), Toon.lit(Color(0.25, 0.95, 1.0), 1.4, 1.4),
			Vector3(0, 1.25, -0.25), Vector3.ZERO, 0.5, Vector2(0.4, 0.4))
	for i in 6:
		var a := float(i) / 5.0
		var bead_pos := Shapes.curve([Vector3(-0.15, 1.44, -0.02), Vector3(-0.08, 1.33, -0.2),
				Vector3(0.0, 1.29, -0.235), Vector3(0.08, 1.33, -0.2),
				Vector3(0.15, 1.44, -0.02)], 4)[int(a * 15)]
		Kit.blob(root, Vector3(0.025, 0.025, 0.025),
				Toon.mat([STRIPE_B, PONCHO, STRIPE_A][i % 3], {"outline": 1.2}), bead_pos)

	_head(root, skin, beard, beard_d, brass, cord)
	return root


static func _head(root: Node3D, skin: Material, beard: Material, beard_d: Material,
		brass: Material, cord: Material) -> void:
	var head := Kit.pivot(root, Vector3(0, 1.62, -0.02))
	head.name = "Head"
	Kit.blob(head, Vector3(0.31, 0.38, 0.32), skin, Vector3.ZERO, Vector3.ZERO, 0.9)
	for s: float in [-1.0, 1.0]:
		Kit.blob(head, Vector3(0.05, 0.1, 0.06), skin, Vector3(0.16 * s, 0.0, 0.03))
		# Squinty smiling eyes: eye with a heavy upper lid
		var e := Kit.eye(head, Vector3(0.065 * s, 0.03, -0.14), Vector3(0.07, 0.07, 0.04),
				Color(0.2, 0.45, 0.5), 0.7, Vector2(0.0, -0.1))
		e.rotation_degrees = Vector3(0, -10 * s, 0)
		Kit.blob(head, Vector3(0.085, 0.035, 0.055), skin, Vector3(0.065 * s, 0.07, -0.142),
				Vector3(0, -10 * s, 4 * s), 0.8)
		# Bushy brows, raised in the middle (goofy)
		var bp := Vector3(0.07 * s, 0.11, -0.15)
		Kit.tube(head, [bp + Vector3(-0.045 * s, 0.022, 0.0), bp + Vector3(0.0, 0.03, -0.006),
				bp + Vector3(0.05 * s, -0.005, 0.012)], 0.022, 0.014, beard_d, 4, 6)
		# Cheeks
		Kit.blob(head, Vector3(0.06, 0.045, 0.04), Toon.mat(Color(0.95, 0.55, 0.5), {"outline": 0.0, "rim": 0.0}),
				Vector3(0.1 * s, -0.02, -0.13))
	# Big friendly nose
	Kit.blob(head, Vector3(0.075, 0.085, 0.08), skin, Vector3(0, -0.02, -0.17), Vector3(-10, 0, 0))

	# Beard: big round bush with a mustache on top
	Kit.blob(head, Vector3(0.34, 0.34, 0.24), beard, Vector3(0, -0.2, -0.06), Vector3(10, 0, 0), 0.9,
			Vector2(1.2, 1.1))
	Kit.blob(head, Vector3(0.22, 0.16, 0.16), beard, Vector3(0, -0.33, -0.1), Vector3(20, 0, 0), 0.9)
	for s: float in [-1.0, 1.0]:
		Kit.blob(head, Vector3(0.08, 0.22, 0.2), beard, Vector3(0.14 * s, -0.08, -0.02), Vector3.ZERO, 0.9)
		Kit.tube(head, [Vector3(0.0, -0.075, -0.185), Vector3(0.06 * s, -0.08, -0.18),
				Vector3(0.11 * s, -0.11, -0.16), Vector3(0.13 * s, -0.15, -0.14)],
				0.035, 0.012, beard_d, 5, 8)
	# Big goofy grin under the mustache
	var gm := Toon.mat(Color(0.3, 0.08, 0.1), {"outline": 0.0, "rim": 0.0})
	var grin := [Vector3(-0.075, -0.115, -0.158), Vector3(-0.04, -0.142, -0.172), Vector3(0.0, -0.15, -0.176),
			Vector3(0.04, -0.142, -0.172), Vector3(0.075, -0.115, -0.158)]
	Kit.tube(head, grin, 0.016, 0.016, gm, 5, 8)
	Kit.tube(head, [Vector3(-0.05, -0.126, -0.176), Vector3(0.0, -0.137, -0.188), Vector3(0.05, -0.126, -0.176)],
			0.008, 0.008, Toon.mat(Color(0.98, 0.96, 0.9), {"outline": 0.0, "rim": 0.0}), 5, 6)

	# Hair: thinning on top, long down the back in a loose tail
	Kit.blob(head, Vector3(0.33, 0.24, 0.3), beard, Vector3(0, 0.07, 0.05), Vector3(-25, 0, 0), 0.9)
	for s: float in [-1.0, 1.0]:
		pass
	Kit.blob(head, Vector3(0.34, 0.32, 0.16), beard, Vector3(0, -0.06, 0.12), Vector3(-8, 0, 0), 0.85,
			Vector2(1.0, 1.0))
	Kit.tube(head, [Vector3(0, 0.08, 0.15), Vector3(0, -0.06, 0.2), Vector3(0, -0.22, 0.22),
			Vector3(0.02, -0.38, 0.2)], 0.08, 0.03, beard, 5, 10)
	Kit.blob(head, Vector3(0.07, 0.04, 0.07), Toon.mat(STRIPE_B), Vector3(0, -0.1, 0.205),
			Vector3(15, 0, 0), 0.7)
	# Bead headband
	var band := []
	for i in 13:
		var a := TAU * float(i) / 12.0
		band.append(Vector3(sin(a) * 0.168, 0.13 + cos(a) * 0.015, -cos(a) * 0.168))
	Kit.tube(head, band, 0.018, 0.018, Toon.mat(STRIPE_A), 2, 6)
	# Brass goggles pushed up on the forehead
	for s: float in [-1.0, 1.0]:
		var g := Kit.pivot(head, Vector3(0.065 * s, 0.175, -0.145))
		g.rotation_degrees = Vector3(-35, -10 * s, 0)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.035
		ring.outer_radius = 0.055
		ring.rings = 16
		ring.ring_segments = 8
		Kit.part(g, ring, brass, Vector3.ZERO, Vector3(90, 0, 0))
		Kit.blob(g, Vector3(0.075, 0.075, 0.02), Toon.lit(Color(0.3, 0.9, 1.0), 0.8, 0.0),
				Vector3(0, 0, 0.0))
	Kit.blob(head, Vector3(0.03, 0.02, 0.02), brass, Vector3(0, 0.18, -0.155))
