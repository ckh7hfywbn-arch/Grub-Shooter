class_name PlayerArt
extends RefCounted
## The player (default look). 18, raised in the woods by Ryder.
## Built on body shapes so every strap, belt and band wraps the surface
## it sits on. Faces -Z, feet on y = 0, about 1.8 tall.
## Colors come from a palette so we can try colorways.

const BASE := {
	"hoodie": Color(0.15, 0.15, 0.17), "hoodie_dark": Color(0.1, 0.1, 0.12),
	"pants": Color(0.11, 0.11, 0.125), "pants_dark": Color(0.075, 0.075, 0.09),
	"shoe": Color(0.95, 0.95, 0.93), "shoe_shade": Color(0.86, 0.86, 0.84),
	"accent": Color(0.62, 0.3, 1.0), "string": Color(0.88, 0.88, 0.86),
	"skin": Color(0.64, 0.4, 0.25), "hair": Color(0.24, 0.15, 0.1),
	"hair_tip": Color(0.52, 0.4, 0.25), "eye": Color(0.38, 0.24, 0.12),
	"glow": Color(0.62, 0.3, 1.0),
}

const PALETTES := {
	"default": {},
	"forest": {"hoodie": Color(0.13, 0.3, 0.2), "hoodie_dark": Color(0.08, 0.2, 0.13), "accent": Color(0.3, 0.9, 0.5), "glow": Color(0.3, 0.9, 0.5)},
	"ember": {"hoodie": Color(0.58, 0.22, 0.09), "hoodie_dark": Color(0.4, 0.14, 0.06), "accent": Color(1.0, 0.55, 0.15), "glow": Color(1.0, 0.55, 0.15)},
	"frost": {"hoodie": Color(0.62, 0.7, 0.8), "hoodie_dark": Color(0.45, 0.52, 0.62), "pants": Color(0.12, 0.16, 0.3), "pants_dark": Color(0.08, 0.1, 0.2), "accent": Color(0.4, 0.85, 1.0), "glow": Color(0.4, 0.85, 1.0)},
	"violet": {"hoodie": Color(0.33, 0.14, 0.52), "hoodie_dark": Color(0.22, 0.09, 0.36), "accent": Color(0.3, 0.95, 0.85), "glow": Color(0.3, 0.95, 0.85)},
	"sand": {"hoodie": Color(0.56, 0.45, 0.3), "hoodie_dark": Color(0.4, 0.31, 0.2), "pants": Color(0.25, 0.17, 0.12), "pants_dark": Color(0.17, 0.11, 0.08)},
}
const OUTFIT_NAMES := {"default": "STONEWASH", "forest": "MOSSBACK", "ember": "EMBER", "frost": "FROSTBITE", "violet": "NIGHT BLOOM", "sand": "DUSTY TRAIL"}
const OUTFIT_ORDER := ["default", "forest", "ember", "frost", "violet", "sand"]


