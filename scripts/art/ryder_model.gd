class_name RyderModel
extends Node3D
## Ryder, rigged (models/ryder.glb, built by tools/blender/build_ryder.py).
## Drop-in for the old RyderArt body: move him with tweens and he waddles on
## his own; he idles with an occasional sip of tea, gestures while he has a
## line on screen, and play() runs a one-shot (wave, laugh, point, give, nod, sip).

const HEIGHT := 1.74
const LOOPS := ["idle", "walk", "talk", "wave", "laugh"]

var ap: AnimationPlayer
var model: Node3D
var hold := ""            # a looping clip to stay in (e.g. "wave"), "" = automatic
var _one_shot := ""
var _last := Vector3.INF
var _speed := 0.0
var _sip_in := 6.0


static func make(parent: Node3D) -> RyderModel:
	var glb := ModelLoader.load_model("ryder", HEIGHT)
	if glb == null:
		return null
	var r := RyderModel.new()
	r.name = "Ryder"
	r.model = glb
	r.add_child(glb)
	parent.add_child(r)
	CharMat.apply(glb, 2.2)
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
	ap.play(clip, blend)


func _process(dt: float) -> void:
	if ap == null or not is_visible_in_tree():
		_last = Vector3.INF
		return
	var p := global_position
	if _last != Vector3.INF and dt > 0.0:
		var v := Vector2(p.x - _last.x, p.z - _last.z).length() / dt
		_speed = lerpf(_speed, v, minf(dt * 10.0, 1.0))
	_last = p
	if _one_shot != "":
		return
	var want := "idle"
	if _speed > 0.25:
		want = "walk"
	elif hold != "":
		want = hold
	elif StoryUI.speaking == "RYDER":
		want = "talk"
	else:
		_sip_in -= dt
		if _sip_in <= 0.0:
			_sip_in = randf_range(7.0, 12.0)
			play("sip", 0.3)
			return
	if ap.current_animation != want:
		ap.play(want, 0.25)
	ap.speed_scale = clampf(_speed / 1.1, 0.6, 1.8) if want == "walk" else 1.0
