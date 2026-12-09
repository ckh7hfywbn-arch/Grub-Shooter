class_name ParentModel
extends Node3D
## The player's parents in the opening (models/mom.glb, models/dad.glb from
## tools/blender/build_parents.py). Faces +Z like the old stand-ins, walks on
## its own when a cutscene moves it, and can kneel to the kid's height.

var ap: AnimationPlayer
## "idle", "kneel", "give" (kneeling, locket over his head), "hug", "shoulder"
## (hand on his shoulder), "raise" (lamp held high), "look_back";
## hunters: "search" (stop and scan), "still", "kneel_look"
var pose := "idle"
var _shot := ""
var talking := false
var _last := Vector3.INF
var _speed := 0.0
var _kneeled := false
var model_name := ""     # dad / mom / hunter: which clip speeds to use


static func make(parent: Node3D, who: String, height: float) -> ParentModel:
	var glb := ModelLoader.load_model(who, height)
	if glb == null:
		return null
	var p := ParentModel.new()
	p.name = who.capitalize()
	p.model_name = who
	parent.add_child(p)
	p.add_child(glb)
	glb.rotation.y = PI          # the model faces -Z; this node faces +Z
	var mats := CharMat.apply(glb, 2.0)
	p.set_meta("glb", glb)
	(mats.toon as ShaderMaterial).set_shader_parameter("self_shadow", 0.3)
	# muted, travel-worn: they shouldn't pop brighter than the night around them
	(mats.toon as ShaderMaterial).set_shader_parameter("tint", Color(0.72, 0.72, 0.76))
	p.ap = ModelLoader.find_player(glb)
	if p.ap:
		CharMat.set_loops(p.ap, ["idle", "walk", "kneel_idle", "talk", "raise", "raise_walk", "search",
				"search_walk", "still", "kneel_hug", "kneel_shoulder", "look_back", "kneel_scan", "kneel_talk", "run"])
		p.ap.play("idle")
		p.ap.seek(randf() * 2.0, true)
	return p


func _process(dt: float) -> void:
	if ap == null or not is_visible_in_tree():
		_last = Vector3.INF
		return
	var gp := global_position
	if _last != Vector3.INF and dt > 0.0:
		var v := Vector2(gp.x - _last.x, gp.z - _last.z).length() / dt
		if v < 20.0:          # faster than that is a teleport, not a step
			_speed = lerpf(_speed, v, minf(dt * 10.0, 1.0))
	_last = gp
	if _shot != "":
		if ap.current_animation == _shot and ap.is_playing():
			return
		_shot = ""
	var kneels := pose in ["kneel", "give", "hug", "shoulder"]
	var want := "idle"
	if _speed > 0.25:
		if pose == "raise":
			want = "raise_walk"
		elif pose in ["search", "still", "kneel_look"]:
			want = "search_walk"
		else:
			want = "run" if _speed > 2.3 and ap.has_animation("run") else "walk"
	elif kneels:
		if not _kneeled:
			_kneeled = true
			_play_shot("kneel")
			return
		want = {"kneel": "kneel_idle", "hug": "kneel_hug", "shoulder": "kneel_shoulder"}.get(pose, "kneel_idle")
		if _is_talking() and pose == "kneel":
			want = "kneel_talk"
		if pose == "give":
			_play_shot("kneel_give")
			pose = "given"
			return
	elif pose == "given":
		want = "kneel_talk" if _is_talking() else "kneel_idle"
	elif pose == "kneel_look":
		if ap.current_animation != "kneel_scan" and ap.current_animation != "kneel_look":
			_play_shot("kneel_look")
			return
		want = "kneel_scan"
	elif pose in ["raise", "search", "still", "look_back"]:
		want = pose
	elif _is_talking():
		want = "talk"
	if not kneels and pose != "given" and _kneeled:
		# get back up: the kneel, played in reverse
		_kneeled = false
		if ap.has_animation("kneel"):
			_shot = "kneel"
			ap.play_backwards("kneel", 0.3)
			return
	if ap.current_animation != want:
		ap.play(want, 0.28 if want == "run" or ap.current_animation == "run" else 0.4)
	if want == "run":
		ap.speed_scale = Gait.rate(model_name, "run", _speed, get_meta("glb"), 0.0, 0.6, 1.8)
	else:
		ap.speed_scale = clampf(_speed / 1.3, 0.6, 1.6) if want.ends_with("walk") else 1.0


## Talking when told to, or by itself whenever its own line is on screen.
var speaker_id := ""


func _is_talking() -> bool:
	return talking or (speaker_id != "" and StoryUI.speaking == speaker_id)


## Plays a one-shot gesture (hunters: "signal"); the pose resumes after it.
func gesture(clip: String) -> void:
	_play_shot(clip)


func _play_shot(clip: String) -> void:
	if ap and ap.has_animation(clip):
		_shot = clip
		ap.speed_scale = 1.0
		ap.play(clip, 0.3)


## A node that follows one of the model's bones (a lamp in a hand, a light on the chest).
func attach(bone: String) -> BoneAttachment3D:
	var sk := find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	(sk[0] as Skeleton3D).add_child(att)
	return att