static func build(parent: Node3D, palette: String = "default") -> Node3D:
	var c: Dictionary = BASE.duplicate()
	c.merge(PALETTES.get(palette, {}), true)
	var root := Node3D.new()
	parent.add_child(root)
	var o := 1.8
	var M := func(col: Color, extra: Dictionary = {}) -> ShaderMaterial:
		var d := {"outline": o, "grain": 0.05}
		d.merge(extra, true)
		return Toon.mat(col, d)
	var skin: ShaderMaterial = M.call(c.skin, {"rim": 0.3, "rim_color": Color(1.0, 0.72, 0.6),
			"grain": 0.0, "shade": Color(0.47, 0.29, 0.25), "grad_amt": 0.1,
			"mid": (c.skin as Color).lerp(Color(0.47, 0.29, 0.25), 0.4)})
	# Stonewashed black: strong uneven fading from the grain noise, cool grey rim
	var hoodie: ShaderMaterial = M.call(c.hoodie, {"grain": 0.42, "rim": 0.45,
			"rim_color": Color(0.7, 0.75, 0.85), "shade": Color(0.06, 0.06, 0.08), "grad_amt": 0.12})
	var hoodie_d: ShaderMaterial = M.call(c.hoodie_dark, {"grain": 0.3, "rim": 0.3,
			"rim_color": Color(0.6, 0.65, 0.75), "shade": Color(0.04, 0.04, 0.05)})
	var pants: ShaderMaterial = M.call(c.pants, {"grain": 0.18, "rim": 0.4,
			"rim_color": Color(0.65, 0.7, 0.8), "shade": Color(0.04, 0.04, 0.05), "grad_amt": 0.1})
	var pants_d: ShaderMaterial = M.call(c.pants_dark, {"grain": 0.15, "rim": 0.3,
			"rim_color": Color(0.6, 0.65, 0.75), "shade": Color(0.03, 0.03, 0.04)})
	var shoe: ShaderMaterial = M.call(c.shoe, {"grain": 0.02, "rim": 0.1, "grad_amt": 0.0,
			"shade": Color(0.62, 0.64, 0.74)})
	var sole: ShaderMaterial = M.call(c.shoe_shade, {"grain": 0.02, "rim": 0.1, "grad_amt": 0.0,
			"shade": Color(0.58, 0.6, 0.7)})
	var string: ShaderMaterial = M.call(c.string, {"outline": 1.0, "grain": 0.0, "grad_amt": 0.0})
	var accent: ShaderMaterial = M.call(c.accent, {"outline": 1.0, "grain": 0.0, "grad_amt": 0.0})

	# ------------------------------------------------ sneakers (low-top, chunky cupsole)
	var feet := {}
	for s: float in [-1.0, 1.0]:
		var relaxed := s < 0.0
		var x := 0.115 * s + (-0.035 if relaxed else 0.0)
		feet[s] = x
		var f := Kit.pivot(root, Vector3(x, 0, -0.02))
		f.rotation_degrees.y = 14.0 if relaxed else -4.0
		# cupsole: one tall white midsole with a stitched groove, thin outsole under it
		Kit.box(f, Vector3(0.13, 0.012, 0.306), Toon.mat(Color(0.8, 0.8, 0.83), {"outline": 1.4, "grad_amt": 0.0, "grain": 0.0}),
				Vector3(0, 0.006, -0.02), Vector3.ZERO, 0.25)
		var mid := Gear.shape(Vector3(0.136, 0.052, 0.31), Vector3(0, 0.036, -0.02), 0.22)
		Gear.build(f, mid, sole)
		Gear.strap(f, Gear.loop(mid, Vector3(0, 0.045, -0.02), Vector3.UP, 0.0, 60), 0.004, 0.002,
				Toon.mat(Color(0.55, 0.56, 0.62), {"outline": 0.0, "grad_amt": 0.0}))
		# upper: low toe box, toe cap overlay, quarter panels, padded collar, heel tab
		Kit.box(f, Vector3(0.118, 0.06, 0.18), shoe, Vector3(0, 0.088, -0.085), Vector3(-5, 0, 0), 0.42,
				Vector2(0.9, 0.72))
		Kit.box(f, Vector3(0.12, 0.045, 0.085), shoe, Vector3(0, 0.08, -0.145), Vector3(-6, 0, 0), 0.45,
				Vector2(0.92, 0.8))
		Kit.box(f, Vector3(0.122, 0.095, 0.16), shoe, Vector3(0, 0.105, 0.05), Vector3.ZERO, 0.42)
		Kit.box(f, Vector3(0.112, 0.032, 0.13), sole, Vector3(0, 0.158, 0.065), Vector3(-6, 0, 0), 0.55)
		Kit.box(f, Vector3(0.05, 0.06, 0.02), sole, Vector3(0, 0.14, 0.135), Vector3(-10, 0, 0), 0.45)
		# toe perforations
		for k in 3:
			for j in 2:
				Kit.box(f, Vector3(0.008, 0.004, 0.008), Toon.mat(Color(0.7, 0.7, 0.72), {"outline": 0.0}),
						Vector3(-0.02 + k * 0.02, 0.104 - j * 0.006, -0.135 - j * 0.02), Vector3(-30, 0, 0), 0.8)
		# tongue and laces
		Kit.box(f, Vector3(0.06, 0.03, 0.12), shoe, Vector3(0, 0.15, -0.02), Vector3(-22, 0, 0), 0.5)
		for k in 4:
			Kit.box(f, Vector3(0.07, 0.008, 0.012), string, Vector3(0, 0.147 - k * 0.011, -0.065 + k * 0.03),
					Vector3(-20, 0, 0), 0.6)
		# original side emblem: a little Grub-crystal mark on the outer side
		var side := Kit.pivot(f, Vector3(0.061 * s, 0.105, 0.02))
		side.rotation_degrees = Vector3(0, 90 * s, 0)
		Kit.box(side, Vector3(0.14, 0.026, 0.006), accent, Vector3(0, -0.005, 0), Vector3(0, 0, -16 * s), 0.6,
				Vector2(0.15, 1.0))
		Kit.box(side, Vector3(0.02, 0.02, 0.006), accent, Vector3(0.045 * -s, 0.014, 0), Vector3(0, 0, 45), 0.6)

	# ------------------------------------------------ flared sweatpants
	var legs := {}
	for s: float in [-1.0, 1.0]:
		var relaxed := s < 0.0
		var ax: float = feet[s]
		var hip := Vector3(0.11 * s, 0.99, 0.0)
		var knee := Vector3(0.125 * s - (0.015 if relaxed else 0.0), 0.56 if relaxed else 0.55,
				-0.08 if relaxed else -0.03)
		var ankle := Vector3(ax, 0.2, 0.015)
		legs[s] = [hip, knee, ankle]
		# relaxed fit: roomy thigh, slight taper at the knee, then a wide flare
		Kit.tube_r(root, [hip, hip.lerp(knee, 0.5), knee, knee.lerp(ankle, 0.45), ankle],
				[0.122, 0.116, 0.102, 0.11, 0.128], pants, 6, 18)
		# flared hem resting on the sneaker
		Gear.strap(root, Gear.ring(ankle + Vector3(0, 0.012, 0), Vector3.UP, 0.128, 32), 0.03, 0.012, pants_d)
	# waist with elastic band (mostly hidden by the hoodie)
	var hips := Gear.shape(Vector3(0.38, 0.2, 0.26), Vector3(0, 0.98, 0.0), 0.55)
	Gear.build(root, hips, pants)

	var split := root.get_child_count()
	# ------------------------------------------------ oversized hoodie
	# Boxy, dropped-shoulder body that hangs straight to the hips
	var body := Gear.shape(Vector3(0.48, 0.62, 0.31), Vector3(0, 1.235, 0.0), 0.62, Vector2(1.1, 0.98))
	Gear.build(root, body, hoodie)
	# slight blousing above the ribbed hem
	var blouse := Gear.shape(Vector3(0.5, 0.12, 0.32), Vector3(0, 1.0, 0.0), 0.7)
	Gear.build(root, blouse, hoodie)
	var hem := Gear.shape(Vector3(0.44, 0.07, 0.29), Vector3(0, 0.935, 0.0), 0.5)
	Gear.build(root, hem, hoodie_d)
	for k in 3:
		Gear.strap(root, Gear.loop(hem, Vector3(0, 0.915 + k * 0.02, 0), Vector3.UP, 0.0, 48), 0.004, 0.003, hoodie)
	# kangaroo pocket
	var ph: Array = Gear.hit(body, Vector3(0, 1.06, 0), Vector3(0, 0, -1))
	var pk := Gear.mount(root, ph[0], ph[1], Vector3.UP)
	Kit.box(pk, Vector3(0.28, 0.15, 0.02), hoodie, Vector3(0, 0, -0.006), Vector3.ZERO, 0.4, Vector2(0.75, 1.0))
	for s: float in [-1.0, 1.0]:
		Kit.box(pk, Vector3(0.018, 0.14, 0.024), hoodie_d, Vector3(0.115 * s, -0.005, -0.008), Vector3(0, 0, 22 * s), 0.4)
	# hood lying on the back, opening around the neck
	Gear.strap(root, Gear.ring(Vector3(0, 1.56, 0.015), Vector3(0, 1, 0.15), 0.092, 36), 0.06, 0.032, hoodie_d)
	var hood := Gear.mount(root, Vector3(0, 1.5, 0.15), Vector3(0, 0.25, 1), Vector3(0, 1, -0.3))
	Kit.box(hood, Vector3(0.3, 0.24, 0.08), hoodie, Vector3(0, 0, -0.035), Vector3(8, 0, 0), 0.75, Vector2(0.75, 1.0))
	Kit.box(hood, Vector3(0.22, 0.17, 0.04), hoodie_d, Vector3(0, 0.02, -0.075), Vector3(8, 0, 0), 0.75, Vector2(0.7, 1.0))
	# drawstrings with metal tips
	for s: float in [-1.0, 1.0]:
		var top := Vector3(0.035 * s, 1.55, -0.09)
		var sh: Array = Gear.hit(body, Vector3(0.04 * s, 1.36, 0), Vector3(0.1 * s, 0.0, -1))
		var low: Vector3 = sh[0] + sh[1] * 0.012
		Kit.tube(root, [top, top.lerp(low, 0.5) + Vector3(0, 0, -0.02), low], 0.006, 0.006, string, 5, 6)
		Kit.box(root, Vector3(0.012, 0.03, 0.012), Toon.mat(Color(0.8, 0.8, 0.82), {"gloss": 1.0, "outline": 0.8}),
				low + Vector3(0, -0.02, -0.002), Vector3.ZERO, 0.6)

	# ------------------------------------------------ arms: dropped shoulder, wide sleeves, bunched cuffs
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(0.275 * s, 1.42, 0.0)
		var el := Vector3(0.345 * s, 1.18, 0.05)
		var wr := Vector3(0.36 * s, 0.97, -0.04)
		var cap := Gear.shape(Vector3(0.15, 0.15, 0.19), Vector3(0.262 * s, 1.43, 0.0), 0.75)
		Gear.build(root, cap, hoodie)
		Kit.tube_r(root, [sh, sh.lerp(el, 0.5), el], [0.095, 0.09, 0.085], hoodie, 5, 16)
		Kit.tube_r(root, [el, el.lerp(wr, 0.5), wr + (wr - el).normalized() * -0.04], [0.085, 0.082, 0.074], hoodie, 5, 16)
		var fa := (wr - el).normalized()
		# fabric bunching just above the cuff
		for k in 2:
			Gear.strap(root, Gear.ring(wr - fa * (0.07 + 0.035 * k), fa, 0.078 - 0.004 * k, 24), 0.022, 0.01, hoodie)
		# fold line at the elbow
		Gear.strap(root, Gear.ring(el, (wr - sh).normalized(), 0.087, 24), 0.008, 0.004, hoodie_d)
		# ribbed cuff
		Gear.strap(root, Gear.ring(wr - fa * 0.015, fa, 0.06, 24), 0.05, 0.016, hoodie_d)
		_hand(root, wr + fa * 0.02, s, skin, skin)

	# ------------------------------------------------ neck
	Kit.tube_r(root, [Vector3(0, 1.5, 0.01), Vector3(0, 1.66, 0.0)], [0.066, 0.06], skin, 2, 12)

	_head(root, skin, c)
	# Pose: weight on the right leg, shoulders counter-tilted, head turned
	var upper := Kit.pivot(root, Vector3(0, 1.0, 0))
	var kids := root.get_children().slice(split)
	for k in kids:
		if k != upper:
			k.reparent(upper, true)
	upper.rotation_degrees = Vector3(0, 7, 2.5)
	var head := upper.find_child("Head", true, false) as Node3D
	if head:
		head.rotation_degrees = Vector3(-4, -12, -2)
	return root


