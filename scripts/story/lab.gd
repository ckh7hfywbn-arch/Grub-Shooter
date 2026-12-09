class_name Lab
extends Node3D
## The underground lab beneath Ryder's shack. Play pen for Grubs you aren't
## using, a capsule wall, an upgrade bench and a training ring.

const CEIL := 3.8

var stairs_pos := Vector3(-6.4, 0, 3.0)
var arrive_pos := Vector3(-5.2, 0, 2.2)
var pen_pos := Vector3(4.6, 0, 0.2)
var capsule_pos := Vector3(-7.3, 0, -2.4)
var bench_pos := Vector3(-2.6, 0, -4.4)
var train_pos := Vector3(0.6, 0, 2.6)
var ryder_pos := Vector3(-3.4, 0, 0.6)
var ryder: Node3D
var computer_pos := Vector3(-5.6, 0, -6.1)
var symbol_screen: MeshInstance3D
var _static: StaticBody3D
var _grubs: Array[Dictionary] = []
var _guests: Array[Dictionary] = []   # Grubs you brought home (cleared by New Game)
var _rng := RandomNumberGenerator.new()
const PEN_MIN := Vector2(2.1, -4.3)
const PEN_MAX := Vector2(7.1, -0.4)


func build() -> void:
	_rng.seed = 5
	_static = StaticBody3D.new()
	_static.collision_layer = 1
	add_child(_static)
	var stone := Mat.stone(Color(0.17, 0.18, 0.26), 0.9)
	var stone_hi := Mat.stone(Color(0.24, 0.25, 0.34), 0.85)
	var metal := Mat.std(Color(0.3, 0.33, 0.4), 0.4, 0.8)
	var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
	var warm := Mat.glow(Color(1.0, 0.75, 0.45), Color(1.0, 0.65, 0.3), 3.0)

	# Shell
	Mat.mesh(self, Mat.box(Vector3(19, 0.3, 14)), Mat.stone(Color(0.15, 0.15, 0.2), 0.7), Vector3(0, -0.15, 0))
	_col(Vector3(0, -0.5, 0), Vector3(19, 1.0, 14))
	Mat.mesh(self, Mat.box(Vector3(19, 0.3, 14)), stone, Vector3(0, CEIL + 0.15, 0))
	_col(Vector3(0, CEIL + 0.5, 0), Vector3(19, 1.0, 14))
	_wall(Vector3(0, CEIL * 0.5, 7), Vector3(19, CEIL, 0.4), stone)
	_wall(Vector3(0, CEIL * 0.5, -7), Vector3(19, CEIL, 0.4), stone)
	_wall(Vector3(-9.5, CEIL * 0.5, 0), Vector3(0.4, CEIL, 14), stone)
	_wall(Vector3(9.5, CEIL * 0.5, 0), Vector3(0.4, CEIL, 14), stone)
	# Ribs and pipes
	for i in 6:
		var x := -7.5 + i * 3.0
		Mat.mesh(self, Mat.box(Vector3(0.35, 0.35, 14)), metal, Vector3(x, CEIL - 0.1, 0))
	for z: float in [-6.6, 6.6]:
		Mat.mesh(self, Mat.cyl(0.15, 0.15, 18.6, 10), metal, Vector3(0, CEIL - 0.5, z), Vector3(0, 0, 90))
		Mat.mesh(self, Mat.cyl(0.19, 0.19, 0.2, 10), brass, Vector3(-3.0, CEIL - 0.5, z), Vector3(0, 0, 90))
		Mat.mesh(self, Mat.cyl(0.19, 0.19, 0.2, 10), brass, Vector3(4.0, CEIL - 0.5, z), Vector3(0, 0, 90))
	# Wall crystals
	var ccols := [Color(0.5, 0.3, 1.0), Color(0.2, 0.8, 1.0), Color(1.0, 0.45, 0.2)]
	for i in 14:
		var side := 1.0 if i % 2 == 0 else -1.0
		var c: Color = ccols[i % 3]
		var pos := Vector3(side * 9.2, _rng.randf_range(0.5, 3.0), _rng.randf_range(-6.0, 6.0))
		Mat.mesh(self, Mat.cyl(0.0, 0.16, 0.7, 5), Mat.glow(c * 0.5, c, 2.0), pos, Vector3(0, 0, -side * 70.0 + _rng.randf_range(-15, 15)))

	# Stairs up to the cabin hatch
	for i in 8:
		Mat.mesh(self, Mat.box(Vector3(1.3, 0.45, 0.4)), stone_hi, Vector3(-8.6, 0.225 + i * 0.45, 6.4 - i * 0.4))
	_col(Vector3(-8.6, 1.9, 5.1), Vector3(1.4, 3.8, 3.2))
	Mat.mesh(self, Mat.box(Vector3(1.4, 0.2, 1.4)), brass, Vector3(-8.6, CEIL - 0.1, 3.2))
	Mat.mesh(self, Mat.sphere(0.14, 8, 5), warm, Vector3(-7.7, 3.0, 4.6))

	# Play pen
	var fence := Mat.wood_free(Color(0.3, 0.2, 0.15), 0.85)
	var moss := Mat.std(Color(0.08, 0.2, 0.17), 0.95)
	var cx := (PEN_MIN.x + PEN_MAX.x) * 0.5
	var cz := (PEN_MIN.y + PEN_MAX.y) * 0.5
	var pw := PEN_MAX.x - PEN_MIN.x
	var pd := PEN_MAX.y - PEN_MIN.y
	Mat.mesh(self, Mat.box(Vector3(pw, 0.08, pd)), moss, Vector3(cx, 0.04, cz))
	for side: float in [-1.0, 1.0]:
		Mat.mesh(self, Mat.box(Vector3(pw + 0.2, 0.08, 0.1)), fence, Vector3(cx, 0.55, cz + side * pd * 0.5))
		Mat.mesh(self, Mat.box(Vector3(pw + 0.2, 0.08, 0.1)), fence, Vector3(cx, 0.3, cz + side * pd * 0.5))
		Mat.mesh(self, Mat.box(Vector3(0.1, 0.08, pd + 0.2)), fence, Vector3(cx + side * pw * 0.5, 0.55, cz))
		Mat.mesh(self, Mat.box(Vector3(0.1, 0.08, pd + 0.2)), fence, Vector3(cx + side * pw * 0.5, 0.3, cz))
	for i in 7:
		var fx := PEN_MIN.x + i * pw / 6.0
		for fz: float in [PEN_MIN.y, PEN_MAX.y]:
			Mat.mesh(self, Mat.box(Vector3(0.1, 0.8, 0.1)), fence, Vector3(fx, 0.4, fz))
	for i in 5:
		var fz := PEN_MIN.y + i * pd / 4.0
		for fx: float in [PEN_MIN.x, PEN_MAX.x]:
			Mat.mesh(self, Mat.box(Vector3(0.1, 0.8, 0.1)), fence, Vector3(fx, 0.4, fz))
	_col(Vector3(cx, 0.4, PEN_MAX.y), Vector3(pw, 0.8, 0.15))
	_col(Vector3(cx, 0.4, PEN_MIN.y), Vector3(pw, 0.8, 0.15))
	_col(Vector3(PEN_MIN.x, 0.4, cz), Vector3(0.15, 0.8, pd))
	_col(Vector3(PEN_MAX.x, 0.4, cz), Vector3(0.15, 0.8, pd))
	# Pen decor: mushrooms, rocks, pond
	for i in 6:
		var mc := Color(0.3, 0.6, 1.0) if i % 2 else Color(0.8, 0.35, 1.0)
		var mp := Vector3(_rng.randf_range(PEN_MIN.x + 0.4, PEN_MAX.x - 0.4), 0, _rng.randf_range(PEN_MIN.y + 0.4, PEN_MAX.y - 0.4))
		Mat.mesh(self, Mat.cyl(0.04, 0.05, 0.25, 6), Mat.std(Color(0.8, 0.8, 0.85)), mp + Vector3(0, 0.2, 0))
		Mat.mesh(self, Mat.sphere(0.16, 8, 4), Mat.glow(mc * 0.5, mc, 2.2), mp + Vector3(0, 0.36, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	var pond := Mat.glow(Color(0.1, 0.3, 0.5), Color(0.2, 0.6, 1.0), 1.2)
	Mat.mesh(self, Mat.cyl(0.8, 0.8, 0.03, 20), pond, Vector3(cx + 1.4, 0.1, cz - 0.7))
	for i in 4:
		Mat.mesh(self, Mat.sphere(0.3, 7, 4), Mat.std(Color(0.2, 0.22, 0.28), 0.9), Vector3(cx - 1.8 + i * 0.5, 0.15, cz + 1.1), Vector3.ZERO, Vector3(1.3, 0.7, 1))
	var pl := OmniLight3D.new()
	pl.light_color = Color(0.6, 0.55, 1.0)
	pl.light_energy = 1.7
	pl.omni_range = 7.0
	pl.position = Vector3(cx, 2.3, cz)
	add_child(pl)

	# Grubs wandering in the pen
	var roster := [
		[Color(0.05, 0.04, 0.08), Color(0.72, 0.25, 1.0)],
		[Color(0.42, 0.28, 0.22), Color(1.0, 0.4, 0.55)],
		[Color(0.4, 0.33, 0.18), Color(1.0, 0.72, 0.25)],
		[Color(0.25, 0.5, 0.62), Color(0.5, 1.0, 1.0)],
		[Color(0.28, 0.32, 0.5), Color(0.6, 0.8, 1.0)],
		[Color(0.62, 0.4, 0.18), Color(1.0, 0.82, 0.4)],
	]
	for i in roster.size():
		var r: Array = roster[i]
		var g: Node3D
		if i == 0:
			continue   # Guppy rides with you; the pen holds the other Grubs
		else:
			g = GrubModel.build(self, r[0], r[1], false, 1.6)
			g.scale = Vector3.ONE * 0.9
		var p := Vector3(_rng.randf_range(PEN_MIN.x + 0.5, PEN_MAX.x - 0.5), 0.08, _rng.randf_range(PEN_MIN.y + 0.5, PEN_MAX.y - 0.5))
		g.position = p
		_grubs.append({"node": g, "target": p, "wait": _rng.randf_range(0.0, 2.0), "speed": _rng.randf_range(0.35, 0.6)})

	# Capsule wall on the west side
	var shelf := Mat.wood_free(Color(0.22, 0.15, 0.12), 0.85)
	for row in 3:
		Mat.mesh(self, Mat.box(Vector3(0.5, 0.06, 3.6)), shelf, Vector3(-9.2, 0.9 + row * 0.7, -2.4))
		for i in 8:
			var c: Color = ccols[(i + row) % 3]
			var gz := -3.9 + i * 0.43
			Mat.mesh(self, Mat.cyl(0.1, 0.1, 0.4, 10), Mat.additive(Color(c.r, c.g, c.b, 0.35)), Vector3(-9.15, 1.13 + row * 0.7, gz - 0.0))
			Mat.mesh(self, Mat.cyl(0.04, 0.04, 0.16, 8), Mat.glow(c * 0.5, c, 1.6) if i % 2 == 0 else Mat.std(Color(0.3, 0.3, 0.35)), Vector3(-9.15, 1.07 + row * 0.7, gz))
	for z: float in [-4.25, -0.55]:
		Mat.mesh(self, Mat.box(Vector3(0.1, 2.6, 0.1)), shelf, Vector3(-9.2, 1.3, z))
	var table := Mat.wood_free(Color(0.26, 0.18, 0.14), 0.85)
	Mat.mesh(self, Mat.box(Vector3(0.9, 0.08, 2.0)), table, Vector3(-7.6, 0.9, -2.4))
	for z: float in [-3.3, -1.5]:
		Mat.mesh(self, Mat.box(Vector3(0.7, 0.9, 0.08)), table, Vector3(-7.6, 0.45, z))
	_col(Vector3(-7.6, 0.5, -2.4), Vector3(0.9, 1.0, 2.0))
	_col(Vector3(-9.1, 1.3, -2.4), Vector3(0.7, 2.6, 3.8))
	var sc := OmniLight3D.new()
	sc.light_color = Color(0.8, 0.6, 1.0)
	sc.light_energy = 1.3
	sc.omni_range = 5.5
	sc.position = Vector3(-7.2, 2.2, -2.4)
	add_child(sc)

	# Upgrade bench: anvil and a glowing core
	Mat.mesh(self, Mat.box(Vector3(2.6, 0.12, 1.0)), metal, Vector3(bench_pos.x, 0.95, -5.9))
	for lx: float in [-1.15, 1.15]:
		Mat.mesh(self, Mat.box(Vector3(0.14, 0.95, 0.9)), metal, Vector3(bench_pos.x + lx, 0.47, -5.9))
	_col(Vector3(bench_pos.x, 0.5, -5.9), Vector3(2.6, 1.0, 1.0))
	Mat.mesh(self, Mat.box(Vector3(0.7, 0.3, 0.35)), Mat.std(Color(0.2, 0.22, 0.27), 0.4, 0.9), Vector3(bench_pos.x - 0.6, 1.2, -5.9))
	var core := Mat.glow(Color(0.5, 0.3, 1.0), Color(0.7, 0.4, 1.0), 3.0)
	Mat.mesh(self, Mat.sphere(0.2, 12, 8), core, Vector3(bench_pos.x + 0.5, 1.28, -5.9))
	Mat.mesh(self, Mat.torus(0.28, 0.34, 16), brass, Vector3(bench_pos.x + 0.5, 1.28, -5.9), Vector3(90, 0, 0))
	Mat.mesh(self, Mat.box(Vector3(2.4, 1.2, 0.08)), Mat.glow(Color(0.05, 0.15, 0.2), Color(0.1, 0.6, 0.8), 0.9), Vector3(bench_pos.x, 2.2, -6.75))
	var bl := OmniLight3D.new()
	bl.light_color = Color(0.7, 0.4, 1.0)
	bl.light_energy = 1.5
	bl.omni_range = 5.0
	bl.position = Vector3(bench_pos.x + 0.5, 1.9, -5.0)
	add_child(bl)

	# Training ring
	Mat.mesh(self, Mat.cyl(2.4, 2.4, 0.04, 28), Mat.std(Color(0.12, 0.12, 0.17), 0.6), train_pos + Vector3(0, 0.02, 0))
	Mat.mesh(self, Mat.torus(2.2, 2.4, 28), Mat.glow(Color(0.35, 0.2, 0.06), Color(1.0, 0.6, 0.15), 0.7), train_pos + Vector3(0, 0.06, 0))
	var tl := OmniLight3D.new()
	tl.light_color = Color(1.0, 0.7, 0.4)
	tl.light_energy = 1.8
	tl.omni_range = 7.5
	tl.position = train_pos + Vector3(0, 3.0, 0)
	add_child(tl)

	# Ceiling lamps
	for lp: Vector3 in [Vector3(-3.5, 3.4, 0.0), Vector3(1.5, 3.4, -5.0)]:
		Mat.mesh(self, Mat.cyl(0.02, 0.02, 0.4, 6), metal, lp + Vector3(0, 0.2, 0))
		Mat.mesh(self, Mat.sphere(0.18, 10, 6), warm, lp)
		var ol := OmniLight3D.new()
		ol.light_color = Color(1.0, 0.72, 0.45)
		ol.light_energy = 2.0
		ol.omni_range = 8.0
		ol.position = lp - Vector3(0, 0.4, 0)
		add_child(ol)

	# Ryder's computer: a scrap-built terminal against the north wall
	var c := computer_pos
	var desk := Mat.wood_free(Color(0.26, 0.18, 0.14))
	Mat.mesh(self, Mat.box(Vector3(2.0, 0.08, 0.9)), desk, c + Vector3(0, 0.9, 0))
	for lx: float in [-0.9, 0.9]:
		Mat.mesh(self, Mat.box(Vector3(0.08, 0.9, 0.8)), desk, c + Vector3(lx, 0.45, 0))
	_col(c + Vector3(0, 0.5, 0), Vector3(2.0, 1.0, 0.9))
	var case_m := Mat.std(Color(0.2, 0.22, 0.27), 0.4, 0.8)
	Mat.mesh(self, Mat.box(Vector3(1.2, 0.8, 0.16)), case_m, c + Vector3(0, 1.45, -0.28), Vector3(-8, 0, 0))
	Mat.mesh(self, Mat.box(Vector3(1.04, 0.64, 0.02)), Mat.glow(Color(0.05, 0.3, 0.3), Color(0.25, 1.0, 0.9), 1.4), c + Vector3(0, 1.45, -0.19), Vector3(-8, 0, 0))
	for sx: float in [-0.95, 0.95]:
		Mat.mesh(self, Mat.box(Vector3(0.4, 0.5, 0.12)), case_m, c + Vector3(sx, 1.3, -0.3), Vector3(-5, -sx * 20.0, 0))
		Mat.mesh(self, Mat.box(Vector3(0.32, 0.4, 0.02)), Mat.glow(Color(0.3, 0.2, 0.05), Color(1.0, 0.65, 0.2), 1.0), c + Vector3(sx, 1.3, -0.23), Vector3(-5, -sx * 20.0, 0))
	Mat.mesh(self, Mat.box(Vector3(0.8, 0.04, 0.28)), Mat.std(Color(0.12, 0.12, 0.15), 0.6), c + Vector3(0, 0.96, 0.15))
	Mat.mesh(self, Mat.cyl(0.03, 0.03, 1.2, 6), case_m, c + Vector3(0.75, 1.9, -0.32), Vector3(0, 0, 20))
	# the symbol from the locket, only ever on screen in the kid's memory
	symbol_screen = MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(0.5, 0.5)
	symbol_screen.mesh = sq
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = load("res://textures/locket_symbol.png")
	sm.albedo_color = Color(0.55, 1.6, 1.5)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	symbol_screen.material_override = sm
	symbol_screen.position = c + Vector3(0, 1.45, -0.172)
	symbol_screen.rotation_degrees = Vector3(-8, 0, 0)
	symbol_screen.visible = false
	add_child(symbol_screen)
	var cl := OmniLight3D.new()
	cl.light_color = Color(0.3, 1.0, 0.9)
	cl.light_energy = 1.6
	cl.omni_range = 4.0
	cl.position = c + Vector3(0, 1.6, 0.6)
	add_child(cl)

	# Ryder (for the tour)
	ryder = RyderArt.build(self)
	ryder.position = ryder_pos
	ryder.rotation.y = PI * 0.5
	ryder.visible = false

	# Capsules to grab
	Prop.make(self, "can", Vector3(-7.6, 1.1, -2.9), Color(0.5, 0.9, 1.0), true)
	Prop.make(self, "can", Vector3(-7.6, 1.1, -2.4), Color(0.7, 0.4, 1.0), true)
	Prop.make(self, "can", Vector3(-7.6, 1.1, -1.9), Color(1.0, 0.6, 0.25), true)


## A Grub you brought home moves into the pen.
func add_guest(body: Color, glow: Color) -> void:
	var g := GrubModel.build(self, body, glow, false, 1.6)
	g.scale = Vector3.ONE * 0.95
	var p := Vector3(_rng.randf_range(PEN_MIN.x + 0.5, PEN_MAX.x - 0.5), 0.08, _rng.randf_range(PEN_MIN.y + 0.5, PEN_MAX.y - 0.5))
	g.position = p
	var entry := {"node": g, "target": p, "wait": 0.5, "speed": 0.55}
	_grubs.append(entry)
	_guests.append(entry)


## Empties the pen (New Game): every guest Grub leaves.
## The Grubs that live in the lab from the start stay.
func clear_guests() -> void:
	for g: Dictionary in _guests:
		var n: Variant = g.get("node")
		if n is Node and is_instance_valid(n):
			(n as Node).queue_free()
		_grubs.erase(g)
	_guests.clear()


func _process(dt: float) -> void:
	for g: Dictionary in _grubs:
		var n: Node3D = g.node
		g.wait = float(g.wait) - dt
		var to: Vector3 = (g.target as Vector3) - n.position
		to.y = 0.0
		var rig := n as GuppyRig
		if to.length() < 0.08 or float(g.wait) > 0.0:
			if to.length() < 0.08 and float(g.wait) <= 0.0:
				g.wait = _rng.randf_range(1.0, 3.5)
				g.target = Vector3(_rng.randf_range(PEN_MIN.x + 0.5, PEN_MAX.x - 0.5), 0.08,
						_rng.randf_range(PEN_MIN.y + 0.5, PEN_MAX.y - 0.5))
				if rig:
					rig.play("look" if _rng.randf() < 0.5 else "idle")
			continue
		var d := to.normalized()
		n.position += d * float(g.speed) * dt
		if rig:
			rig.play("walk")
			n.position.y = 0.0
		else:
			n.position.y = 0.08 + absf(sin(Time.get_ticks_msec() * 0.008 + n.get_instance_id())) * 0.025
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(dt * 6.0, 1.0))


func _wall(c: Vector3, s: Vector3, m: Material) -> void:
	Mat.mesh(self, Mat.box(s), m, c)
	_col(c, s)


func _col(c: Vector3, s: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = s
	cs.shape = b
	cs.position = c
	_static.add_child(cs)
