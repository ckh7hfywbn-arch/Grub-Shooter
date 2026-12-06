class_name BlasterArt
extends RefCounted
## The modeled Grub Blaster (models/blaster.glb, from tools/blender/build_blaster.py).
## Same layout as the old built-in blaster: barrel along -Z, Guppy's cradle on
## top, grip under the back, so it drops into the first-person view, your hands
## in third person and the wall rack at home.

const MUZZLE := Vector3(0, 0.01, -0.6)
static var _scene: PackedScene
static var _checked := false


static func available() -> bool:
	if not _checked:
		_checked = true
		if ResourceLoader.exists("res://models/blaster.glb"):
			_scene = load("res://models/blaster.glb") as PackedScene
	return _scene != null


## Adds the blaster under parent (native size). Returns null if the model is missing.
static func build(parent: Node3D, outline := 1.4) -> Node3D:
	if not available():
		return null
	var m := _scene.instantiate() as Node3D
	m.name = "BlasterModel"
	parent.add_child(m)
	var mats := CharMat.apply(m, outline)
	# a touch darker than the characters: it fills a lot of the screen up close
	(mats.toon as ShaderMaterial).set_shader_parameter("tint", Color(0.85, 0.85, 0.88))
	for gi in m.find_children("*", "GeometryInstance3D", true, false):
		(gi as GeometryInstance3D).extra_cull_margin = 0.5
	return m
