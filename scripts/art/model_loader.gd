class_name ModelLoader
extends RefCounted
## Drop-in 3D models. If a .glb named after a character exists, the game uses it
## instead of the built-in stand-in. No code changes needed.
##
## File names: player.glb, guppy.glb, ryder.glb, raider.glb, and grub_<name>.glb
## for the rest (grub_mushy.glb, grub_gears.glb, ...).
##
## Where it looks, in order:
##   1. a "models" folder next to the game .exe
##   2. the "models" folder in the Godot project (res://models)
##   3. the game's user folder (user://models)

static func folders() -> Array[String]:
	var out: Array[String] = []
	out.append(OS.get_executable_path().get_base_dir().path_join("models"))
	out.append("res://models")
	out.append("user://models")
	return out


## Returns a ready-to-use Node3D standing on y = 0, facing the game's forward
## direction (-Z), scaled to `height` meters. Returns null if no file exists.
static func load_model(model_name: String, height: float) -> Node3D:
	for f in folders():
		var path := f.path_join(model_name + ".glb")
		var scene := _load_path(path)
		if scene:
			return _fit(scene, height)
	return null


static func _load_path(path: String) -> Node3D:
	if path.begins_with("res://") and ResourceLoader.exists(path):
		var ps := load(path) as PackedScene
		if ps:
			return ps.instantiate() as Node3D
	if FileAccess.file_exists(path):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(path, state) == OK:
			return doc.generate_scene(state) as Node3D
	return null


static func _fit(scene: Node3D, height: float) -> Node3D:
	var box := _bounds(scene, Transform3D.IDENTITY)
	var holder := Node3D.new()
	holder.name = "ModelHolder"
	# glTF models face +Z, the game faces -Z
	holder.add_child(scene)
	if box.size.y > 0.001:
		var s := height / box.size.y
		var center := box.get_center()
		scene.scale = Vector3.ONE * s
		# After the half turn below, x and z flip sign, so the offset is +center
		scene.position = Vector3(center.x * s, -box.position.y * s, center.z * s)
	scene.rotation.y = PI
	return holder


static func _bounds(n: Node, xf: Transform3D) -> AABB:
	var result := AABB()
	var have := false
	var local := xf
	if n is Node3D:
		local = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		result = local * (n as MeshInstance3D).get_aabb()
		have = true
	for c in n.get_children():
		var b := _bounds(c, local)
		if b.size == Vector3.ZERO and b.position == Vector3.ZERO:
			continue
		result = b if not have else result.merge(b)
		have = true
	return result


static func find_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for c in n.get_children():
		var f := find_player(c)
		if f:
			return f
	return null


## Plays the first animation whose name contains any of the words (idle, walk...).
## Returns true if one was found.
static func play_any(model: Node, words: Array) -> bool:
	var ap := find_player(model)
	if ap == null:
		return false
	for anim_name in ap.get_animation_list():
		var low := String(anim_name).to_lower()
		for w: String in words:
			if low.contains(w):
				var a := ap.get_animation(anim_name)
				if a:
					a.loop_mode = Animation.LOOP_LINEAR
				ap.play(anim_name)
				return true
	return false
