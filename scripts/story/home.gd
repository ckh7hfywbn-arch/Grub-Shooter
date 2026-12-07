class_name Home
extends Node3D
## Ryder's cabin inside: your bedroom on the west side, the main room
## (kitchen, workbench, loot chest, Grub station) on the east.
## Built far from the woods. Door on the north wall leads outside.

const FLOOR_Y := 0.0
const CEIL := 3.3

var bed_pos := Vector3(-5.4, 0, 3.0)
var wardrobe_pos := Vector3(-6.3, 0, -2.2)
var chest_pos := Vector3(5.8, 0, -3.2)
var station_pos := Vector3(6.1, 0, 2.6)
var door_pos := Vector3(2.6, 0, -4.4)
var ryder_pos := Vector3(2.4, 0, 1.2)
var ryder: Node3D
var rack_pos := Vector3(5.6, 1.55, -5.3)
var rack_blaster: Node3D
var hatch_pos := Vector3(0.6, 0, -2.2)
var _static: StaticBody3D
var _loot_glow: MeshInstance3D


func build() -> void:
	_static = StaticBody3D.new()
	_static.collision_layer = 1
	add_child(_static)

	var plank := Mat.wood_free(Color(0.24, 0.15, 0.13), 0.85)
	var plank_hi := Mat.wood_free(Color(0.32, 0.21, 0.17), 0.85)
	var floor_m := Mat.wood_free(Color(0.2, 0.12, 0.11), 0.8)
	var beam := Mat.wood_free(Color(0.14, 0.09, 0.1), 0.9)
	var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
	var warm := Mat.glow(Color(1.0, 0.75, 0.45), Color(1.0, 0.65, 0.3), 3.0)

	# Floor and ceiling
	Mat.mesh(self, Mat.box(Vector3(15, 0.3, 11)), floor_m, Vector3(0, -0.15, 0))
	_col(Vector3(0, -0.5, 0), Vector3(15, 1.0, 11))
	Mat.mesh(self, Mat.box(Vector3(15, 0.3, 11)), plank, Vector3(0, CEIL + 0.15, 0))
	_col(Vector3(0, CEIL + 0.5, 0), Vector3(15, 1.0, 11))
	for bx in 7:
		Mat.mesh(self, Mat.box(Vector3(0.25, 0.3, 11)), beam, Vector3(-6.0 + bx * 2.0, CEIL - 0.1, 0))

	# Outer walls (7.5 in x, 5.5 in z each way)
	_wall(Vector3(0, CEIL * 0.5, 5.5), Vector3(15, CEIL, 0.3), plank)
	_wall(Vector3(-7.5, CEIL * 0.5, 0), Vector3(0.3, CEIL, 11), plank)
	_wall(Vector3(7.5, CEIL * 0.5, 0), Vector3(0.3, CEIL, 11), plank)
	# North wall with a door gap around x = 2.6
	# (the gap matches the brass frame, 1.78 .. 3.42)
	_wall(Vector3(-2.86, CEIL * 0.5, -5.5), Vector3(9.28, CEIL, 0.3), plank)
	_wall(Vector3(5.46, CEIL * 0.5, -5.5), Vector3(4.08, CEIL, 0.3), plank)
	Mat.mesh(self, Mat.box(Vector3(1.6, 0.9, 0.3)), plank, Vector3(2.6, CEIL - 0.45, -5.5))
	# Door frame and glow in the doorway so the exit reads from inside
	Mat.mesh(self, Mat.box(Vector3(0.15, 2.4, 0.35)), brass, Vector3(1.78, 1.2, -5.45))
	Mat.mesh(self, Mat.box(Vector3(0.15, 2.4, 0.35)), brass, Vector3(3.42, 1.2, -5.45))
	Mat.mesh(self, Mat.box(Vector3(1.8, 0.15, 0.35)), brass, Vector3(2.6, 2.42, -5.45))
	# a real wooden door fills the doorway (the gap used to show empty sky)
	PropArt.place(self, "door", Vector3(2.6, 0.0, -5.5))
	_col(Vector3(2.6, 1.2, -5.5), Vector3(1.64, 2.4, 0.2))
	var dl := OmniLight3D.new()
	dl.light_color = Color(0.4, 0.6, 1.0)
	dl.light_energy = 1.1
	dl.omni_range = 5.0
	dl.position = Vector3(2.6, 1.6, -4.7)
	add_child(dl)

	# Wall between bedroom and main room (doorway at z -0.9 .. 0.9)
	var wx := -2.6
	_wall(Vector3(wx, CEIL * 0.5, -3.2), Vector3(0.25, CEIL, 4.6), plank)
	_wall(Vector3(wx, CEIL * 0.5, 3.2), Vector3(0.25, CEIL, 4.6), plank)
	Mat.mesh(self, Mat.box(Vector3(0.25, 0.9, 1.9)), plank, Vector3(wx, CEIL - 0.45, 0))
	_height_marks(Vector3(wx - 0.13, 0, 1.12))

	# ---- Bedroom
	var rug := Mat.std(Color(0.38, 0.14, 0.4), 0.95)
	Mat.mesh(self, Mat.cyl(1.7, 1.7, 0.03, 24), rug, Vector3(-4.6, 0.02, 0.6))
	Mat.mesh(self, Mat.cyl(1.2, 1.2, 0.035, 24), Mat.std(Color(0.15, 0.45, 0.45), 0.95), Vector3(-4.6, 0.025, 0.6))
	# Bed
	var frame := Mat.std(Color(0.22, 0.14, 0.1), 0.85)
	if PropArt.place(self, "bed", bed_pos) == null:
		Mat.mesh(self, Mat.box(Vector3(2.3, 0.4, 1.5)), frame, bed_pos + Vector3(0, 0.2, 0))
		Mat.mesh(self, Mat.box(Vector3(2.2, 0.22, 1.4)), Mat.std(Color(0.3, 0.2, 0.5), 0.95), bed_pos + Vector3(0, 0.5, 0))
		Mat.mesh(self, Mat.box(Vector3(0.6, 0.15, 1.1)), Mat.std(Color(0.85, 0.82, 0.9), 0.95), bed_pos + Vector3(-0.8, 0.68, 0))
		Mat.mesh(self, Mat.box(Vector3(0.15, 1.1, 1.5)), frame, bed_pos + Vector3(-1.2, 0.55, 0))
	_col(bed_pos + Vector3(0, 0.3, 0), Vector3(2.3, 0.6, 1.5))
	# Window with night glow
	var win := Mat.glow(Color(0.15, 0.3, 0.7), Color(0.25, 0.45, 1.0), 1.6)
	Mat.mesh(self, Mat.box(Vector3(0.12, 1.1, 1.5)), win, Vector3(-7.38, 1.9, 0.2))
	Mat.mesh(self, Mat.box(Vector3(0.14, 1.2, 0.1)), beam, Vector3(-7.36, 1.9, 0.2))
	Mat.mesh(self, Mat.box(Vector3(0.14, 0.1, 1.6)), beam, Vector3(-7.36, 1.9, 0.2))
	var wl := OmniLight3D.new()
	wl.light_color = Color(0.4, 0.55, 1.0)
	wl.light_energy = 1.2
	wl.omni_range = 6.0
	wl.position = Vector3(-6.2, 1.8, 0.2)
	add_child(wl)
	var bl := OmniLight3D.new()
	bl.light_color = Color(1.0, 0.72, 0.5)
	bl.light_energy = 2.4
	bl.omni_range = 7.0
	bl.position = Vector3(-4.6, 2.7, 0.6)
	add_child(bl)
	# Desk and lamp
	Mat.mesh(self, Mat.box(Vector3(1.8, 0.1, 0.8)), frame, Vector3(-4.2, 0.85, -4.9))
	for lx: float in [-0.8, 0.8]:
		Mat.mesh(self, Mat.box(Vector3(0.1, 0.85, 0.7)), frame, Vector3(-4.2 + lx, 0.42, -4.9))
	_col(Vector3(-4.2, 0.45, -4.9), Vector3(1.8, 0.9, 0.8))
	Mat.mesh(self, Mat.cyl(0.02, 0.02, 0.4, 6), brass, Vector3(-4.7, 1.1, -4.9))
	Mat.mesh(self, Mat.sphere(0.12, 10, 6), warm, Vector3(-4.7, 1.35, -4.85))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.4)
	lamp.light_energy = 2.2
	lamp.omni_range = 5.5
	lamp.position = Vector3(-4.6, 1.5, -4.4)
	add_child(lamp)
	# Wall art: hand-drawn Grub sketches (little colored cards)
	var sketch_cols := [Color(0.7, 0.3, 1.0), Color(1.0, 0.55, 0.2), Color(0.3, 0.8, 0.5), Color(0.3, 0.7, 1.0)]
	for i in (0 if PropArt.place(self, "sketches", Vector3(-4.55, 2.0, -5.3)) else 4):
		Mat.mesh(self, Mat.box(Vector3(0.5, 0.65, 0.03)), Mat.glow(sketch_cols[i] * 0.55, sketch_cols[i], 0.6),
				Vector3(-5.6 + i * 0.7, 2.0, -5.32), Vector3(0, 0, (i - 1.5) * 4.0))
	# Wardrobe
	Mat.mesh(self, Mat.box(Vector3(0.7, 2.2, 1.6)), frame, wardrobe_pos + Vector3(0, 1.1, 0))
	Mat.mesh(self, Mat.box(Vector3(0.04, 2.0, 0.7)), plank_hi, wardrobe_pos + Vector3(0.36, 1.1, -0.38))
	Mat.mesh(self, Mat.box(Vector3(0.04, 2.0, 0.7)), plank_hi, wardrobe_pos + Vector3(0.36, 1.1, 0.38))
	Mat.mesh(self, Mat.sphere(0.04, 6, 4), brass, wardrobe_pos + Vector3(0.4, 1.1, -0.06))
	Mat.mesh(self, Mat.sphere(0.04, 6, 4), brass, wardrobe_pos + Vector3(0.4, 1.1, 0.06))
	_col(wardrobe_pos + Vector3(0, 1.1, 0), Vector3(0.7, 2.2, 1.6))

	# ---- Main room
	# Kitchen counter along the east wall, stove with chimney glow
	var counter := Mat.std(Color(0.24, 0.17, 0.14), 0.8)
	Mat.mesh(self, Mat.box(Vector3(0.9, 0.95, 4.0)), counter, Vector3(7.0, 0.48, -0.2))
	_col(Vector3(7.0, 0.48, -0.2), Vector3(0.9, 0.95, 4.0))
	Mat.mesh(self, Mat.cyl(0.3, 0.3, 0.3, 12), Mat.std(Color(0.2, 0.22, 0.26), 0.4, 0.8), Vector3(7.0, 1.1, 0.6))
	Mat.mesh(self, Mat.cyl(0.26, 0.26, 0.02, 12), Mat.glow(Color(0.3, 0.1, 0.05), Color(1.0, 0.4, 0.1), 2.0), Vector3(7.0, 1.26, 0.6))
	# Table and stools
	var table := Mat.std(Color(0.28, 0.19, 0.14), 0.8)
	Mat.mesh(self, Mat.cyl(0.9, 0.9, 0.08, 16), table, Vector3(-0.1, 0.8, 2.7))
	Mat.mesh(self, Mat.cyl(0.1, 0.12, 0.8, 8), table, Vector3(-0.1, 0.4, 2.7))
	_col(Vector3(-0.1, 0.5, 2.7), Vector3(1.8, 1.0, 1.8))
	for a in 3:
		var ang := a * TAU / 3.0 + 0.5
		Mat.mesh(self, Mat.cyl(0.22, 0.2, 0.5, 8), plank_hi, Vector3(-0.1 + cos(ang) * 1.3, 0.25, 2.7 + sin(ang) * 1.3))
	Mat.mesh(self, Mat.cyl(0.15, 0.15, 0.16, 10), warm, Vector3(-0.1, 0.92, 2.7))
	# Workbench with tools
	var bench := Mat.std(Color(0.18, 0.13, 0.12), 0.85)
	Mat.mesh(self, Mat.box(Vector3(3.2, 0.1, 0.9)), bench, Vector3(-0.2, 0.95, -5.0))
	for lx: float in [-1.4, 1.4]:
		Mat.mesh(self, Mat.box(Vector3(0.12, 0.95, 0.8)), bench, Vector3(-0.2 + lx, 0.47, -5.0))
	_col(Vector3(-0.2, 0.5, -5.0), Vector3(3.2, 1.0, 0.9))
	var steel := Mat.std(Color(0.45, 0.48, 0.55), 0.35, 0.85)
	Mat.mesh(self, Mat.box(Vector3(0.5, 0.06, 0.12)), steel, Vector3(-1.0, 1.03, -5.0), Vector3(0, 25, 0))
	Mat.mesh(self, Mat.cyl(0.1, 0.1, 0.18, 8), steel, Vector3(0.4, 1.09, -4.9))
	Mat.mesh(self, Mat.torus(0.12, 0.2, 12), Mat.std(Color(0.7, 0.35, 0.12), 0.6, 0.5), Vector3(0.9, 1.02, -5.0))
	# Pegboard of Grub Grabber junk Ryder has collected
	Mat.mesh(self, Mat.box(Vector3(3.0, 1.0, 0.06)), plank_hi, Vector3(-0.2, 2.0, -5.3))
	for i in 5:
		Mat.mesh(self, Mat.torus(0.1, 0.17, 10), steel, Vector3(-1.2 + i * 0.6, 2.0, -5.25), Vector3(90, 0, 0))
	# Loot chest
	var chest_body := Mat.std(Color(0.2, 0.17, 0.2), 0.5, 0.6)
	Mat.mesh(self, Mat.box(Vector3(1.2, 0.7, 0.8)), chest_body, chest_pos + Vector3(0, 0.35, 0))
	Mat.mesh(self, Mat.box(Vector3(1.24, 0.08, 0.84)), brass, chest_pos + Vector3(0, 0.72, 0))
	Mat.mesh(self, Mat.box(Vector3(0.12, 0.74, 0.84)), brass, chest_pos + Vector3(-0.4, 0.37, 0))
	Mat.mesh(self, Mat.box(Vector3(0.12, 0.74, 0.84)), brass, chest_pos + Vector3(0.4, 0.37, 0))
	_loot_glow = Mat.mesh(self, Mat.sphere(0.2, 10, 6), Mat.glow(Color(1.0, 0.7, 0.2), Color(1.0, 0.6, 0.15), 3.0), chest_pos + Vector3(0, 0.85, 0))
	_loot_glow.visible = false
	_col(chest_pos + Vector3(0, 0.4, 0), Vector3(1.2, 0.8, 0.8))
	# Grub station: a glass tank with a mossy rock and Guppy inside
	var base := Mat.std(Color(0.16, 0.16, 0.2), 0.5, 0.6)
	Mat.mesh(self, Mat.box(Vector3(1.5, 0.8, 1.1)), base, station_pos + Vector3(0, 0.4, 0))
	var glass := Mat.additive(Color(0.5, 0.35, 1.0, 0.14))
	Mat.mesh(self, Mat.box(Vector3(1.4, 0.75, 1.0)), glass, station_pos + Vector3(0, 1.18, 0))
	Mat.mesh(self, Mat.sphere(0.3, 8, 5), Mat.std(Color(0.12, 0.22, 0.2), 0.95), station_pos + Vector3(0.3, 0.9, 0.15), Vector3.ZERO, Vector3(1.3, 0.6, 1))
	# (Guppy rides with you now, so his station stands empty while you're home)
	var sl := OmniLight3D.new()
	sl.light_color = Color(0.7, 0.35, 1.0)
	sl.light_energy = 1.4
	sl.omni_range = 4.0
	sl.position = station_pos + Vector3(0, 1.4, 0)
	add_child(sl)
	_col(station_pos + Vector3(0, 0.7, 0), Vector3(1.5, 1.4, 1.1))
	# Couch
	var couch := Mat.std(Color(0.35, 0.16, 0.2), 0.95)
	Mat.mesh(self, Mat.box(Vector3(2.2, 0.5, 0.9)), couch, Vector3(-0.3, 0.25, 4.9))
	Mat.mesh(self, Mat.box(Vector3(2.2, 0.6, 0.25)), couch, Vector3(-0.3, 0.7, 5.25))
	_col(Vector3(-0.3, 0.4, 4.9), Vector3(2.2, 0.8, 0.9))

	# Cozy main-room lights
	for lp: Vector3 in [Vector3(1.0, 2.7, 0.0), Vector3(4.6, 2.7, 0.8)]:
		Mat.mesh(self, Mat.sphere(0.16, 10, 6), warm, lp)
		var ol := OmniLight3D.new()
		ol.light_color = Color(1.0, 0.7, 0.4)
		ol.light_energy = 2.4
		ol.omni_range = 8.5
		ol.position = lp - Vector3(0, 0.3, 0)
		ol.set_meta("authored_shadow", true)
		add_child(ol)

	_decor()

	# Ryder stands by the workbench
	ryder = RyderArt.build(self)
	ryder.position = ryder_pos
	ryder.rotation.y = PI * 0.15
	_col(ryder_pos + Vector3(0, 0.9, 0), Vector3(0.7, 1.8, 0.7))


