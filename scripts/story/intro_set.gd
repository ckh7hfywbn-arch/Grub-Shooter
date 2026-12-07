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
var lantern_glow: StandardMaterial3D
var lantern_root: Node3D
var kid: Node3D               # the player at eight
var kid_guppy: GuppyRig       # Guppy riding the kid's shoulder
var kid_light: OmniLight3D    # Guppy's faint purple on the locket
var hunters: Array[Node3D] = []
var beams: Array[SpotLight3D] = []
var beam_cones: Array[MeshInstance3D] = []
var holders: Array[Node3D] = []
var skels: Array = []
var flares: Array[Node3D] = []
var _flare: StandardMaterial3D
var _t := 0.0
var dad_lamp: Node3D
var dad_lamp_light: OmniLight3D
var clip: Node3D              # Ryder's Grub when it flies off as a decoy
var clip_light: OmniLight3D
var ryder_head_light: OmniLight3D
var rock: MeshInstance3D      # cover for the memory at fourteen
const STUMP := Vector3(1.35, 0, 2.95)
const HUNTER_LAYER := 2
const KID := Vector3(0.05, 0, 2.5)
var _rng := RandomNumberGenerator.new()


func build() -> void:
	_rng.seed = 11
	var dirt := Mat.std(Color(0.16, 0.12, 0.16), 0.95)
	var moss := Mat.std(Color(0.06, 0.14, 0.18), 0.95)

	# Ground with a worn path
	var ground := StaticBody3D.new()
	add_child(ground)
	Mat.mesh(self, Mat.box(Vector3(60, 0.4, 60)), moss, Vector3(0, -0.2, 0))
	Mat.mesh(self, Mat.box(Vector3(3.2, 0.42, 40)), dirt, Vector3(0, -0.19, 0))

	# Rock wall with the tunnel mouth behind the parents: piled boulders
	var rock_m := Mat.std(Color(0.12, 0.12, 0.22), 0.9)
	rock_m.rim_enabled = true
	rock_m.rim = 0.5
	for k in 26:
		var x := -18.0 + k * 1.45
		if absf(x) < 3.0:
			continue
		var r := _rng.randf_range(1.6, 3.0)
		for layer in 3:
			Mat.mesh(self, Mat.sphere(1.0, 8, 5), rock_m,
					Vector3(x + _rng.randf_range(-0.5, 0.5), r * 0.6 + layer * r * 1.1, -15.0 - layer * 0.8 + _rng.randf_range(-0.6, 0.6)),
					Vector3(_rng.randf() * 90, _rng.randf() * 90, 0), Vector3(r * 1.2, r, r))
	for x: float in [-2.8, 2.8]:
		for layer in 3:
			Mat.mesh(self, Mat.sphere(1.0, 8, 5), rock_m, Vector3(x * (1.0 + layer * 0.1), 1.2 + layer * 2.1, -14.2), Vector3(0, _rng.randf() * 90, 0), Vector3(1.6, 1.3, 1.6))
	Mat.mesh(self, Mat.sphere(1.0, 10, 6), rock_m, Vector3(0, 7.2, -14.4), Vector3.ZERO, Vector3(4.5, 1.6, 2.0))
	# Tree silhouettes behind the wall and off to the sides
	var leaf := Mat.glow(Color(0.08, 0.1, 0.36), Color(0.2, 0.2, 0.5), 0.2)
	leaf.rim_enabled = true
	leaf.rim = 0.6
	var bark := Mat.std(Color(0.07, 0.07, 0.15), 0.9)
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * _rng.randf_range(7.0, 20.0), 0, _rng.randf_range(-14.0, 6.0))
		var th := _rng.randf_range(7.0, 10.0)
		Mat.mesh(self, Mat.cyl(0.25, 0.42, th, 7), bark, p + Vector3(0, th * 0.5, 0))
		for b in 3:
			Mat.mesh(self, Mat.sphere(1.0, 10, 7), leaf, p + Vector3(_rng.randf_range(-0.3, 0.3), th * (0.72 + b * 0.18), 0), Vector3(0, _rng.randf() * 90, 0), Vector3(2.4, 1.6, 2.4) * (1.0 - b * 0.25))
	# Grass along the path
	var xs: Array[Transform3D] = []
	for i in 2200:
		var p := Vector3(_rng.randf_range(-16, 16), 0, _rng.randf_range(-12, 10))
		if absf(p.x) < 1.8:
			continue
		var sc := _rng.randf_range(0.8, 1.5)
		xs.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * sc), p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var tuft := Look.grass_tuft()
	tuft.surface_set_material(0, Look.grass_mat(Color(0.04, 0.1, 0.16), Color(0.16, 0.55, 0.55), Color(0.45, 1.0, 0.9)))
	mm.mesh = tuft
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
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

	# Parents' lantern, set on an old stump by the kid
	var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
	var warm := Mat.glow(Color(1.0, 0.75, 0.4), Color(1.0, 0.65, 0.3), 3.0)
	lantern_glow = warm.duplicate()
	var bark_s := Mat.std(Color(0.26, 0.17, 0.12), 0.95)
	Mat.mesh(self, Mat.cyl(0.32, 0.4, 0.46, 12), bark_s, STUMP + Vector3(0, 0.23, 0))
	Mat.mesh(self, Mat.cyl(0.3, 0.3, 0.02, 12), Mat.std(Color(0.55, 0.4, 0.26), 0.9), STUMP + Vector3(0, 0.465, 0))
	lantern_root = Node3D.new()
	lantern_root.position = STUMP + Vector3(0.05, 0.47, 0.02)
	add_child(lantern_root)
	Mat.mesh(lantern_root, Mat.cyl(0.11, 0.13, 0.04, 10), brass, Vector3(0, 0.02, 0))
	Mat.mesh(lantern_root, Mat.cyl(0.08, 0.08, 0.22, 10), lantern_glow, Vector3(0, 0.15, 0))
	Mat.mesh(lantern_root, Mat.cyl(0.02, 0.1, 0.06, 10), brass, Vector3(0, 0.29, 0))
	Mat.mesh(lantern_root, Mat.torus(0.05, 0.065), brass, Vector3(0, 0.36, 0), Vector3(90, 0, 0))
	lantern_light = OmniLight3D.new()
	lantern_light.light_color = Color(1.0, 0.68, 0.36)
	lantern_light.light_energy = 3.2
	lantern_light.omni_range = 9.0
	lantern_light.shadow_enabled = true
	lantern_light.position = STUMP + Vector3(0, 0.95, 0.1)
	add_child(lantern_light)

	# Guppy, left with the kid: on his shoulder, and a ground Guppy for when
	# he slides down onto the lantern
	var gr := GuppyRig.make(self, 0.34, "idle", "ground")
	gr.personality = false
	guppy = gr
	guppy.visible = false
	kid = PlayerModel.build_kid(self, 8, "idle", true)
	kid.position = KID
	kid_guppy = PlayerModel.shoulder_guppy(kid)
	Attention.add(kid, 0.85)
	kid_light = OmniLight3D.new()
	kid_light.light_color = Color(0.78, 0.62, 1.0)
	kid_light.light_energy = 0.0
	kid_light.omni_range = 1.4
	add_child(kid_light)

	# Faint moonlight rim from behind the tunnel so parents read as shapes
	var back := OmniLight3D.new()
	back.light_color = Color(0.4, 0.5, 1.0)
	back.light_energy = 1.6
	back.omni_range = 12.0
	back.position = Vector3(0, 4.0, -7.0)
	add_child(back)

	# the rigged, hooded parents (old built-in figures as a fallback)
	mom = ParentModel.make(self, "mom", 1.7)
	if mom == null:
		mom = _person(Color(0.4, 0.13, 0.2), Color(0.62, 0.42, 0.3), Color(0.12, 0.06, 0.05), 1.68, true)
	mom.position = Vector3(-0.7, 0, 0.2)
	dad = ParentModel.make(self, "dad", 1.84)
	if dad == null:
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
	Attention.add(mom, 0.8)
	Attention.add(dad, 0.8)
	if mom is ParentModel:
		(mom as ParentModel).speaker_id = "MOM"
	if dad is ParentModel:
		(dad as ParentModel).speaker_id = "DAD"
	Attention.add(ryder, 0.75)
	# Clip's glow on Ryder's head (lights the walk home)
	ryder_head_light = OmniLight3D.new()
	ryder_head_light.light_color = Color(0.45, 1.0, 0.85)
	ryder_head_light.light_energy = 0.0
	ryder_head_light.omni_range = 5.0
	ryder_head_light.position = Vector3(0, 2.15, 0)
	ryder.add_child(ryder_head_light)

	# Clip as a decoy: a bright little glow flying through the trees
	clip = Node3D.new()
	add_child(clip)
	var cg := Mat.glow(Color(0.5, 1.0, 0.85), Color(0.55, 1.0, 0.85), 4.0)
	Mat.mesh(clip, Mat.sphere(0.07, 10, 6), cg)
	Mat.mesh(clip, Mat.sphere(0.16, 10, 6), Mat.additive(Color(0.25, 0.7, 0.55, 0.35)))
	clip_light = OmniLight3D.new()
	clip_light.light_color = Color(0.5, 1.0, 0.85)
	clip_light.light_energy = 2.4
	clip_light.omni_range = 6.0
	clip.add_child(clip_light)
	clip.visible = false

	# Dad's hand lamp
	if dad is ParentModel:
		var att := (dad as ParentModel).attach("hand.R")
		if att:
			dad_lamp = Node3D.new()
			att.add_child(dad_lamp)
			dad_lamp.position = Vector3(0, 0.12, 0.0)
			Mat.mesh(dad_lamp, Mat.cyl(0.07, 0.08, 0.16, 10), warm, Vector3(0, -0.12, 0))
			Mat.mesh(dad_lamp, Mat.cyl(0.02, 0.08, 0.05, 10), brass, Vector3(0, -0.02, 0))
			Mat.mesh(dad_lamp, Mat.torus(0.03, 0.04), brass, Vector3(0, 0.02, 0), Vector3(90, 0, 0))
			dad_lamp_light = OmniLight3D.new()
			dad_lamp_light.light_color = Color(1.0, 0.7, 0.4)
			dad_lamp_light.light_energy = 0.0
			dad_lamp_light.omni_range = 9.0
			dad_lamp_light.position = Vector3(0, -0.1, 0)
			dad_lamp.add_child(dad_lamp_light)
			dad_lamp.visible = false

	# The hunters: masked, silent, a cold white lamp on every chest
	for i in 4:
		var h := ParentModel.make(self, "hunter", 1.92)
		if h == null:
			break
		h.pose = "search"
		h.ap.seek(i * 0.9, true)
		var sp := SpotLight3D.new()
		sp.light_color = Color(0.85, 0.92, 1.0)
		sp.light_energy = 0.0
		sp.spot_range = 14.0
		sp.spot_angle = 22.0
		sp.spot_attenuation = 0.6
		sp.shadow_enabled = i == 0
		sp.light_cull_mask = 0xFFFFF & ~HUNTER_LAYER   # a torch never lights the hunters themselves
		sp.light_specular = 0.2
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 1.3
		cm.height = 7.5
		cm.radial_segments = 16
		cm.cap_top = false
		cm.cap_bottom = false
		cone.mesh = cm
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		bm.albedo_color = Color(0.62, 0.7, 0.85, 0.0)
		bm.albedo_texture = _fade_tex()
		bm.proximity_fade_enabled = true
		bm.proximity_fade_distance = 1.0
		cone.material_override = bm
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# on the hunter's body at the chest lamp (model faces +Z), aimed ahead and
		# a little down; _process sweeps it side to side
		var holder := Node3D.new()
		h.add_child(holder)
		holder.top_level = true      # placed every frame at the torch in his hand
		holders.append(holder)
		var sks := h.find_children("*", "Skeleton3D", true, false)
		skels.append(sks[0] if not sks.is_empty() else null)
		holder.add_child(sp)
		# the lens glow: a hot core and a soft halo (no textures, so it reads the
		# same on every renderer)
		var fl := Node3D.new()
		fl.position = Vector3(0, 0, 0.02)
		holder.add_child(fl)
		var core := StandardMaterial3D.new()
		core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		core.albedo_color = Color(1.0, 1.0, 0.97)
		Mat.mesh(fl, Mat.sphere(0.045, 10, 6), core).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in 2:
			var halo := Mat.mesh(fl, Mat.sphere(0.1 + k * 0.12, 12, 8), Mat.additive(Color(0.6, 0.68, 0.85, 0.2 - k * 0.1)))
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flares.append(fl)
		cone.position = Vector3(0, 0, -3.75)
		cone.rotation_degrees = Vector3(90, 0, 0)
		holder.add_child(cone)
		for mi in h.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = HUNTER_LAYER
		hunters.append(h)
		beams.append(sp)
		beam_cones.append(cone)
		h.position = Vector3(-26.0 - i * 1.5, 0, -6.0 + i * 2.6)
		h.rotation.y = PI * 0.5

	# a boulder for cover (the memory at fourteen)
	rock = MeshInstance3D.new()
	rock.mesh = RockGen.mesh(5)
	rock.material_override = RockGen.material()
	rock.position = Vector3(5.5, 0.3, 6.5)
	rock.scale = Vector3(1.4, 1.0, 1.2)
	rock.visible = false
	add_child(rock)

	# more trees on the left, where the lights come from
	var leaf2 := Mat.glow(Color(0.08, 0.1, 0.36), Color(0.2, 0.2, 0.5), 0.2)
	var bark2 := Mat.std(Color(0.07, 0.07, 0.15), 0.9)
	for i in 16:
		var p := Vector3(_rng.randf_range(-30.0, -6.0), 0, _rng.randf_range(-12.0, 14.0))
		if p.distance_to(KID) < 5.0:
			continue
		var th := _rng.randf_range(6.0, 10.0)
		Mat.mesh(self, Mat.cyl(0.22, 0.4, th, 7), bark2, p + Vector3(0, th * 0.5, 0))
		Mat.mesh(self, Mat.sphere(1.0, 10, 7), leaf2, p + Vector3(0, th * 0.85, 0), Vector3(0, _rng.randf() * 90, 0), Vector3(2.2, 1.5, 2.2))


