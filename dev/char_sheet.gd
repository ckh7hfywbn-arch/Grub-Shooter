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
	key.shadow_enabled = true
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
