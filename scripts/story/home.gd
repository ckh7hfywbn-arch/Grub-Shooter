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
var _static: StaticBody3D
var _loot_glow: MeshInstance3D


func build() -> void:
	_static = StaticBody3D.new()
	_static.collision_layer = 1
	add_child(_static)

	var plank := Mat.std(Color(0.2, 0.13, 0.12), 0.85)
	var plank_hi := Mat.std(Color(0.27, 0.18, 0.15), 0.85)
	var floor_m := Mat.std(Color(0.16, 0.1, 0.1), 0.8)
	var beam := Mat.std(Color(0.12, 0.08, 0.09), 0.9)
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
	_wall(Vector3(-2.45, CEIL * 0.5, -5.5), Vector3(10.1, CEIL, 0.3), plank)
	_wall(Vector3(5.55, CEIL * 0.5, -5.5), Vector3(3.9, CEIL, 0.3), plank)
	Mat.mesh(self, Mat.box(Vector3(1.6, 0.9, 0.3)), plank, Vector3(2.6, CEIL - 0.45, -5.5))
	# Door frame and glow in the doorway so the exit reads from inside
	Mat.mesh(self, Mat.box(Vector3(0.15, 2.4, 0.35)), brass, Vector3(1.78, 1.2, -5.45))
	Mat.mesh(self, Mat.box(Vector3(0.15, 2.4, 0.35)), brass, Vector3(3.42, 1.2, -5.45))
	Mat.mesh(self, Mat.box(Vector3(1.8, 0.15, 0.35)), brass, Vector3(2.6, 2.42, -5.45))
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

	# ---- Bedroom
	var rug := Mat.std(Color(0.38, 0.14, 0.4), 0.95)
	Mat.mesh(self, Mat.cyl(1.7, 1.7, 0.03, 24), rug, Vector3(-4.6, 0.02, 0.6))
	Mat.mesh(self, Mat.cyl(1.2, 1.2, 0.035, 24), Mat.std(Color(0.15, 0.45, 0.45), 0.95), Vector3(-4.6, 0.025, 0.6))
	# Bed
	var frame := Mat.std(Color(0.22, 0.14, 0.1), 0.85)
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
	bl.light_energy = 1.6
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
	for i in 4:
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
	var guppy := GuppyArt.build(self)
	guppy.position = station_pos + Vector3(-0.15, 0.82, 0.0)
	guppy.rotation.y = PI * 0.6
	guppy.scale = Vector3.ONE * 0.9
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
