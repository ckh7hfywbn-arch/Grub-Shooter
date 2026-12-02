extends Node3D
## Dev-only: builds the character designs on a little stage and saves
## screenshots. Run: godot --path . res://dev/char_sheet.tscn -- --out=DIR

var out := "/tmp/chars"
var only := ""
var cam: Camera3D
var turntable: Node3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(out)
	_stage()
	await _run()
	get_tree().quit()


func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.3, 0.42, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.74, 0.95)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.08
	env.adjustment_brightness = 1.0
	env.tonemap_exposure = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Backdrop: soft radial gradient wall + floor disc
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	vec2 d = UV - vec2(0.5, 0.62);
	float g = 1.0 - smoothstep(0.0, 0.6, length(d * vec2(1.0, 1.4)));
	ALBEDO = mix(vec3(0.08, 0.2, 0.3), vec3(0.3, 0.55, 0.62), g) + vec3(0.12, 0.06, 0.0) * g * g;
}
"""
	var bm := ShaderMaterial.new()
	bm.shader = sh
	var wall := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(30, 16)
	wall.mesh = q
	wall.material_override = bm
	wall.position = Vector3(0, 5, 6)
	wall.rotation_degrees = Vector3(0, 180, 0)
	add_child(wall)

	var floor_m := Toon.mat(Color(0.28, 0.36, 0.42), {"outline": 0.0, "rim": 0.0, "grain": 0.0, "grad_amt": 0.0})
	var fl := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 6
	cyl.bottom_radius = 6
	cyl.height = 0.1
	fl.mesh = cyl
	fl.material_override = floor_m
	fl.position.y = -0.05
	add_child(fl)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 2.9
	tor.outer_radius = 3.0
	tor.rings = 64
	ring.mesh = tor
	ring.material_override = Toon.lit(Color(0.45, 0.85, 1.0), 0.8, 0.0)
	ring.scale = Vector3(1, 0.2, 1)
	add_child(ring)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.93, 0.82)
	key.light_energy = 1.45
	key.rotation_degrees = Vector3(-42, 140, 0)
	key.shadow_enabled = OS.get_environment("NOSHADOW") == ""
	key.shadow_bias = 0.08
	key.shadow_normal_bias = 2.5
	key.directional_shadow_max_distance = 12.0
	key.shadow_blur = 1.5
	key.shadow_opacity = 0.75
	add_child(key)
	for s in [[Color(0.45, 0.9, 1.0), Vector3(-2.2, 2.4, 2.2)], [Color(1.0, 0.75, 0.55), Vector3(2.2, 2.6, 2.0)]]:
		var o := OmniLight3D.new()
		o.light_color = s[0]
		o.light_energy = 1.1
		o.omni_range = 6.0
		o.position = s[1]
		add_child(o)

	cam = Camera3D.new()
	cam.fov = 32
	add_child(cam)
	cam.make_current()
	turntable = Node3D.new()
	add_child(turntable)


func _snap(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)


func _look(from: Vector3, at: Vector3, fov: float = 32.0) -> void:
	cam.fov = fov
	cam.position = from
	cam.look_at(at)


func _clear() -> void:
	for c in turntable.get_children():
		c.queue_free()
	turntable.rotation = Vector3.ZERO
	await get_tree().process_frame


## Four views of one model: front, 3/4, side, back
func _turn(name: String, h: float, dist: float) -> void:
	var angles := [["a_front", 180.0], ["b_three", 215.0], ["c_side", 270.0], ["d_back", 0.0]]
	for v in angles:
		turntable.rotation_degrees.y = v[1] - 180.0
		await _snap(name + "_" + v[0])


func _run() -> void:
	if only == "rigged":
		await _rigged("raider", 2.05)
		return
	if only == "panim":
		var clips := ["aim_idle", "aim_run", "sprint", "jump", "fall", "land", "crouch", "crouch_walk", "interact", "shoot", "walk", "run"]
		for c in clips:
			await _clear()
			var m := PlayerModel.build(turntable, "default", true, c)
			var ap := PlayerModel.anim_player(m)
			ap.play(c, 0.0)
			ap.seek(ap.get_animation(c).length * (0.35 if c in ["land", "interact", "shoot", "jump"] else 0.25), true)
			ap.pause()
			turntable.rotation_degrees.y = -90
			_look(Vector3(0, 1.1, -6.2), Vector3(0, 1.0, 0), 26)
			await _snap("pa_%s" % c)
		return
	if only == "wardrobe":
		var w := Wardrobe.new()
		add_child(w)
		w.open(PlayerLook.defaults())
		await get_tree().create_timer(1.2).timeout
		await _snap("wd_0_default")
		var steps := [[1, 3], [2, 2], [3, 2], [6, 3], [7, 3]]
		var n := 1
		for st in steps:
			w._pick_slot(st[0])
			w._step(st[1])
			await get_tree().create_timer(0.9).timeout
			await _snap("wd_%d_%s" % [n, PlayerLook.SLOT_ORDER[st[0]]])
			n += 1
		return
	if only == "pmodel":
		for o in ["default", "ember", "violet"]:
			await _clear()
			var m := PlayerModel.build(turntable, o)
			for a in [0.0, 35.0, 90.0, 180.0]:
				turntable.rotation_degrees.y = a
				_look(Vector3(0, 1.55, -8.4), Vector3(0, 1.35, 0), 22)
				await _snap("pm_%s_%d" % [o, int(a)])
			turntable.rotation_degrees.y = 30
			_look(Vector3(-0.4, 2.25, -2.6), Vector3(0, 2.15, 0), 26)
			await _snap("pm_%s_close" % o)
			turntable.rotation_degrees.y = -20
			_look(Vector3(0.3, 2.3, -2.4), Vector3(-0.2, 2.15, 0), 26)
			await _snap("pm_%s_close2" % o)
		return
	if only == "player":
		await _player_sheet()
		return
	if only == "guppyanim":
		await _guppyanim()
		return
	if only == "guppy2":
		var gf := "/tmp/gconcept/guppy2.glb"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--file="):
				gf = a.substr(7)
		await _guppy2(gf)
		return
	if only == "gconcept":
		var gd := "/tmp/gconcept"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--dir="):
				gd = a.substr(6)
		await _gconcept(gd)
		return
	if only == "ryder":
		await _ryder_sheet()
		return
	if only == "rpres":
		await _rpres()
		return
	if only == "rdesign":
		await _rdesign()
		return
	if only == "rconcept":
		await _rconcept()
		return
	if only == "ab":
		await _clear()
		var old := PlayerArt.build(turntable)
		old.position.x = 0.6
		var m := ModelLoader.load_model("player", 1.78)
		m.position.x = -0.6
		turntable.add_child(m)
		CharMat.apply(m, 2.2, {"Jacket": Color(0.15, 0.15, 0.17)})
		var ap := ModelLoader.find_player(m)
		ap.play("idle")
		ap.seek(0.5, true)
		ap.pause()
		var sp := MeshInstance3D.new()
		sp.mesh = SphereMesh.new()
		sp.material_override = Mat.std(Color(0.74, 0.52, 0.37), 1.0)
		sp.position = Vector3(0, 0.3, 0)
		sp.scale = Vector3.ONE * 0.4
		turntable.add_child(sp)
		_look(Vector3(0, 1.0, -6.0), Vector3(0, 0.9, 0), 26)
		await _snap("ab")
		return
	if only == "" or only == "guppy":
		await _clear()
		var g := GuppyArt.build(turntable, false)
		g.scale = Vector3.ONE * 2.0
		_look(Vector3(0, 0.75, -3.2), Vector3(0, 0.38, 0), 24)
		await _turn("guppy", 0.5, 3.0)
		_look(Vector3(-0.5, 0.65, -1.6), Vector3(0, 0.42, 0), 30)
		turntable.rotation_degrees.y = -30
		await _snap("guppy_e_face")
		await _clear()
		var b := GuppyArt.build(turntable, true)
		b.scale = Vector3.ONE * 2.6
		_look(Vector3(-0.9, 1.0, -3.6), Vector3(0, 0.5, 0), 26)
		turntable.rotation_degrees.y = -30
		await _snap("guppy_f_battle")

	for c in [["player", "PlayerArt"], ["ryder", "RyderArt"], ["raider", "RaiderArt"]]:
		if only != "" and only != c[0]:
			continue
		await _clear()
		var cls = load("res://scripts/art/%s_art.gd" % c[0])
		var m: Node3D = cls.build(turntable)
		_look(Vector3(0, 1.0, -6.4), Vector3(0, 0.98, 0), 22)
		await _turn(c[0], 1.0, 6.0)
		turntable.rotation_degrees.y = -22
		var head := m.find_child("Head", true, false) as Node3D
		var hy := head.global_position.y if head else 1.7
		_look(Vector3(-0.35, hy + 0.1, -1.8), Vector3(0, hy + 0.0, 0), 24)
		await _snap(c[0] + "_e_face")
		turntable.rotation_degrees.y = 0
		_look(Vector3(0, hy + 0.03, -1.3), Vector3(0, hy, 0), 20)
		await _snap(c[0] + "_f_facefront")

	if only == "" or only == "lineup":
		await _clear()
		var spots := [["ryder", -1.5, 165.0], ["player", -0.45, 185.0], ["raider", 1.25, 200.0]]
		for sp in spots:
			var m: Node3D = load("res://scripts/art/%s_art.gd" % sp[0]).build(turntable)
			m.position = Vector3(sp[1], 0, 0)
			m.rotation_degrees.y = sp[2] - 180.0
		var g := GuppyArt.build(turntable, false)
		g.scale = Vector3.ONE * 1.3
		g.position = Vector3(-0.95, 0, -0.7)
		g.rotation_degrees.y = -20
		_look(Vector3(0, 1.1, -7.2), Vector3(0, 0.95, 0), 26)
		await _snap("lineup")

	if only == "chest":
		await _clear()
		PlayerArt.build(turntable)
		turntable.rotation_degrees.y = -20
		_look(Vector3(-0.2, 1.3, -1.6), Vector3(0, 1.22, 0), 30)
		await _snap("chest")

	if only == "shoes":
		await _clear()
		PlayerArt.build(turntable)
		turntable.rotation_degrees.y = -35
		_look(Vector3(-0.3, 0.45, -1.3), Vector3(0, 0.15, 0), 30)
		await _snap("shoes")

	if only == "colorways":
		await _clear()
		var pals := ["ember", "midnight", "forest", "bond"]
		for i in pals.size():
			var m: Node3D = PlayerArt.build(turntable)
			m.position = Vector3(-1.65 + i * 1.1, 0, 0)
			m.rotation_degrees.y = 20
		_look(Vector3(0, 1.05, -7.6), Vector3(0, 0.95, 0), 27)
		await _snap("colorways")
		turntable.rotation_degrees.y = 180
		await _snap("colorways_back")


## Rigged GLB characters: turnaround, each mask variant, and a frame from
## every animation.
func _rigged(name: String, h: float) -> void:
	await _clear()
	var m := ModelLoader.load_model(name, h)
	turntable.add_child(m)
	CharMat.apply(m)
	var ap := ModelLoader.find_player(m)
	ap.play("idle")
	ap.seek(0.0, true)
	ap.pause()
	_look(Vector3(0, 1.05, -6.6), Vector3(0, 1.0, 0), 22)
	await _turn(name + "_rig", 1.0, 6.0)
	turntable.rotation_degrees.y = -25
	for i in 3:
		var mk := CharMat.pick_variant(m, "Mask_", i)
		_look(Vector3(-0.3, 1.9, -2.0), Vector3(0, 1.75, 0), 26)
		await _snap(name + "_mask_" + mk)
	turntable.rotation_degrees.y = -35
	_look(Vector3(0, 1.05, -6.6), Vector3(0, 0.95, 0), 24)
	for an in ["aim_idle", "aim_walk", "run", "shoot", "hit", "death"]:
		ap.play(an)
		ap.seek(ap.get_animation(an).length * (0.25 if an != "death" else 0.99), true)
		ap.pause()
		await _snap(name + "_anim_" + an)


func _player_sheet() -> void:
	await _clear()
	var m := ModelLoader.load_model("player", 1.78)
	turntable.add_child(m)
	CharMat.apply(m, 2.2, {"Jacket": Color(0.36, 0.37, 0.42)})
	var ap := ModelLoader.find_player(m)
	ap.play("idle")
	ap.seek(0.5, true)
	ap.pause()
	_look(Vector3(0, 0.95, -6.2), Vector3(0, 0.88, 0), 22)
	await _turn("player_rig", 1.0, 6.0)
	turntable.rotation_degrees.y = -28
	_look(Vector3(-0.15, 1.62, -1.5), Vector3(0, 1.58, 0), 24)
	await _snap("player_face_three")
	turntable.rotation_degrees.y = 0
	_look(Vector3(0, 1.6, -1.25), Vector3(0, 1.58, 0), 22)
	await _snap("player_face_front")
	turntable.rotation_degrees.y = -25
	_look(Vector3(0, 0.95, -6.2), Vector3(0, 0.88, 0), 22)
	ap.play("pose")
	ap.seek(0.5, true)
	ap.pause()
	await _snap("player_pose")
	for an in ["walk", "run"]:
		ap.play(an)
		ap.seek(ap.get_animation(an).length * 0.25, true)
		ap.pause()
		await _snap("player_" + an)
	# outfit dyes
	var dyes := [Color(0.13, 0.3, 0.2), Color(0.58, 0.22, 0.09), Color(0.62, 0.7, 0.8), Color(0.33, 0.14, 0.52), Color(0.56, 0.45, 0.3)]
	for i in dyes.size():
		await _clear()
		var mm := ModelLoader.load_model("player", 1.78)
		turntable.add_child(mm)
		CharMat.apply(mm, 2.2, {"Jacket": dyes[i]})
		var a2 := ModelLoader.find_player(mm)
		a2.play("pose")
		a2.seek(0.5, true)
		a2.pause()
		turntable.rotation_degrees.y = -25
		await _snap("player_dye_%d" % i)


## Guppy concept directions: --only=gconcept --dir=/tmp/gconcept
func _gup(path: String, powered: bool, scale: float = 1.0) -> Node3D:
	# the real in-game controller (path kept for the old concept files)
	if not path.begins_with("res://models/guppy"):
		var m := ModelLoader._load_path(path)
		var holder := Node3D.new()
		holder.add_child(m)
		m.rotation.y = PI
		holder.scale = Vector3.ONE * scale
		turntable.add_child(holder)
		CharMat.apply(m, 2.0)
		return holder
	var g := GuppyRig.make(turntable, 1.33 * scale, "idle", "ground")
	g.add_shadow(0.3)
	g.set_powered(powered)
	g.ap.play("obs_idle" if powered else "idle", 0.0)
	g.ap.seek(0.4, true)
	g.ap.pause()
	return g


func _gconcept(dir: String) -> void:
	for d in ["a", "b", "c"]:
		var p := dir.path_join("guppy_%s.glb" % d)
		await _clear()
		_gup(p, false)
		_look(Vector3(0, 0.62, -2.7), Vector3(0, 0.3, 0), 26)
		await _turn("g%s" % d, 0.5, 2.7)
		turntable.rotation_degrees.y = -32
		_look(Vector3(-0.1, 0.48, -1.3), Vector3(0, 0.38, -0.25), 26)
		await _snap("g%s_e_face" % d)
		await _clear()
		_gup(p, true)
		turntable.rotation_degrees.y = -35
		_look(Vector3(0, 0.62, -2.7), Vector3(0, 0.33, 0), 26)
		await _snap("g%s_f_obsidian" % d)
		await _clear()
		_gup(p, true)
		turntable.rotation_degrees.y = 0
		_look(Vector3(0, 0.62, -2.7), Vector3(0, 0.33, 0), 26)
		await _snap("g%s_g_obsidian_front" % d)
	# scale: Ryder, the player, and each Guppy at real size (palm-sized)
	await _clear()
	turntable.rotation_degrees.y = 0
	var ry := RyderArt.build(turntable)
	ry.position.x = 0.75
	var pl := PlayerArt.build(turntable)
	pl.position.x = -0.75
	var xs := [-0.2, 0.05, 0.3]
	for i in 3:
		var g := _gup(dir.path_join("guppy_%s.glb" % ["a", "b", "c"][i]), false, 0.24)
		g.position = Vector3(xs[i], 0, -0.4)
		g.rotation_degrees.y = -30
	# and Guppy A riding the player's shoulder
	var sh := _gup(dir.path_join("guppy_a.glb"), false, 0.24)
	sh.reparent(pl, false)
	sh.position = Vector3(0.24, 1.5, 0.02)
	sh.rotation_degrees.y = 0
	_look(Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30)
	await _snap("g_scale")


## Refined Guppy: --only=guppy2 --file=PATH
func _guppy2(path: String) -> void:
	var angles := [["a_front", 0.0], ["b_three", 35.0], ["c_side", 90.0], ["d_back", 180.0]]
	for powered in [false, true]:
		var tag := "obs" if powered else "nrm"
		await _clear()
		_gup(path, powered)
		_look(Vector3(0, 0.66, -2.9), Vector3(0, 0.34, 0), 26)
		for v in angles:
			turntable.rotation_degrees.y = v[1]
			await _snap("g2_%s_%s" % [tag, v[0]])
		turntable.rotation_degrees.y = 25
		_look(Vector3(-0.05, 0.5, -1.35), Vector3(0, 0.42, -0.2), 28)
		await _snap("g2_%s_face" % tag)
	# shoulder ride next to Ryder and the player, plus the two forms on the ground
	await _clear()
	turntable.rotation_degrees.y = 0
	var ry := RyderArt.build(turntable)
	ry.position.x = 0.8
	var pl := PlayerArt.build(turntable)
	pl.position.x = -0.75
	var sh := _gup(path, false, 0.24)
	sh.reparent(pl, false)
	sh.position = Vector3(0.24, 1.5, 0.02)
	if sh is GuppyRig:
		var r := sh as GuppyRig
		r.ap.play("ride", 0.0)
		r.ap.seek(0.8, true)
		r.ap.pause()
		r.rotation.y = -0.4
	var g1 := _gup(path, false, 0.24)
	g1.position = Vector3(-0.05, 0, -0.5)
	g1.rotation_degrees.y = -30
	var g2 := _gup(path, true, 0.24)
	g2.position = Vector3(0.3, 0, -0.5)
	g2.rotation_degrees.y = 30
	_look(Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30)
	await _snap("g2_scale")
	_look(Vector3(-0.45, 1.62, -1.1), Vector3(-0.6, 1.45, 0), 30)
	await _snap("g2_shoulder")


## Guppy animation check: --only=guppyanim
func _guppyanim() -> void:
	var clips := ["idle", "look", "bounce", "happy", "alert", "anticipate", "hit", "ko", "recover", "walk", "ride", "fly", "chamber", "charge", "transform", "obs_idle", "obs_attack", "obs_charge"]
	for c in clips:
		await _clear()
		var g := GuppyRig.make(turntable, 1.3, "idle", "ground")
		g.add_shadow()
		if c.begins_with("obs_"):
			g.set_powered(true)
		if c == "transform":
			g._show("Obsidian", true)
		var len := g.ap.get_animation(c).length
		var fr := [0.0, 0.33, 0.66, 0.98] if c != "transform" else [0.2, 0.45, 0.55, 0.98]
		for i in fr.size():
			g.ap.play(c, 0.0)
			g.ap.seek(len * fr[i], true)
			g.ap.pause()
			if c == "transform" and i >= 2:
				g._show("Calm", false)
				g._show("ObsFace", true)
			turntable.rotation_degrees.y = 55
			_look(Vector3(0, 0.75, -3.0), Vector3(0, 0.38, 0), 26)
			await _snap("ga_%s_%d" % [c, i])



func _rc(path: String) -> Node3D:
	var m := ModelLoader._fit(ModelLoader._load_path(path), 1.86)
	turntable.add_child(m)
	RyderModel.finish(m)
	if OS.get_environment("HIDEHAIR") != "":
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			if mi.name.begins_with("Hair"):
				mi.visible = false
	return m


func _rconcept() -> void:
	for d in ["a", "b", "c"]:
		var p := "/tmp/rconcept/ryder_%s.glb" % d
		await _clear()
		turntable.rotation_degrees.y = 0
		_rc(p)
		_look(Vector3(0, 1.05, -5.6), Vector3(0, 1.0, 0), 26)
		await _turn("r%s" % d, 1.0, 5.6)
		turntable.rotation_degrees.y = -22
		_look(Vector3(-0.15, 1.72, -1.6), Vector3(0, 1.6, 0), 32)
		await _snap("r%s_e_face" % d)
	await _clear()
	turntable.rotation_degrees.y = 0
	var xs := [-1.3, 0.0, 1.3]
	for i in 3:
		var h := _rc("/tmp/rconcept/ryder_%s.glb" % ["a", "b", "c"][i])
		h.position.x = xs[i]
		h.rotation_degrees.y = [-20, 0, 20][i]
	var pl := PlayerModel.build(turntable, "default", false, "idle")
	pl.position = Vector3(2.4, 0, 0.3)
	_look(Vector3(0.4, 1.1, -6.2), Vector3(0.4, 0.95, 0), 34)
	await _snap("r_lineup")



func _ryder_sheet() -> void:
	await _clear()
	turntable.rotation_degrees.y = 0
	var r := RyderModel.make(turntable)
	r.set_process(false)
	r.ap.play("idle")
	r.ap.seek(0.0, true)
	r.ap.pause()
	_look(Vector3(0, 1.0, -5.4), Vector3(0, 0.92, 0), 26)
	await _turn("ry", 1.0, 5.4)
	turntable.rotation_degrees.y = -25
	_look(Vector3(-0.15, 1.62, -1.6), Vector3(0, 1.5, 0), 32)
	await _snap("ry_e_face")
	turntable.rotation_degrees.y = float(OS.get_environment("RY_YAW")) if OS.get_environment("RY_YAW") != "" else -30.0
	_look(Vector3(0, 1.0, -5.0), Vector3(0, 0.92, 0), 28)
	for c in ["idle", "walk", "talk", "think", "wave", "laugh", "point", "give", "nod"]:
		r.ap.play(c)
		var L := r.ap.get_animation(c).length
		for i in 2:
			r.ap.seek(L * [0.3, 0.7][i], true)
			r.ap.pause()
			await _snap("ry_anim_%s_%d" % [c, i])
	# next to the player for scale
	await _clear()
	turntable.rotation_degrees.y = 0
	var r2 := RyderModel.make(turntable)
	r2.set_process(false)
	r2.position.x = 0.6
	var pl := PlayerModel.build(turntable, "default", true, "idle")
	pl.position.x = -0.6
	_look(Vector3(0, 1.0, -4.6), Vector3(0, 0.9, 0), 30)
	await _snap("ry_scale")



func _rdesign() -> void:
	var ds := OS.get_environment("RD").split(",") if OS.get_environment("RD") != "" else PackedStringArray(["1", "2", "3"])
	for d in ds:
		var p := "/tmp/rd/ryder_d%s.glb" % d
		if not FileAccess.file_exists(p):
			continue
		await _clear()
		turntable.rotation_degrees.y = 0
		_rc(p)
		_look(Vector3(0, 1.0, -5.2), Vector3(0, 0.95, 0), 26)
		await _turn("d%s" % d, 1.0, 5.2)
		turntable.rotation_degrees.y = -24
		_look(Vector3(-0.1, 1.62, -1.35), Vector3(0, 1.55, 0), 30)
		await _snap("d%s_e_face" % d)



## Full presentation for one Ryder design (RD env = direction number).
func _rpres() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var d := OS.get_environment("RD") if OS.get_environment("RD") != "" else "4"
	var p := "/tmp/rd/ryder_d%s.glb" % d
	await _clear()
	turntable.rotation_degrees.y = 0
	_rc(p)
	_look(Vector3(0, 1.0, -4.6), Vector3(0, 0.93, 0), 28)
	await _turn("p", 1.0, 4.6)
	# face and close-ups: [name, yaw, camera, target, fov]
	var shots := [
		["p_e_face", -20.0, Vector3(-0.1, 1.68, -1.35), Vector3(0, 1.6, 0), 32.0],
		["p_f_face_side", -62.0, Vector3(-0.1, 1.68, -1.35), Vector3(0, 1.6, 0), 32.0],
		["p_g_pack", 150.0, Vector3(0.1, 1.55, -1.5), Vector3(0, 1.16, 0), 34.0],
		["p_h_hands_mug", 25.0, Vector3(-0.35, 0.95, -1.25), Vector3(-0.15, 0.72, 0), 32.0],
		["p_i_sash_belt", -35.0, Vector3(0.0, 1.1, -1.3), Vector3(0.05, 0.95, 0), 34.0],
		["p_j_sandals", -25.0, Vector3(0.0, 0.35, -1.0), Vector3(0, 0.08, 0), 34.0],
		["p_k_goggles", -35.0, Vector3(0.05, 1.85, -0.8), Vector3(0, 1.68, 0), 32.0],
	]
	for sh in shots:
		turntable.rotation_degrees.y = sh[1]
		_look(sh[2], sh[3], sh[4])
		await _snap(sh[0])
	# next to the player (Guppy on his shoulder)
	await _clear()
	turntable.rotation_degrees.y = 0
	var r := _rc(p)
	r.position.x = 0.55
	r.rotation_degrees.y = -14
	var pl := PlayerModel.build(turntable, "default", true, "idle")
	pl.position.x = -0.55
	pl.rotation_degrees.y = 14
	_look(Vector3(0, 1.0, -4.2), Vector3(0, 0.92, 0), 30)
	await _snap("p_l_with_player")
	# next to Guppy, at his feet
	await _clear()
	turntable.rotation_degrees.y = 0
	var r2 := _rc(p)
	r2.rotation_degrees.y = -20
	var g := GuppyRig.make(turntable, 0.42, "idle", "ground")
	g.position = Vector3(-0.45, 0, -0.25)
	g.rotation_degrees.y = 150
	_look(Vector3(-0.25, 0.75, -3.9), Vector3(-0.2, 0.78, 0), 34)
	await _snap("p_m_with_guppy")