## Index of the path point whose normal faces most along dir.
static func front_index(path: Dictionary, dir: Vector3) -> int:
	var best := 0
	var bd := -9.0
	var d := dir.normalized()
	for i in path.nrm.size():
		var v: float = (path.nrm[i] as Vector3).dot(d)
		if v > bd:
			bd = v
			best = i
	return best


static func _on(root: Node3D, path: Dictionary, i: int, thick: float, fn: Callable) -> void:
	var f: Array = Gear.frame(path, i, thick)
	fn.call(Gear.mount(root, f[0], f[1], Vector3.UP))


static func _hand(root: Node3D, wrist: Vector3, s: float, skin: Material, glove: Material) -> void:
	var h := Kit.pivot(root, wrist)
	h.scale = Vector3.ONE * 1.3
	h.rotation_degrees = Vector3(0, -20 * s, 6 * s)
	Kit.box(h, Vector3(0.05, 0.085, 0.075), glove, Vector3(0, -0.04, 0), Vector3.ZERO, 0.42)
	for i in 4:
		var z := -0.027 + i * 0.018
		var f0 := Vector3(0.0, -0.085, z)
		Kit.tube_r(h, [f0, f0 + Vector3(-0.008 * s, -0.022, 0.0), f0 + Vector3(-0.018 * s, -0.04, 0.002)],
				[0.0125, 0.0115, 0.0105], skin, 3, 8)
		Kit.box(h, Vector3(0.024, 0.02, 0.019), glove, f0 + Vector3(0, 0.006, 0), Vector3.ZERO, 0.5)
	Kit.tube_r(h, [Vector3(-0.01 * s, -0.035, -0.035), Vector3(-0.025 * s, -0.06, -0.05),
			Vector3(-0.03 * s, -0.08, -0.045)], [0.013, 0.011, 0.009], skin, 3, 8)