func show_loot_glow(on: bool) -> void:
	_loot_glow.visible = on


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


func _decor() -> void:
	var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
	var warm := Mat.glow(Color(1.0, 0.75, 0.45), Color(1.0, 0.65, 0.3), 3.0)
	var wood := Mat.wood_free(Color(0.28, 0.19, 0.15), 0.85)
	var dark := Mat.std(Color(0.07, 0.08, 0.11), 0.5, 0.5)
	var metal := Mat.std(Color(0.22, 0.32, 0.35), 0.35, 0.75)

	# Blaster rack by the door: a wooden board with the old Shooter on it
	Mat.mesh(self, Mat.box(Vector3(1.5, 0.5, 0.08)), wood, rack_pos + Vector3(0, 0, 0.0))
	for sx: float in [-0.5, 0.5]:
		Mat.mesh(self, Mat.box(Vector3(0.06, 0.12, 0.12)), brass, rack_pos + Vector3(sx, -0.12, 0.08))
	rack_blaster = Node3D.new()
	rack_blaster.position = rack_pos + Vector3(0, 0.0, 0.14)
	add_child(rack_blaster)
	var rack_model := BlasterArt.build(rack_blaster)
	if rack_model:
		rack_model.rotation.y = PI * 0.5    # barrel along -X on the rack
	else:
		Mat.mesh(rack_blaster, Mat.box(Vector3(0.46, 0.15, 0.13)), metal, Vector3.ZERO)
		Mat.mesh(rack_blaster, Mat.cyl(0.042, 0.048, 0.32, 12), dark, Vector3(-0.38, 0.01, 0), Vector3(0, 0, 90))
		Mat.mesh(rack_blaster, Mat.box(Vector3(0.14, 0.065, 0.065)), Mat.std(Color(0.5, 0.24, 0.12), 0.7, 0.4), Vector3(0.14, 0.04, 0))
		Mat.mesh(rack_blaster, Mat.box(Vector3(0.09, 0.18, 0.075)), dark, Vector3(0.14, -0.14, 0), Vector3(0, 0, 18))
		Mat.mesh(rack_blaster, Mat.torus(0.04, 0.066, 16), Mat.glow(Color(0.1, 0.8, 0.9), Color(0.1, 0.9, 1.0), 3.0), Vector3(-0.54, 0.01, 0), Vector3(0, 0, 90))
	var rl := OmniLight3D.new()
	rl.light_color = Color(0.3, 0.9, 1.0)
	rl.light_energy = 0.7
	rl.omni_range = 2.5
	rl.position = rack_pos + Vector3(-0.3, 0.1, 0.6)
	add_child(rl)

	# Floor hatch down to the lab
	Mat.mesh(self, Mat.box(Vector3(1.3, 0.05, 1.3)), brass, hatch_pos + Vector3(0, 0.025, 0))
	Mat.mesh(self, Mat.box(Vector3(1.1, 0.07, 1.1)), wood, hatch_pos + Vector3(0, 0.04, 0))
	Mat.mesh(self, Mat.torus(0.12, 0.18, 12), brass, hatch_pos + Vector3(0, 0.09, 0), Vector3(0, 0, 0))
	Mat.mesh(self, Mat.box(Vector3(1.0, 0.01, 0.04)), Mat.glow(Color(0.3, 0.1, 0.5), Color(0.7, 0.35, 1.0), 2.5), hatch_pos + Vector3(0, 0.08, 0.0))

	# Shelves on the bedroom wall with jars, books and a plant
	var jar_cols := [Color(1.0, 0.65, 0.2), Color(0.4, 0.8, 1.0), Color(0.7, 0.35, 1.0), Color(0.4, 1.0, 0.6)]
	var built_shelves := PropArt.place(self, "shelves", Vector3(-7.3, 0.0, 3.9)) != null
	for row in (0 if built_shelves else 2):
		Mat.mesh(self, Mat.box(Vector3(0.3, 0.06, 2.0)), wood, Vector3(-7.3, 1.5 + row * 0.75, 3.9))
		for i in 4:
			var c: Color = jar_cols[(i + row) % 4]
			Mat.mesh(self, Mat.cyl(0.08, 0.08, 0.22, 10), Mat.glow(c * 0.4, c, 1.3), Vector3(-7.3, 1.64 + row * 0.75, 3.1 + i * 0.4))
	for i in (0 if built_shelves else 5):
		Mat.mesh(self, Mat.box(Vector3(0.05, 0.28, 0.2)), Mat.std(jar_cols[i % 4] * 0.5, 0.8), Vector3(-7.3, 2.38, 3.15 + i * 0.07))
	_plant(Vector3(-6.8, 0.0, -4.7))
	_plant(Vector3(6.6, 0.0, 4.6))
	_plant(Vector3(-3.2, 0.0, 4.6))
	# String lights across the main room
	for k in 2:
		var z := -2.0 + k * 4.0
		for i in 13:
			var t := float(i) / 12.0
			var x := -1.5 + t * 8.2
			var y := CEIL - 0.25 - sin(t * PI) * 0.35
			var c: Color = jar_cols[(i + k) % 4]
			Mat.mesh(self, Mat.sphere(0.06, 6, 4), Mat.glow(c * 0.5, c, 3.0), Vector3(x, y, z))
		Mat.mesh(self, Mat.cyl(0.01, 0.01, 8.2, 4), dark, Vector3(2.6, CEIL - 0.42, z), Vector3(0, 0, 90))
	# Curtain and window frame on the bedroom window
	var cur := Mat.std(Color(0.5, 0.15, 0.4), 0.95)
	for sz: float in [-0.65, 1.05]:
		Mat.mesh(self, Mat.box(Vector3(0.06, 1.5, 0.45)), cur, Vector3(-7.32, 1.85, 0.2 + sz))
	# Wall hangings in the main room: a big Grub map and trophy cages
	Mat.mesh(self, Mat.box(Vector3(2.0, 1.2, 0.04)), Mat.std(Color(0.75, 0.65, 0.45), 0.9), Vector3(-1.2, 2.0, 5.3))
	for i in 5:
		var c: Color = jar_cols[i % 4]
		Mat.mesh(self, Mat.sphere(0.07, 6, 4), Mat.glow(c * 0.6, c, 1.5), Vector3(-1.9 + i * 0.35, 1.85 + sin(float(i) * 2.0) * 0.25, 5.27))
	# Hanging pots over the counter
	for i in 3:
		Mat.mesh(self, Mat.cyl(0.14, 0.12, 0.14, 10), Mat.std(Color(0.3, 0.32, 0.38), 0.4, 0.8), Vector3(7.0, 2.1, -1.1 + i * 0.6))
		Mat.mesh(self, Mat.cyl(0.01, 0.01, 0.6, 4), dark, Vector3(7.0, 2.5, -1.1 + i * 0.6))
	# Big round rug in the main room
	Mat.mesh(self, Mat.cyl(2.0, 2.0, 0.03, 28), Mat.std(Color(0.15, 0.3, 0.38), 0.95), Vector3(0.4, 0.02, 1.0))
	Mat.mesh(self, Mat.cyl(1.5, 1.5, 0.035, 28), Mat.std(Color(0.55, 0.22, 0.3), 0.95), Vector3(0.4, 0.025, 1.0))
	Mat.mesh(self, Mat.cyl(0.9, 0.9, 0.04, 28), Mat.std(Color(0.9, 0.7, 0.3), 0.95), Vector3(0.4, 0.03, 1.0))

	# Things you can pick up
	Prop.make(self, "can", Vector3(7.0, 1.2, -1.2), Color(0.35, 0.5, 0.7))
	Prop.make(self, "can", Vector3(7.0, 1.2, -0.4), Color(0.7, 0.35, 0.3))
	Prop.make(self, "book", Vector3(-4.2, 0.95, -4.9), Color(0.6, 0.2, 0.3))
	Prop.make(self, "book", Vector3(-3.9, 0.95, -4.8), Color(0.2, 0.4, 0.55))
	Prop.make(self, "ball", Vector3(-4.0, 0.3, 1.4), Color(0.9, 0.5, 0.15))
	Prop.make(self, "box", Vector3(-0.4, 1.2, -5.0), Color(0.45, 0.3, 0.18))
	Prop.make(self, "jar", Vector3(0.3, 1.1, -5.0), Color(1.0, 0.65, 0.2), true)
	Prop.make(self, "jar", Vector3(-1.3, 1.1, -4.9), Color(0.4, 0.8, 1.0), true)
	Prop.make(self, "box", Vector3(5.0, 0.3, 4.3), Color(0.4, 0.28, 0.2))
	Prop.make(self, "box", Vector3(5.5, 0.3, 4.6), Color(0.5, 0.33, 0.2))


