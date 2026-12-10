class_name RyderModel
extends Node3D
## Ryder, rigged (models/ryder.glb, built by tools/blender/build_ryder.py).
## Drop-in for the old RyderArt body: move him with tweens and he waddles on
## his own; he idles and now and then strokes his beard in thought, gestures
## (hands and brows) while he has a line on screen, and play() runs a one-shot
## (wave, laugh, point, give, nod, think). His Grub naps on his head.

const HEIGHT := 1.74
const LOOPS := ["idle", "walk", "run", "talk", "kneel_idle", "kneel_talk"]

var ap: AnimationPlayer
var model: Node3D
var hold := ""            # a looping clip to stay in, "" = automatic
var kneeling := false     # down on one knee at a kid's height (kneel_idle / kneel_talk)
var _knelt := false
var _one_shot := ""
var _last := Vector3.INF
var _speed := 0.0
var _think_in := 6.0


static func make(parent: Node3D) -> RyderModel:
	var glb := ModelLoader.load_model("ryder", HEIGHT)
	if glb == null:
		return null
	var r := RyderModel.new()
	r.name = "Ryder"
	r.model = glb
	r.add_child(glb)
	parent.add_child(r)
	finish(glb)
	r.ap = ModelLoader.find_player(glb)
	if r.ap:
		CharMat.set_loops(r.ap, LOOPS)
		r.ap.animation_finished.connect(func(_n): r._one_shot = "")
		r.ap.play("idle")
		r.ap.seek(randf() * 2.0, true)
	return r


## Play a one-shot clip, then fall back to idle/walk/talk.
func play(clip: String, blend := 0.2) -> void:
	if ap == null or not ap.has_animation(clip):
		return
	_one_shot = clip
	ap.speed_scale = 1.0
	ap.play(clip, maxf(blend, 0.25))


func _process(dt: float) -> void:
	if ap == null or not is_visible_in_tree():
		_last = Vector3.INF
		return
	var p := global_position
	if _last != Vector3.INF and dt > 0.0:
		var v := Vector2(p.x - _last.x, p.z - _last.z).length() / dt
		if v < 20.0:          # faster than that is a teleport, not a step
			_speed = lerpf(_speed, v, minf(dt * 10.0, 1.0))
	_last = p
	if _one_shot != "":
		if ap.current_animation == _one_shot and ap.is_playing():
			return
		_one_shot = ""
	var want := "idle"
	if _speed > 0.25:
		want = "run" if _speed > 2.3 and ap.has_animation("run") else "walk"
		_knelt = false
	elif kneeling:
		if not _knelt:
			_knelt = true
			play("kneel", 0.3)
			return
		want = "kneel_talk" if StoryUI.speaking == "RYDER" else "kneel_idle"
	elif hold != "":
		want = hold
	elif StoryUI.speaking == "RYDER":
		want = "talk"
	else:
		_think_in -= dt
		if _think_in <= 0.0:
			_think_in = randf_range(9.0, 15.0)
			play("think", 0.3)
			return
	if not kneeling and _knelt:
		# back up on his feet: the kneel in reverse
		_knelt = false
		if ap.has_animation("kneel"):
			_one_shot = "kneel"
			ap.play_backwards("kneel", 0.3)
			return
	if ap.current_animation != want:
		ap.play(want, 0.25 if want == "run" or ap.current_animation == "run" else 0.35)
	if want == "walk":
		ap.speed_scale = clampf(_speed / 1.1, 0.6, 1.8)
	elif want == "run":
		ap.speed_scale = Gait.rate("ryder", "run", _speed, model, 0.0, 0.6, 1.8)
	else:
		ap.speed_scale = 1.0



## Toon materials, soft self-shadow, and no shadows cast by hair or goggles,
## so his sculpted face always shades cleanly.
static func finish(n: Node) -> void:
	var mats := CharMat.apply(n, 2.2)
	(mats.toon as ShaderMaterial).set_shader_parameter("self_shadow", 0.2)
	# his light palette (khaki, white beard) needs headroom in bright rooms
	(mats.toon as ShaderMaterial).set_shader_parameter("tint", Color(0.7, 0.7, 0.72))
	no_hair_shadow(n)


static func no_hair_shadow(n: Node) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if m.name.begins_with("Hair"):
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
