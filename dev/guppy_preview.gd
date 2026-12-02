extends RefCounted
## Dev helper: the in-game Guppy in either form, for lighting checks.

static func spawn(parent: Node3D, _path: String, powered: bool, scale: float = 1.0) -> Node3D:
	var g := GuppyRig.make(parent, 1.33 * scale, "idle", "ground")
	g.add_shadow(0.3)
	g.set_powered(powered)
	g.play("idle")
	return g
