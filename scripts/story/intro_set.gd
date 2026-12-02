class_name IntroSet
extends Node3D
## The opening scene: a night path at the mouth of the old mine tunnel.
## Built far from the woods so the cutscene camera can own it.
## Faces: kid camera looks toward -Z. Parents stand ahead of him.

var mom: Node3D
var dad: Node3D
var ryder: Node3D
var ryder_light: OmniLight3D
var guppy: Node3D
var lantern_light: OmniLight3D
var _rng := RandomNumberGenerator.new()


func build() -> void:
	_rng.seed = 11
	var dirt := Mat.std(Color(0.12, 0.1, 0.14), 0.95)
	var moss := Mat.std(Color(0.06, 0.16, 0.14), 0.95)
	var rock := Mat.std(Color(0.055, 0.055, 0.1), 0.95)

	# Ground with a worn path
	var ground := StaticBody3D.new()
	add_child(ground)
	Mat.mesh(self, Mat.box(Vector3(60, 0.4, 60)), moss, Vector3(0, -0.2, 0))
	Mat.mesh(self, Mat.box(Vector3(3.2, 0.42, 40)), dirt, Vector3(0, -0.19, 0))

	# Rock wall with the tunnel mouth behind the parents
	for k in 9:
		var x := -16.0 + k * 4.0
		var h := _rng.randf_range(7.0, 11.0)
		Mat.mesh(self, Mat.box(Vector3(4.6, h, 5.0)), rock, Vector3(x, h * 0.5, -16.0 + _rng.randf_range(-1, 1)),
				Vector3(0, _rng.randf_range(-8, 8), _rng.randf_range(-3, 3)))
	var hole := StandardMaterial3D.new()
	hole.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hole.albedo_color = Color(0, 0, 0.01)
	Mat.mesh(self, Mat.cyl(2.3, 2.3, 0.4, 24), hole, Vector3(0, 2.3, -13.4), Vector3(90, 0, 0))
	var beam := Mat.std(Color(0.22, 0.15, 0.11), 0.9)
	Mat.mesh(self, Mat.box(Vector3(0.45, 4.6, 0.45)), beam, Vector3(-2.4, 2.3, -13.0))
	Mat.mesh(self, Mat.box(Vector3(0.45, 4.6, 0.45)), beam, Vector3(2.4, 2.3, -13.0))
	Mat.mesh(self, Mat.box(Vector3(5.3, 0.5, 0.5)), beam, Vector3(0, 4.7, -13.0))
	var glow := Mat.glow(Color(0.2, 0.9, 1.0), Color(0.2, 0.9, 1.0), 2.5)
	Mat.mesh(self, Mat.sphere(0.14, 8, 4), glow, Vector3(0, 5.15, -12.8))

	# Glow mushrooms scattered around
	for i in 22:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(4.0, 20.0)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r - 4.0)
		if absf(p.x) < 2.2 and p.z > -12.0:
			continue
		var col := Color(0.25, 0.55, 1.0) if i % 3 else Color(0.7, 0.3, 1.0)
		var s := _rng.randf_range(0.25, 0.7)
		Mat.mesh(self, Mat.cyl(0.05 * s * 3, 0.07 * s * 3, 0.5 * s * 2, 8), Mat.std(Color(0.7, 0.7, 0.75)), p + Vector3(0, 0.25 * s * 2, 0))
		Mat.mesh(self, Mat.sphere(0.3 * s * 2, 10, 5), Mat.glow(col * 0.5, col, 2.2), p + Vector3(0, 0.5 * s * 2, 0), Vector3.ZERO, Vector3(1, 0.55, 1))
		if i % 4 == 0:
			var l := OmniLight3D.new()
			l.light_color = col
			l.light_energy = 0.9
			l.omni_range = 4.5
			l.position = p + Vector3(0, 0.7, 0)
			add_child(l)

	# Parents' lantern, set on the ground by the kid
	var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
	var warm := Mat.glow(Color(1.0, 0.75, 0.4), Color(1.0, 0.65, 0.3), 3.0)
	Mat.mesh(self, Mat.cyl(0.11, 0.13, 0.04, 10), brass, Vector3(0.55, 0.02, 2.2))
	Mat.mesh(self, Mat.cyl(0.08, 0.08, 0.22, 10), warm, Vector3(0.55, 0.15, 2.2))
	Mat.mesh(self, Mat.cyl(0.02, 0.1, 0.06, 10), brass, Vector3(0.55, 0.29, 2.2))
	lantern_light = OmniLight3D.new()
	lantern_light.light_color = Color(1.0, 0.68, 0.36)
	lantern_light.light_energy = 3.2
	lantern_light.omni_range = 9.0
	lantern_light.shadow_enabled = true
	lantern_light.position = Vector3(0.55, 0.6, 2.0)
	add_child(lantern_light)

	# Guppy, left with the kid
	guppy = GuppyArt.build(self)
	guppy.position = Vector3(-0.15, 0, 2.55)
	guppy.rotation.y = PI
	guppy.scale = Vector3.ONE * 0.8

	# Faint moonlight rim from behind the tunnel so parents read as shapes
	var back := OmniLight3D.new()
	back.light_color = Color(0.4, 0.5, 1.0)
	back.light_energy = 1.6
	back.omni_range = 12.0
	back.position = Vector3(0, 4.0, -7.0)
	add_child(back)

	mom = _person(Color(0.4, 0.13, 0.2), Color(0.62, 0.42, 0.3), Color(0.12, 0.06, 0.05), 1.68, true)
	mom.position = Vector3(-0.7, 0, 0.2)
	dad = _person(Color(0.18, 0.28, 0.42), Color(0.7, 0.5, 0.36), Color(0.08, 0.06, 0.05), 1.82, false)
	dad.position = Vector3(0.8, 0, 0.0)

	# Ryder shows up later with his own lantern
	ryder = RyderArt.build(self)
	ryder.position = Vector3(14.0, 0, 3.0)
	ryder.rotation.y = -PI * 0.5
	ryder.visible = false
	ryder_light = OmniLight3D.new()
	ryder_light.light_color = Color(1.0, 0.7, 0.4)
	ryder_light.light_energy = 1.5
	ryder_light.omni_range = 8.0
	ryder_light.position = Vector3(0.55, 0.85, -0.35)
	ryder_light.visible = false
	ryder.add_child(ryder_light)
	Mat.mesh(ryder_light, Mat.sphere(0.12, 8, 4), warm)


