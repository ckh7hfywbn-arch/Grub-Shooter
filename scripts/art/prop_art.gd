class_name PropArt
extends RefCounted
## Modeled set pieces (models/props/<name>.glb, from tools/blender/build_props.py),
## in the same toon style and ink outline as the characters.

static var _scenes := {}


static func has(prop: String) -> bool:
	if not _scenes.has(prop):
		var p := "res://models/props/%s.glb" % prop
		_scenes[prop] = load(p) as PackedScene if ResourceLoader.exists(p) else null
	return _scenes[prop] != null


## Places a prop at pos (turned by yaw radians). Returns null if it isn't built.
static func place(parent: Node3D, prop: String, pos: Vector3, yaw := 0.0) -> Node3D:
	if not has(prop):
		return null
	var m := (_scenes[prop] as PackedScene).instantiate() as Node3D
	m.name = prop.capitalize().replace(" ", "")
	parent.add_child(m)
	m.position = pos
	m.rotation.y = yaw
	var mats := CharMat.apply(m, 1.8)
	(mats.toon as ShaderMaterial).set_shader_parameter("tint", Color(0.9, 0.9, 0.9))
	return m