func _process(dt: float) -> void:
	_t += dt
	for i in holders.size():
		var sk: Skeleton3D = skels[i]
		var h := hunters[i]
		if sk == null or not h.visible:
			continue
		# the torch points along the forearm, out past the fist
		var fi := sk.find_bone("forearm.R")
		var hi := sk.find_bone("hand.R")
		if fi < 0 or hi < 0:
			continue
		var pf := sk.global_transform * sk.get_bone_global_pose(fi).origin
		var ph := sk.global_transform * sk.get_bone_global_pose(hi).origin
		var dir := (ph - pf).normalized()
		# a hand is never perfectly steady
		dir = (dir + Vector3(sin(_t * 2.3 + i), sin(_t * 1.7 + i * 2.0), cos(_t * 2.9 + i)) * 0.008).normalized()
		var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD
		holders[i].global_transform = Transform3D(Basis.looking_at(dir, up), ph + dir * 0.3)
		beams[i].light_energy = _beam_v * 7.0 * (1.0 + 0.04 * sin(_t * 13.0 + i * 3.0) * sin(_t * 7.0 + i))


## Beam strength for every hunter (0 = off).
var _beam_v := 0.0


func set_beams(v: float) -> void:
	_beam_v = v
	# no visible beam volumes: in clear air you see the lens and what it lights
	for c in beam_cones:
		c.visible = false
	for i in beams.size():
		beams[i].light_energy = 7.0 * v
		(beam_cones[i].material_override as StandardMaterial3D).albedo_color.a = 0.05 * v
		flares[i].visible = v > 0.02
		flares[i].scale = Vector3.ONE * clampf(v, 0.05, 1.0)


## Bright at the lamp, fading out along the beam (CylinderMesh v runs top -> bottom).
func _fade_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.45))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	return gt


func _flare_mat() -> StandardMaterial3D:
	if _flare:
		return _flare
	_flare = StandardMaterial3D.new()
	_flare.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flare.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flare.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flare.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_flare.albedo_texture = load("res://textures/flare.png")
	_flare.albedo_color = Color(0.85, 0.9, 1.0, 0.9)
	return _flare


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
