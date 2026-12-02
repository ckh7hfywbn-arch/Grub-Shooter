class_name RaiderArt
extends RefCounted
## Grub Grabber Raider (grunt). Big up top, short legs, gas mask with
## orange lenses, hazard-striped crew vest, a mechanical grabber claw on
## one hand and a cage of stolen Grubs on his back.
## Faces -Z, feet on y = 0, about 1.95 tall.

const SUIT := Color(0.2, 0.2, 0.25)
const VEST := Color(0.95, 0.62, 0.12)
const HAZARD := Color(0.1, 0.09, 0.12)
const RUST := Color(0.66, 0.3, 0.14)
const METAL := Color(0.42, 0.44, 0.5)
const MASK := Color(0.28, 0.3, 0.32)
const LENS := Color(1.0, 0.45, 0.08)
const BOOT := Color(0.12, 0.1, 0.12)


static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var suit := Toon.mat(SUIT, {"rim": 0.4, "rim_color": Color(1.0, 0.6, 0.3), "grain": 0.12})
	var vest := Toon.mat(VEST, {"rim": 0.3, "grain": 0.14})
	var hz := Toon.mat(HAZARD)
	var rust := Toon.mat(RUST, {"gloss": 0.6, "gloss_size": 0.96, "grain": 0.3})
	var metal := Toon.mat(METAL, {"gloss": 1.0, "gloss_size": 0.95, "rim": 0.35, "grain": 0.15})
	var mask := Toon.mat(MASK, {"gloss": 0.5, "gloss_size": 0.97})
	var lens := Toon.lit(LENS, 2.2, 1.6)
	var boot := Toon.mat(BOOT, {"gloss": 0.5, "gloss_size": 0.97})
	var strap := Toon.mat(Color(0.25, 0.16, 0.1))

	for s: float in [-1.0, 1.0]:
		# Big boots with steel toe caps
		Kit.blob(root, Vector3(0.26, 0.22, 0.42), boot, Vector3(0.17 * s, 0.11, -0.05),
				Vector3.ZERO, 0.5, Vector2(0.9, 0.75))
		Kit.blob(root, Vector3(0.2, 0.12, 0.16), metal, Vector3(0.17 * s, 0.1, -0.2), Vector3.ZERO, 0.7)
		Kit.blob(root, Vector3(0.26, 0.12, 0.26), boot, Vector3(0.17 * s, 0.27, 0.0), Vector3.ZERO, 0.6)
		# Short thick legs, knee pads
		var hip := Vector3(0.15 * s, 0.78, 0.0)
		var knee := Vector3(0.17 * s, 0.5, -0.03)
		var ankle := Vector3(0.17 * s, 0.3, 0.0)
		Kit.limb(root, hip, knee, 0.14, 0.12, suit)
		Kit.limb(root, knee, ankle, 0.12, 0.13, suit)
		Kit.blob(root, Vector3(0.17, 0.15, 0.08), rust, knee + Vector3(0, 0.02, -0.1), Vector3.ZERO, 0.5)
	Kit.blob(root, Vector3(0.48, 0.24, 0.32), suit, Vector3(0, 0.82, 0), Vector3.ZERO, 0.7)
	# Belt with pouches and a coiled catch-net
	Kit.blob(root, Vector3(0.52, 0.08, 0.36), strap, Vector3(0, 0.9, 0), Vector3.ZERO, 0.6)
	for x: float in [-0.2, 0.2]:
		Kit.blob(root, Vector3(0.11, 0.12, 0.08), strap, Vector3(x, 0.86, -0.18), Vector3.ZERO, 0.5)

	# Barrel chest + gut
	Kit.blob(root, Vector3(0.66, 0.6, 0.42), suit, Vector3(0, 1.22, 0.0), Vector3.ZERO, 0.7,
			Vector2(1.12, 1.0))
	Kit.blob(root, Vector3(0.52, 0.34, 0.36), suit, Vector3(0, 1.0, -0.05), Vector3.ZERO, 0.95)
	# Crew vest with hazard stripes
	Kit.blob(root, Vector3(0.7, 0.42, 0.45), vest, Vector3(0, 1.28, 0.0), Vector3.ZERO, 0.62,
			Vector2(1.1, 1.0))
	for i in 5:
		var x := -0.24 + i * 0.12
		Kit.blob(root, Vector3(0.05, 0.38, 0.02), hz, Vector3(x, 1.24, -0.226),
				Vector3(0, 0, 30), 0.4)
	Kit.blob(root, Vector3(0.66, 0.05, 0.44), hz, Vector3(0, 1.07, 0.0), Vector3.ZERO, 0.6)
	# Crew emblem: a claw scratch, three glowing slashes
	var emb := Kit.pivot(root, Vector3(0.16, 1.38, -0.235))
	Kit.blob(emb, Vector3(0.15, 0.15, 0.03), hz, Vector3.ZERO, Vector3.ZERO, 0.6)
	for k in 3:
		Kit.blob(emb, Vector3(0.022, 0.11, 0.02), lens, Vector3(-0.035 + k * 0.035, 0.0, -0.015),
				Vector3(0, 0, 20), 0.6, Vector2(0.3, 0.3))

	# Shoulders: one big scrap pauldron with bolts, one bare pad
	Kit.blob(root, Vector3(0.34, 0.2, 0.36), rust, Vector3(-0.38, 1.5, 0.0), Vector3(0, 0, 20), 0.5,
			Vector2(0.8, 0.8))
	Kit.blob(root, Vector3(0.36, 0.08, 0.38), metal, Vector3(-0.36, 1.43, 0.0), Vector3(0, 0, 20), 0.5)
	for z: float in [-0.12, 0.0, 0.12]:
		Kit.blob(root, Vector3(0.05, 0.12, 0.05), metal, Vector3(-0.42, 1.62, z),
				Vector3(0, 0, 20), 0.5, Vector2(0.1, 0.1))
	Kit.blob(root, Vector3(0.24, 0.17, 0.28), suit, Vector3(0.36, 1.46, 0.0), Vector3(0, 0, -20), 0.8)

	# Arms
	var arm_l := [Vector3(-0.4, 1.42, 0.0), Vector3(-0.48, 1.12, 0.02), Vector3(-0.45, 0.88, -0.1)]
	var arm_r := [Vector3(0.4, 1.42, 0.0), Vector3(0.5, 1.15, -0.06), Vector3(0.42, 1.08, -0.38)]
	for arm in [arm_l, arm_r]:
		Kit.limb(root, arm[0], arm[1], 0.11, 0.1, suit)
		Kit.limb(root, arm[1], arm[2], 0.1, 0.1, suit)
		Kit.blob(root, Vector3(0.22, 0.12, 0.22), rust, arm[1].lerp(arm[2], 0.55),
				Vector3(0, 0, 0), 0.5)
	# Left hand: the grabber claw gauntlet
	var claw := Kit.pivot(root, Vector3(-0.45, 0.78, -0.14))
	Kit.blob(claw, Vector3(0.2, 0.18, 0.22), metal, Vector3.ZERO, Vector3.ZERO, 0.5)
	Kit.blob(claw, Vector3(0.08, 0.08, 0.08), lens, Vector3(0, 0.0, -0.11))
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.5
		var base := Vector3(cos(a) * 0.07, -0.06 + sin(a) * 0.04, -0.03 + sin(a) * 0.03)
		Kit.tube(claw, [base, base + Vector3(cos(a) * 0.06, -0.1, -0.04),
				base + Vector3(cos(a) * 0.02, -0.19, -0.02)], 0.03, 0.012, metal, 4, 8)
	# Right hand holds a crude scrap blaster
	var gun := Kit.pivot(root, Vector3(0.42, 1.08, -0.45))
	Kit.blob(gun, Vector3(0.14, 0.12, 0.13), Toon.mat(Color(0.3, 0.2, 0.15)), Vector3(0, -0.02, 0.06), Vector3.ZERO, 0.7)
	Kit.blob(gun, Vector3(0.16, 0.18, 0.46), rust, Vector3(0, 0.06, -0.12), Vector3.ZERO, 0.45)
	Kit.blob(gun, Vector3(0.11, 0.3, 0.11), metal, Vector3(0, 0.08, -0.42), Vector3(90, 0, 0), 0.9)
	var muzzle := TorusMesh.new()
	muzzle.inner_radius = 0.045
	muzzle.outer_radius = 0.07
	Kit.part(gun, muzzle, lens, Vector3(0, 0.08, -0.565), Vector3(90, 0, 0))
	Kit.blob(gun, Vector3(0.08, 0.08, 0.12), Toon.lit(LENS, 1.4, 1.2), Vector3(0, 0.18, -0.05), Vector3.ZERO, 0.6)

	# Grub cage on his back with stolen Grubs inside
	var cage := Kit.pivot(root, Vector3(0, 1.28, 0.36))
	Kit.blob(cage, Vector3(0.44, 0.08, 0.32), metal, Vector3(0, 0.3, 0), Vector3.ZERO, 0.6)
	Kit.blob(cage, Vector3(0.44, 0.08, 0.32), metal, Vector3(0, -0.3, 0), Vector3.ZERO, 0.6)
	var inside := Toon.mat(Color(0.08, 0.06, 0.12), {"outline": 0.0, "rim": 0.0})
	Kit.blob(cage, Vector3(0.4, 0.56, 0.12), inside, Vector3(0, 0, -0.08), Vector3.ZERO, 0.5)
	var cols := [Color(1.0, 0.5, 0.1), Color(0.3, 1.0, 0.5), Color(0.3, 0.7, 1.0)]
	for k in 3:
		var g := GuppyArt.build(cage, false, cols[k])
		g.scale = Vector3.ONE * 0.42
		g.position = Vector3(-0.11 + k * 0.11, -0.25 + (k % 2) * 0.24, 0.0)
		g.rotation_degrees = Vector3(0, 180 + (k - 1) * 30, 0)
	for i in 7:
		var x := -0.19 + i * 0.0633
		Kit.tube(cage, [Vector3(x, -0.3, 0.15), Vector3(x, 0.3, 0.15)], 0.014, 0.014, metal, 1, 6)
	Kit.tube(cage, [Vector3(-0.22, 0.3, 0.0), Vector3(-0.3, 0.45, 0.0), Vector3(0.0, 0.52, 0.0),
			Vector3(0.3, 0.45, 0.0), Vector3(0.22, 0.3, 0.0)], 0.025, 0.025, metal, 4, 8)
	# Straps over the shoulders
	for s: float in [-1.0, 1.0]:
		Kit.tube(root, [Vector3(0.16 * s, 1.0, 0.24), Vector3(0.2 * s, 1.56, 0.12),
				Vector3(0.18 * s, 1.55, -0.16), Vector3(0.16 * s, 1.2, -0.25)], 0.03, 0.03, strap, 5, 6)

	_head(root, mask, lens, metal, vest, suit)
	return root


