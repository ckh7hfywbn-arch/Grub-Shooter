class_name KidScale
extends SkeletonModifier3D
## Scales bones after the animation each frame: the kid's bigger head, or
## hiding Clip on Ryder's head while Clip is off playing decoy.
## `scales` maps bone name -> uniform scale.

var scales := {}


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for b: String in scales:
		var i := sk.find_bone(b)
		if i >= 0:
			sk.set_bone_pose_scale(i, Vector3.ONE * float(scales[b]))


static func on(model: Node) -> KidScale:
	var sk := model.find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return null
	for c in (sk[0] as Skeleton3D).get_children():
		if c is KidScale:
			return c
	var ks := KidScale.new()
	(sk[0] as Skeleton3D).add_child(ks)
	return ks
