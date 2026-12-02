class_name PlayerModel
extends RefCounted
## The rigged player (models/player.glb, built by tools/blender/build_player.py).
## The jacket is its own mesh painted in light greys, so each wardrobe outfit
## dyes it with that outfit's hoodie color. Falls back to the code-built
## PlayerArt if the model is missing.

const HEIGHT := 2.0   # fills the wardrobe frame like the old model


## Builds the player under `parent`, playing `anim` ("pose", "idle", "walk",
## "run"). With `guppy` on, Guppy rides his right shoulder.
static func build(parent: Node3D, outfit: String = "default", guppy: bool = true, anim: String = "pose", outline: float = 2.2) -> Node3D:
	var m := ModelLoader.load_model("player", HEIGHT)
	if m == null:
		return PlayerArt.build(parent, outfit)
	parent.add_child(m)
	var pal: Dictionary = PlayerArt.PALETTES.get(outfit, PlayerArt.PALETTES["default"])
	CharMat.apply(m, outline, {"Jacket": jacket_color(pal.get("hoodie", Color(0.15, 0.15, 0.17)))})
	var ap := ModelLoader.find_player(m)
	if ap:
		CharMat.set_loops(ap, ["idle", "pose", "walk", "run"])
		ap.play(anim)
	if guppy:
		var sk := m.find_children("*", "Skeleton3D", true, false)
		if sk.size() > 0:
			var att := BoneAttachment3D.new()
			att.bone_name = "chest"
			(sk[0] as Skeleton3D).add_child(att)
			var g := GuppyRig.make(att, 0.36, "ride", "ground", outline * 0.8)
			g.name = "ShoulderGuppy"
			# bone space: X his left, Y up the spine, Z out of his front
			g.position = Vector3(-0.255, 0.322, 0.01)
			g.rotation.y = PI
			g.personality = true
	return m


## The jacket mesh is painted near white; the shader multiplies by this.
## Very dark dyes get lifted a touch so the seams and pockets still read.
static func jacket_color(c: Color) -> Color:
	var lum := c.get_luminance()
	if lum < 0.18:
		return c.lerp(Color(0.24, 0.24, 0.27), 0.45)
	return c