static func _head(root: Node3D, skin: Material, c: Dictionary) -> void:
	var head := Kit.pivot(root, Vector3(0, 1.735, -0.005))
	head.name = "Head"
	head.scale = Vector3.ONE * 0.92
	var flat := {"outline": 0.0, "rim": 0.0, "grain": 0.0, "grad_amt": 0.0}
	var sk: Color = c.skin
	var stubble_c := sk.lerp(Color(0.22, 0.15, 0.12), 0.4)
	var buzz_c := Color(0.16, 0.1, 0.07)
	# One skull with the buzzcut and jaw stubble painted on by the shader,
	# so both follow the head exactly.
	var face_skin := Toon.mat(sk, {"rim": 0.3, "rim_color": Color(1.0, 0.72, 0.6), "outline": 1.8,
			"grain": 0.0, "shade": Color(0.47, 0.29, 0.25), "grad_amt": 0.0,
			"mid": sk.lerp(Color(0.47, 0.29, 0.25), 0.4),
			"pattern": 5, "pat_a": buzz_c, "pat_b": Color(stubble_c.r, stubble_c.g, stubble_c.b, 0.7),
			"pat_scale": 0.058})
	Kit.box(head, Vector3(0.24, 0.3, 0.26), face_skin, Vector3(0, 0.0, 0.005), Vector3(0, 0, 180), 0.86,
			Vector2(0.72, 0.84))
	var skin_d := Toon.mat(sk.darkened(0.12), {"outline": 0.0, "rim": 0.1, "grain": 0.0, "grad_amt": 0.0,
			"shade": Color(0.36, 0.2, 0.18)})
	var lash := Toon.mat(Color(0.1, 0.06, 0.05), flat)
	var brow := Toon.mat((c.hair as Color).darkened(0.35), {"outline": 0.0, "rim": 0.0, "grain": 0.0})

	for s: float in [-1.0, 1.0]:
		# ears: shell with a darker inner bowl
		var ear := Kit.pivot(head, Vector3(0.113 * s, -0.01, 0.022))
		ear.rotation_degrees = Vector3(0, -8 * s, -6 * s)
		Kit.box(ear, Vector3(0.02, 0.056, 0.04), skin, Vector3.ZERO, Vector3.ZERO, 0.6, Vector2(1.0, 0.85))
		Kit.box(ear, Vector3(0.01, 0.032, 0.02), skin_d, Vector3(0.007 * s, 0.002, -0.002), Vector3.ZERO, 0.7)
		_eye(head, Vector3(0.046 * s, 0.012, -0.1), s, c.eye, skin, lash)
		# brows: thick, straight, a touch lower at the inner end (focused)
		Kit.box(head, Vector3(0.052, 0.014, 0.018), brow, Vector3(0.048 * s, 0.043, -0.113),
				Vector3(0, -12 * s, 6 * s), 0.5, Vector2(0.75, 1.0))
	# nose: one clean wedge from bridge to tip, soft nostril shadow
	var nose := Toon.mat(sk, {"outline": 0.0, "rim": 0.15, "grain": 0.0, "grad_amt": 0.0,
			"shade": Color(0.46, 0.28, 0.24), "mid": sk.lerp(Color(0.47, 0.29, 0.25), 0.4)})
	Kit.box(head, Vector3(0.034, 0.068, 0.034), nose, Vector3(0, -0.024, -0.116), Vector3(-14, 0, 0), 0.75,
			Vector2(0.42, 0.42))
	Kit.box(head, Vector3(0.026, 0.005, 0.01), skin_d, Vector3(0, -0.058, -0.121), Vector3.ZERO, 0.8)
	# mouth: a calm line with a soft lower-lip shadow
	Kit.box(head, Vector3(0.048, 0.0035, 0.012), Toon.mat(Color(0.24, 0.11, 0.09), flat),
			Vector3(0, -0.084, -0.121), Vector3.ZERO, 0.5, Vector2(0.9, 1.0))
	Kit.box(head, Vector3(0.034, 0.006, 0.01), Toon.mat(sk.lerp(Color(0.62, 0.34, 0.28), 0.4), flat),
			Vector3(0, -0.093, -0.119), Vector3.ZERO, 0.6)
	Kit.box(head, Vector3(0.024, 0.005, 0.01), skin_d, Vector3(0, -0.103, -0.115), Vector3.ZERO, 0.6)
	Kit.no_shadows(head)


