class_name GuppyRig
extends Node3D
## Guppy, the Crystal Newt. The one model used everywhere he appears: blaster,
## shoulder, flight, playpen, home, Arsenal, transformation and cutscenes.
##
## The model (models/guppy.glb, built by tools/blender/build_guppy.py) has
## four meshes: Body (always), Calm (normal face), ObsFace (Obsidian face and
## energy) and Obsidian (crystals that grow out during the transformation).
## Faces -Z like the rest of the game.

signal transformed

const PATH := "res://models/guppy.glb"
const LOOPS := ["idle", "look", "bounce", "happy", "anticipate", "walk", "ride", "fly",
		"chamber", "charge", "obs_idle", "obs_charge"]
## What each clip becomes while he's in Obsidian form.
const POWER_MAP := {"idle": "obs_idle", "chamber": "obs_idle", "ride": "obs_idle",
		"look": "obs_idle", "happy": "obs_idle", "bounce": "obs_idle", "anticipate": "obs_charge",
		"charge": "obs_charge", "alert": "obs_idle"}
const CALM_ENERGY := 1.8
const POWER_ENERGY := 3.0

var model: Node3D
var ap: AnimationPlayer
var mats := {}
var powered := false
## Random little behaviours (looking around, happy hops) while idling.
var personality := false
var size := 0.77

var _meshes := {}
var _base := "idle"
var _after := ""
var _extra_left := 0.0
var _next_extra := 4.0
var _shadow: MeshInstance3D


## Makes a Guppy `length` long (nose to tail club) under `parent`.
## pivot "ground": feet on y = 0. pivot "center": matches the old GrubModel
## placement (body centered a little above the origin).
static func make(parent: Node, length: float = 0.77, anim: String = "idle", pivot: String = "center", outline: float = 1.8) -> GuppyRig:
	var g := GuppyRig.new()
	g.name = "Guppy"
	g._build(length, pivot, outline)
	if parent:
		parent.add_child(g)
	g.play(anim, 0.0)
	return g


func _build(length: float, pivot: String, outline: float = 1.8) -> void:
	size = length
	var scene := ModelLoader._load_path(PATH)
	if scene == null:
		push_warning("GuppyRig: %s missing" % PATH)
		return
	model = scene
	add_child(scene)
	var body: MeshInstance3D = null
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		_meshes[String(mi.name)] = mi
		if String(mi.name) == "Body":
			body = mi
	var box := AABB(Vector3(-0.2, 0, -0.6), Vector3(0.4, 0.5, 1.3))
	if body:
		var xf := Transform3D.IDENTITY
		var n: Node = body
		while n != scene and n != null:
			xf = (n as Node3D).transform * xf if n is Node3D else xf
			n = n.get_parent()
		box = xf * body.get_aabb()
	var s := length / maxf(box.size.z, 0.001)
	var c := box.get_center()
	scene.scale = Vector3.ONE * s
	scene.rotation.y = PI
	var y := -box.position.y * s
	if pivot == "center":
		y -= box.size.y * s * 0.42
	# after the half turn, x and z flip sign
	scene.position = Vector3(c.x * s, y, c.z * s)
	mats = CharMat.apply(scene, outline)
	if mats.has("toon"):
		(mats.toon as ShaderMaterial).set_shader_parameter("skin_fx", 1.0)
	ap = ModelLoader.find_player(scene)
	if ap:
		CharMat.set_loops(ap, LOOPS)
		ap.animation_finished.connect(_on_finished)
	set_powered(false)


## Switches forms instantly (use transform_to_obsidian() for the full sequence).
func set_powered(on: bool) -> void:
	powered = on
	_show("Calm", not on)
	_show("ObsFace", on)
	_show("Obsidian", on)
	if mats.has("glow"):
		(mats.glow as ShaderMaterial).set_shader_parameter("energy", POWER_ENERGY if on else CALM_ENERGY)
	if ap and ap.current_animation != "":
		play(_base, 0.15)


func _show(mesh: String, on: bool) -> void:
	if _meshes.has(mesh):
		(_meshes[mesh] as Node3D).visible = on


func _clip(anim: String) -> String:
	if powered and POWER_MAP.has(anim):
		return POWER_MAP[anim]
	return anim


