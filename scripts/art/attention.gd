class_name Attention
extends RefCounted
## Makes a character's head turn toward something (whoever is talking) on top
## of its animation, smoothly and within what a neck can do.
## Attention.add(model) returns the Marker3D the head follows; move the marker
## (or call aim()) every frame.

const META := "attention_marker"


static func add(model: Node3D, influence: float = 0.8) -> Marker3D:
	if model == null:
		return null
	if model.has_meta(META):
		return model.get_meta(META)
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk: Skeleton3D = sks[0]
	if sk.find_bone("head") < 0:
		return null
	var marker := Marker3D.new()
	marker.top_level = true
	model.add_child(marker)
	marker.global_position = model.global_position + Vector3(0, 1.5, 0) - model.global_basis.z * 2.0
	var la := LookAtModifier3D.new()
	la.bone_name = "head"
	la.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z
	la.primary_rotation_axis = Vector3.AXIS_Y
	la.use_secondary_rotation = true
	la.duration = 0.55
	la.transition_type = Tween.TRANS_SINE
	la.ease_type = Tween.EASE_IN_OUT
	la.use_angle_limitation = true
	la.symmetry_limitation = true
	la.primary_limit_angle = deg_to_rad(70.0)
	la.primary_damp_threshold = 0.6
	la.secondary_limit_angle = deg_to_rad(35.0)
	la.secondary_damp_threshold = 0.6
	la.influence = influence
	sk.add_child(la)
	la.target_node = la.get_path_to(marker)
	model.set_meta(META, marker)
	model.set_meta("attention_mod", la)
	return marker


static func modifier(model: Node3D) -> LookAtModifier3D:
	return model.get_meta("attention_mod") if model and model.has_meta("attention_mod") else null


## Point the head at a world position.
static func aim(model: Node3D, at: Vector3) -> void:
	if model and model.has_meta(META):
		(model.get_meta(META) as Marker3D).global_position = at


## Fade the head-turn in or out (0 = the animation alone).
static func strength(model: Node3D, v: float) -> void:
	var la := modifier(model)
	if la:
		la.influence = v