func _plant(p: Vector3) -> void:
	Mat.mesh(self, Mat.cyl(0.26, 0.2, 0.4, 10), Mat.std(Color(0.5, 0.25, 0.18), 0.85), p + Vector3(0, 0.2, 0))
	var leaf := Mat.glow(Color(0.1, 0.4, 0.3), Color(0.2, 0.9, 0.6), 0.5)
	for i in 6:
		var a := TAU * float(i) / 6.0
		Mat.mesh(self, Mat.sphere(0.22, 8, 4), leaf, p + Vector3(cos(a) * 0.2, 0.7 + float(i % 2) * 0.2, sin(a) * 0.2), Vector3(0, 0, 0), Vector3(0.5, 1.6, 0.5))



## Ryder carved the kid's height into the bedroom doorframe every year, 8 to 18.
var marks_pos := Vector3.ZERO


func _height_marks(at: Vector3) -> void:
	marks_pos = at
	var cut := Mat.std(Color(0.1, 0.06, 0.04), 0.95)
	for age in range(8, 19):
		var h := PlayerModel.kid_height(age)
		var fresh := age == 18
		var m := Mat.mesh(self, Mat.box(Vector3(0.012, 0.014, 0.16 if age % 2 == 0 else 0.12)),
				Mat.std(Color(0.55, 0.38, 0.22), 0.9) if fresh else cut, at + Vector3(0, h, 0.0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := Label3D.new()
		l.text = str(age)
		l.font_size = 22
		l.pixel_size = 0.0022
		l.modulate = Color(0.55, 0.38, 0.22) if fresh else Color(0.16, 0.1, 0.06)
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.position = at + Vector3(-0.004, h + 0.002, 0.13)
		l.rotation.y = -PI * 0.5
		add_child(l)