static func _recolor(g: Node3D, c: Color) -> void:
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := mi.material_override as ShaderMaterial
		if m == null:
			continue
		var e = m.get_shader_parameter("emission_energy")
		if e != null and e > 0.9:
			mi.material_override = Toon.lit(c, 1.3, 1.0)


static func _head(root: Node3D, mask: Material, lens: Material, metal: Material,
		hood_m: Material, suit: Material) -> void:
	var head := Kit.pivot(root, Vector3(0, 1.72, -0.04))
	head.name = "Head"
	# Hood
	Kit.blob(head, Vector3(0.4, 0.38, 0.4), hood_m, Vector3(0, 0.03, 0.04), Vector3.ZERO, 0.85)
	Kit.blob(head, Vector3(0.44, 0.14, 0.42), hood_m, Vector3(0, -0.14, 0.06), Vector3.ZERO, 0.8)
	# Mask plate
	Kit.blob(head, Vector3(0.32, 0.3, 0.2), mask, Vector3(0, -0.01, -0.12), Vector3.ZERO, 0.7)
	# Goggle lenses: big round orange
	for s: float in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.045
		ring.outer_radius = 0.072
		ring.rings = 18
		Kit.part(head, ring, metal, Vector3(0.075 * s, 0.03, -0.215), Vector3(90, 0, 0))
		Kit.blob(head, Vector3(0.1, 0.1, 0.04), lens, Vector3(0.075 * s, 0.03, -0.215))
		# Angry slant strip over each lens
		Kit.blob(head, Vector3(0.12, 0.03, 0.05), mask, Vector3(0.075 * s, 0.09, -0.22),
				Vector3(0, 0, 18 * s), 0.5)
	# Filter snout
	Kit.blob(head, Vector3(0.14, 0.12, 0.14), metal, Vector3(0, -0.1, -0.23), Vector3(90, 0, 0), 0.8)
	Kit.blob(head, Vector3(0.12, 0.02, 0.12), Toon.mat(Color(0.1, 0.1, 0.12), {"outline": 0.0}),
			Vector3(0, -0.1, -0.30), Vector3(90, 0, 0), 0.8)
	for s: float in [-1.0, 1.0]:
		Kit.blob(head, Vector3(0.09, 0.09, 0.09), metal, Vector3(0.15 * s, -0.08, -0.17), Vector3(0, 0, 90), 0.6)
	# Hose from the snout back to the cage
	Kit.tube(head, [Vector3(0.05, -0.15, -0.26), Vector3(0.18, -0.28, -0.12),
			Vector3(0.24, -0.25, 0.15), Vector3(0.14, -0.38, 0.3)], 0.025, 0.025, suit, 5, 6)
