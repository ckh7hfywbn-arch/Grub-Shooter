class_name ParentModel
extends Node3D
## The player's parents in the opening (models/mom.glb, models/dad.glb from
## tools/blender/build_parents.py). Faces +Z like the old stand-ins, walks on
## its own when a cutscene moves it, and can kneel to the kid's height.

var ap: AnimationPlayer
var pose := "idle"          # "idle", "kneel", "give" (kneeling, hands up), "raise" (lamp held high), "search"
var talking := false
var _last := Vector3.INF
var _speed := 0.0
var _kneeled := false


static func make(parent: Node3D, who: String, height: float) -> ParentModel:
	var glb := ModelLoader.load_model(who, height)
	if glb == null:
		return null
	var p := ParentModel.new()
	p.name = who.capitalize()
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
		CharMat.set_loops(p.ap, ["idle", "walk", "kneel_idle", "talk", "raise", "raise_walk", "search"])
		p.ap.play("idle")
		p.ap.seek(randf() * 2.0, true)
	return p


func _process(dt: float) -> void:
	if ap == null or not is_visible_in_tree():
		_last = Vector3.INF
		return
	var gp := global_position
	if _last != Vector3.INF and dt > 0.0:
		_speed = lerpf(_speed, Vector2(gp.x - _last.x, gp.z - _last.z).length() / dt, minf(dt * 10.0, 1.0))
	_last = gp
	var want := "search" if pose == "search" else "idle"
	if _speed > 0.25:
		want = "raise_walk" if pose == "raise" else "walk"
		_kneeled = false
	elif pose == "raise":
		want = "raise"
	elif pose == "give":
		want = "kneel_give"
	elif pose == "kneel":
		if not _kneeled:
			_kneeled = true
			ap.play("kneel", 0.3)
			return
		if ap.current_animation == "kneel" and ap.is_playing():
			return
		want = "kneel_idle"
	elif talking:
		want = "talk"
	if pose != "kneel":
		_kneeled = false
	if ap.current_animation != want:
		ap.play(want, 0.35)
	ap.speed_scale = clampf(_speed / 1.3, 0.6, 1.6) if want.ends_with("walk") else 1.0


## A node that follows one of the model's bones (a lamp in a hand, a light on the chest).
func attach(bone: String) -> BoneAttachment3D:
	var sk := find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	(sk[0] as Skeleton3D).add_child(att)
	return att
