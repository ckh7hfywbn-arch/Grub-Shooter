class_name Gait
extends RefCounted
## Shared locomotion helpers for everyone who walks (player, Raider, Ryder,
## parents, the hunter, the kid).
##
## - Clips play at the speed the body actually moves, so feet don't skate:
##   models/gait_speeds.json says how fast each looping clip carries the body
##   (measured when the clip was built), scaled by the model's size in the world.
## - Directional moves: "walk" becomes "walk_l" / "walk_r" / "walk_back" when a
##   model has those clips and the body moves sideways or backwards.
## - A little hysteresis so a clip doesn't flicker at the boundaries.

const SPEEDS_PATH := "res://models/gait_speeds.json"
static var _speeds: Dictionary = {}
static var _loaded := false


## Every looping locomotion clip a model may have (for CharMat.set_loops).
static func loop_names() -> Array:
	var out := []
	for b in ["walk", "run", "sprint", "aim_walk", "aim_run", "ready_walk"]:
		out.append(b)
		for d in ["_l", "_r", "_back"]:
			out.append(b + d)
	return out


## How fast `clip` of `model` is made to move (m/s at the model's built size),
## or 0.0 when unknown.
static func design_speed(model: String, clip: String) -> float:
	if not _loaded:
		_loaded = true
		if FileAccess.file_exists(SPEEDS_PATH):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SPEEDS_PATH))
			if d is Dictionary:
				_speeds = d
	var m: Variant = _speeds.get(model, {})
	return float((m as Dictionary).get(clip, 0.0)) if m is Dictionary else 0.0


## World meters per model unit (models are scaled to their height on load,
## and some parents scale them again, e.g. the kid at different ages).
static func unit(model_root: Node) -> float:
	if model_root == null:
		return 1.0
	var sk := model_root.find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return 1.0
	return maxf((sk[0] as Node3D).global_basis.get_scale().y, 0.01)


## Playback rate for `clip` moving at `speed` m/s. `fallback` is the design
## speed for clips with no measured speed (older, hand-tuned walks).
static func rate(model: String, clip: String, speed: float, model_root: Node, fallback: float = 0.0,
		lo: float = 0.55, hi: float = 2.0) -> float:
	var ds := design_speed(model, clip) * unit(model_root)
	if ds <= 0.0:
		ds = fallback
	if ds <= 0.0:
		return 1.0
	return clampf(speed / ds, lo, hi)


## Picks the directional version of `base` for a move `local` (x = right,
## y = forward, in the body's own frame). `current` is the clip playing now,
## used so the choice doesn't flicker around 45 degrees.
static func directional(ap: AnimationPlayer, base: String, local: Vector2, current: String = "") -> String:
	if local.length() < 0.05:
		return base
	var aa := absf(rad_to_deg(atan2(local.x, local.y)))   # 0 forward, 90 sideways, 180 back
	# forward below 55 degrees, sideways to 125, back beyond; whichever is
	# playing now keeps 12 extra degrees before it hands over
	var side_from := 55.0
	var back_from := 125.0
	if current == base:
		side_from += 12.0
	elif current == base + "_l" or current == base + "_r":
		side_from -= 12.0
		back_from += 12.0
	elif current == base + "_back":
		back_from -= 12.0
	var pick := base
	if aa > back_from:
		pick = base + "_back"
	elif aa > side_from:
		pick = base + ("_r" if local.x > 0.0 else "_l")
	return pick if ap and ap.has_animation(pick) else base