## Plays a looping clip and makes it the one to return to after one-shots.
## Safe to call every frame: it does nothing if the clip is already playing.
func play(anim: String, blend: float = 0.18) -> void:
	if ap == null:
		return
	var a := _clip(anim)
	if not ap.has_animation(a):
		return
	if a in LOOPS:
		_base = anim
	if ap.current_animation == a and ap.is_playing():
		return
	_after = ""
	ap.play(a, blend)


## Same as play(), but leaves one-shots alone until they finish.
func want(anim: String) -> void:
	if _after != "" or _extra_left > 0.0:
		_base = anim
		return
	play(anim)


## Plays a one-shot, then goes back to the last loop (or holds the last
## frame when hold = true: ko, alert).
func one_shot(anim: String, hold: bool = false) -> void:
	if ap == null:
		return
	var a := _clip(anim)
	if not ap.has_animation(a):
		return
	_extra_left = 0.0
	ap.play(a, 0.1)
	_after = "" if hold else _base
	if hold:
		_after = "-"


func _on_finished(_n: StringName) -> void:
	if _after != "" and _after != "-":
		var back := _after
		_after = ""
		play(back, 0.2)


## Holds back (or releases) a held pose like ko or alert.
func release(anim: String = "") -> void:
	_after = ""
	play(anim if anim != "" else _base, 0.25)


## The full Obsidian transformation: he crouches and shakes, the crystals
## burst out, and his face changes as he lands. About 2.5 s.
func transform_to_obsidian() -> void:
	if ap == null or not ap.has_animation("transform"):
		set_powered(true)
		transformed.emit()
		return
	_extra_left = 0.0
	_after = "-"
	ap.play("transform", 0.1)
	ap.advance(0.0)
	_show("Obsidian", true)
	if mats.has("glow"):
		(mats.glow as ShaderMaterial).set_shader_parameter("energy", 2.4)
	await get_tree().create_timer(21.0 / 24.0).timeout
	if not is_inside_tree():
		return
	_show("Calm", false)
	_show("ObsFace", true)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float): CharMat.set_flash(mats, v), 0.9, 0.0, 0.45)
	if mats.has("glow"):
		tw.tween_property(mats.glow, "shader_parameter/energy", POWER_ENERGY, 0.6).from(7.0)
	await get_tree().create_timer(39.0 / 24.0).timeout
	if not is_inside_tree():
		return
	powered = true
	_after = ""
	_base = "idle"
	ap.play("obs_idle", 0.25)
	transformed.emit()


## Back to normal form, with a quick flash.
func revert() -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float): CharMat.set_flash(mats, v), 0.8, 0.0, 0.35)
	set_powered(false)
	_after = ""
	play("idle", 0.2)


## Arsenal color variants: recolors his purple. on = false restores it.
func set_variant(col: Color, on: bool = true) -> void:
	var c := Color(col.r, col.g, col.b, 1.0 if on else 0.0)
	for k in ["toon", "glow"]:
		if mats.has(k):
			(mats[k] as ShaderMaterial).set_shader_parameter("swap_color", c)


func flash(amount: float) -> void:
	CharMat.set_flash(mats, amount)


## A soft contact shadow on the ground under him (ground pivot only).
func add_shadow(strength: float = 0.4) -> void:
	if _shadow:
		return
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, strength))
	g.set_color(1, Color(0, 0, 0, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := PlaneMesh.new()
	q.size = Vector2(size * 0.62, size * 0.95)
	_shadow = MeshInstance3D.new()
	_shadow.mesh = q
	_shadow.material_override = m
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.position = Vector3(0, 0.004, size * 0.08)
	add_child(_shadow)


func _process(dt: float) -> void:
	if ap == null:
		return
	if _extra_left > 0.0:
		_extra_left -= dt
		if _extra_left <= 0.0:
			_extra_left = 0.0
			play(_base, 0.3)
		return
	if not personality or _after != "":
		return
	if _base != "idle":
		return
	_next_extra -= dt
	if _next_extra <= 0.0:
		_next_extra = randf_range(5.0, 10.0)
		var pick := "look" if powered or randf() < 0.65 else "happy"
		var a := _clip(pick)
		if ap.has_animation(a) and a != ap.current_animation:
			ap.play(a, 0.25)
			_extra_left = minf(ap.get_animation(a).length, 4.5)