## A simple standing person; faces +Z (toward the kid camera).
func _person(coat: Color, skin: Color, hair: Color, h: float, long_coat: bool) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var coat_m := Mat.std(coat, 0.85)
	var pants_m := Mat.std(Color(0.1, 0.1, 0.14), 0.9)
	var skin_m := Mat.std(skin, 0.7)
	var hair_m := Mat.std(hair, 0.9)
	var leg := h * 0.46
	for sx: float in [-0.11, 0.11]:
		Mat.mesh(root, Mat.cyl(0.075, 0.06, leg, 8), pants_m, Vector3(sx, leg * 0.5, 0))
	var torso_h := h * 0.34
	Mat.mesh(root, Mat.cyl(0.19, 0.23, torso_h, 10), coat_m, Vector3(0, leg + torso_h * 0.5, 0))
	if long_coat:
		Mat.mesh(root, Mat.cyl(0.23, 0.34, leg * 0.7, 10), coat_m, Vector3(0, leg * 0.75, 0))
	for sx: float in [-0.27, 0.27]:
		Mat.mesh(root, Mat.cyl(0.055, 0.05, torso_h * 0.95, 8), coat_m, Vector3(sx, leg + torso_h * 0.5, 0), Vector3(0, 0, -sx * 20.0))
		Mat.mesh(root, Mat.sphere(0.055, 8, 5), skin_m, Vector3(sx * 1.15, leg + torso_h * 0.04, 0))
	var head_y := leg + torso_h + 0.17
	Mat.mesh(root, Mat.cyl(0.05, 0.06, 0.1, 8), skin_m, Vector3(0, head_y - 0.15, 0))
	Mat.mesh(root, Mat.sphere(0.15, 14, 9), skin_m, Vector3(0, head_y, 0), Vector3.ZERO, Vector3(0.92, 1.08, 1.0))
	Mat.mesh(root, Mat.sphere(0.16, 12, 7), hair_m, Vector3(0, head_y + 0.045, -0.025), Vector3.ZERO, Vector3(0.98, 0.85, 1.0))
	if long_coat:
		Mat.mesh(root, Mat.box(Vector3(0.28, 0.5, 0.1)), hair_m, Vector3(0, head_y - 0.15, -0.1))
	else:
		Mat.mesh(root, Mat.box(Vector3(0.34, 0.45, 0.2)), Mat.std(Color(0.3, 0.2, 0.12), 0.9), Vector3(0, leg + torso_h * 0.5, -0.24))
	var eye := Mat.std(Color(0.05, 0.04, 0.05))
	for sx: float in [-0.055, 0.055]:
		Mat.mesh(root, Mat.sphere(0.018, 6, 4), eye, Vector3(sx, head_y + 0.015, 0.14))
	return root