## Adult stylized eye: set into the face, hooded by the upper lid.
static func _eye(head: Node3D, pos: Vector3, s: float, iris_c: Color, skin: Material, lash: Material) -> void:
	var e := Kit.pivot(head, pos)
	e.rotation_degrees = Vector3(0, -12 * s, 0)
	var flat := {"outline": 0.0, "rim": 0.0, "grain": 0.0, "grad_amt": 0.0}
	Kit.box(e, Vector3(0.05, 0.026, 0.02), Toon.mat(Color(0.93, 0.91, 0.88), {"outline": 0.0, "rim": 0.0,
			"grain": 0.0, "grad_amt": 0.0, "shade": Color(0.7, 0.66, 0.68)}), Vector3.ZERO, Vector3.ZERO, 0.7,
			Vector2(0.8, 1.0))
	Kit.box(e, Vector3(0.024, 0.024, 0.01), Toon.mat(iris_c, flat), Vector3(0.0, -0.001, -0.007), Vector3.ZERO, 1.0)
	Kit.box(e, Vector3(0.012, 0.012, 0.01), Toon.mat(Color(0.04, 0.03, 0.03), flat), Vector3(0, -0.001, -0.009), Vector3.ZERO, 1.0)
	Kit.box(e, Vector3(0.006, 0.006, 0.006), Toon.lit(Color.WHITE, 0.6, 0.0), Vector3(-0.004, 0.004, -0.0115), Vector3.ZERO, 1.0)
	# upper lid: skin fold with a dark lash line, hooding the top of the eye
	Kit.box(e, Vector3(0.058, 0.016, 0.026), skin, Vector3(0, 0.014, -0.002), Vector3(-15, 0, 4 * s), 0.6,
			Vector2(0.85, 1.0))
	Kit.box(e, Vector3(0.054, 0.006, 0.016), lash, Vector3(0, 0.0085, -0.008), Vector3(0, 0, 4 * s), 0.5)
