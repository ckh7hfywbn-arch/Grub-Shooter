class_name PlayerModel
extends RefCounted
## The rigged player (models/player.glb, built by tools/blender/build_player.py).
## Every wardrobe piece is its own mesh on one skeleton: tinted pieces
## (Jacket, HairA, HairB, Pants, Boots, Gloves) and pieces that can be
## switched off (Goggles, Shoulder, Knees, Bandolier, Bag). PlayerLook says
## which. Falls back to the code-built PlayerArt if the model is missing.

const HEIGHT := 2.0   # wardrobe framing; in the world he's scaled to eye height
const LOOPS := ["idle", "pose", "walk", "run", "sprint", "aim_idle", "aim_walk", "aim_run",
		"fall", "crouch", "crouch_aim", "crouch_walk", "nervous", "clutch", "hug_guppy", "talk", "ready", "ready_walk"]


## Builds the player under `parent` in a look (a PlayerLook dictionary or an
## old outfit id), playing `anim`. With `guppy` on, Guppy rides his right
## shoulder (reach him with shoulder_guppy()).
static func build(parent: Node3D, look: Variant = "default", guppy: bool = true, anim: String = "pose",
		outline: float = 2.2, height: float = HEIGHT, model: String = "player") -> Node3D:
	var lk := PlayerLook.normalize(look)
	var m := ModelLoader.load_model(model, height)
	if m == null and model != "player":
		m = ModelLoader.load_model("player", height)
	if m == null:
		return PlayerArt.build(parent, lk.color)
	parent.add_child(m)
	var mats := CharMat.apply(m, outline, PlayerLook.tints(lk))
	m.set_meta("mats", mats)
	apply_look(m, lk)
	var ap := ModelLoader.find_player(m)
	if ap:
		CharMat.set_loops(ap, LOOPS + Gait.loop_names())
		ap.play(anim)
		m.set_meta("ap", ap)
	if height >= 1.95:
		add_locket(m, Vector3(-0.015, 0.165, 0.19))
	if guppy:
		var att := attach(m, "chest")
		if att:
			var g := GuppyRig.make(att, 0.36, "ride", "ground", outline * 0.8)
			g.name = "ShoulderGuppy"
			# bone space: X his left, Y up the spine, Z out of his front
			g.position = Vector3(-0.255, 0.322, 0.01)
			g.rotation.y = PI
			g.personality = true
			m.set_meta("guppy", g)
	return m


## Re-dyes and re-equips a built player without rebuilding him.
static func apply_look(m: Node3D, look: Variant) -> void:
	var lk := PlayerLook.normalize(look)
	if not m.has_meta("mats"):
		return
	var mats: Dictionary = m.get_meta("mats")
	var tints := PlayerLook.tints(lk)
	for piece: String in tints:
		if mats.has(piece):
			(mats[piece] as ShaderMaterial).set_shader_parameter("tint", tints[piece])
	var shown := PlayerLook.shown(lk)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if shown.has(n):
			(mi as Node3D).visible = shown[n]


## His own AnimationPlayer (Guppy on his shoulder has another one).
static func anim_player(m: Node3D) -> AnimationPlayer:
	return m.get_meta("ap") if m and m.has_meta("ap") else null


static func shoulder_guppy(m: Node3D) -> GuppyRig:
	return m.get_meta("guppy") if m and m.has_meta("guppy") else null


## A BoneAttachment3D following `bone` (for things that ride on the body).
static func attach(m: Node3D, bone: String) -> BoneAttachment3D:
	var sk := m.find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	(sk[0] as Skeleton3D).add_child(att)
	return att


## Kept for older callers.
static func jacket_color(c: Color) -> Color:
	if c.get_luminance() < 0.18:
		return c.lerp(Color(0.24, 0.24, 0.27), 0.45)
	return c


## The kid in the opening and the ten-year memories: the player rig at a
## younger size, a bigger head, no field gear. `age` 8 to 17.
static func build_kid(parent: Node3D, age: int, anim: String = "idle", guppy: bool = false) -> Node3D:
	# his own clothes at that age: pajamas and Dad's jacket (8-11), Ryder's
	# scarf and goggles (14-17); the adult model is the fallback
	var m := build(parent, "default", guppy, anim, 2.2, kid_height(age), "kid8" if age < 13 else "kid14")
	var ks := KidScale.on(m)
	if ks:
		ks.scales = {"head": lerpf(1.4, 1.05, clampf((age - 8) / 9.0, 0.0, 1.0))}
	var gear := ["Goggles", "Shoulder", "Knees", "Bandolier", "Bag"]
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) in gear:
			(mi as Node3D).visible = false
	add_locket(m)
	# cutscenes move him with tweens: keep his feet in step with the ground
	GaitDriver.attach(m, "kid8" if age < 13 else "kid14")
	return m


## How tall he was at each age (the doorframe marks in the cabin match).
static func kid_height(age: int) -> float:
	if age >= 18:
		return 1.78
	return lerpf(1.22, 1.72, clampf((age - 8) / 9.0, 0.0, 1.0))


static func locket(m: Node3D) -> Node3D:
	var n := m.find_child("Locket", true, false)
	return n.get_child(0) as Node3D if n and n.get_child_count() > 0 else null


## Mom's locket on its cord, resting on his chest. Everyone who wears the
## player model has it: he never takes it off.
static func add_locket(m: Node3D, at: Vector3 = LOCKET_POS) -> Node3D:
	var att := attach(m, "chest")
	if att == null:
		return null
	att.name = "Locket"
	var root := Node3D.new()
	att.add_child(root)
	root.position = at
	var brass := Mat.std(Color(0.78, 0.56, 0.26), 0.35, 0.85)
	var cord := Mat.std(Color(0.12, 0.08, 0.06), 0.9)
	# cord from both sides of the neck down to the pendant
	for sx: float in [-1.0, 1.0]:
		var a := Vector3(sx * 0.07, 0.19, -0.1)
		var b := Vector3(sx * 0.008, 0.012, 0.0)
		var mi := Mat.mesh(root, Mat.cyl(0.004, 0.004, a.distance_to(b), 5), cord, (a + b) * 0.5)
		mi.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	Mat.mesh(root, Mat.cyl(0.036, 0.036, 0.012, 20), brass, Vector3.ZERO, Vector3(90, 0, 0))
	Mat.mesh(root, Mat.torus(0.006, 0.011), brass, Vector3(0, 0.04, 0), Vector3(0, 0, 90))
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	face.mesh = q
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = load("res://textures/locket_symbol.png")
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	fm.metallic = 0.6
	fm.roughness = 0.35
	face.material_override = fm
	face.position = Vector3(0, 0, 0.0065)
	root.add_child(face)
	root.set_meta("face", face)
	return root

const LOCKET_POS := Vector3(0.0, 0.08, 0.2)
