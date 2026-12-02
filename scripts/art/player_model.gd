class_name PlayerModel
extends RefCounted
## The rigged player (models/player.glb, built by tools/blender/build_player.py).
## Every wardrobe piece is its own mesh on one skeleton: tinted pieces
## (Jacket, HairA, HairB, Pants, Boots, Gloves) and pieces that can be
## switched off (Goggles, Shoulder, Knees, Bandolier, Bag). PlayerLook says
## which. Falls back to the code-built PlayerArt if the model is missing.

const HEIGHT := 2.0   # wardrobe framing; in the world he's scaled to eye height
const LOOPS := ["idle", "pose", "walk", "run", "sprint", "aim_idle", "aim_walk", "aim_run",
		"fall", "crouch", "crouch_aim", "crouch_walk"]


## Builds the player under `parent` in a look (a PlayerLook dictionary or an
## old outfit id), playing `anim`. With `guppy` on, Guppy rides his right
## shoulder (reach him with shoulder_guppy()).
static func build(parent: Node3D, look: Variant = "default", guppy: bool = true, anim: String = "pose",
		outline: float = 2.2, height: float = HEIGHT) -> Node3D:
	var lk := PlayerLook.normalize(look)
	var m := ModelLoader.load_model("player", height)
	if m == null:
		return PlayerArt.build(parent, lk.color)
	parent.add_child(m)
	var mats := CharMat.apply(m, outline, PlayerLook.tints(lk))
	m.set_meta("mats", mats)
	apply_look(m, lk)
	var ap := ModelLoader.find_player(m)
	if ap:
		CharMat.set_loops(ap, LOOPS)
		ap.play(anim)
		m.set_meta("ap", ap)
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
