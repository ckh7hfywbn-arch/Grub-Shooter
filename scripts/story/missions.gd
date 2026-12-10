class_name Missions
extends Node
## Training missions from the lab computer. Three at a time; finish all
## three and a fresh set rolls in. Every mission is played out in the woods
## and graded 1-3 stars, which grows your Grub Bond and earns Bond Points.

signal finished(result: Dictionary)

const TYPES := {
	"raider": {"titles": ["RAIDER PATROL", "GRABBER SWEEP", "NORTH WOODS PATROL"],
		"desc": "A Grub Grabber Raider is prowling the woods. Take him down.",
		"stars": ["Defeat the Raider", "Finish above half health", "Finish within %s"], "par": 75.0},
	"targets": {"titles": ["TARGET RUN", "QUICK SHOT COURSE", "TREELINE TARGETS"],
		"desc": "Ryder set up a target course. Knock every target down, fast.",
		"stars": ["Knock down every target", "Accuracy 60% or better", "Finish within %s"], "par": 40.0},
	"rescue": {"titles": ["CAGE BREAK", "GRUB RESCUE", "OPEN THE CAGE"],
		"desc": "A Raider caught a wild Grub. Beat him and set it free.",
		"stars": ["Free the Grub", "Finish above half health", "Finish within %s"], "par": 95.0},
}

# Mission areas in the woods (x, z)
const RAIDER_SPOTS := [Vector2(-4, -46), Vector2(-30, -22), Vector2(22, -38), Vector2(-26, 22), Vector2(30, 8)]
const TARGET_SPOTS := [Vector2(14, -14), Vector2(-18, -6), Vector2(6, -52)]
const RESCUE_SPOTS := [Vector2(-36, -40), Vector2(26, -20), Vector2(-14, 30)]
const ARRIVE_DIST := 32.0
## The story's first encounter: a Raider caging a wild Grub at the north clearing.
const STORY_SPOT := Vector2(-5.0, -49.0)
var last_grub: Node3D    # the Grub you freed in the story encounter

var story: Story
var main: Node
var list: Array = []          # the three current missions
var active: Dictionary = {}   # the one being played
var cage_ready := false

var _beacon: Node3D
var _discs: Array[TrainTarget] = []
var _cage: Node3D
var _cage_grub: Node3D
var _spot := Vector3.ZERO
var _arrived := false
var _clock := 0.0
var _min_health := 100.0
var _shots0 := 0
var _hits := 0
var _stage := ""
var _rng := RandomNumberGenerator.new()


func setup(s: Story) -> void:
	story = s
	main = s.main
	_rng.randomize()
	main.raider.defeated.connect(_on_raider_down)


# ------------------------------------------------------------------ the list

## First set always starts with a Raider fight (that's the story's first job).
func generate(first: bool = false) -> void:
	var kinds := ["raider", "targets", "rescue"]
	if not first:
		kinds.shuffle()
	list = []
	for k: String in kinds:
		var t: Dictionary = TYPES[k]
		var titles: Array = t.titles
		var spots: Array = RAIDER_SPOTS if k == "raider" else (TARGET_SPOTS if k == "targets" else RESCUE_SPOTS)
		var spot_i := 0 if first and k == "raider" else _rng.randi() % spots.size()
		list.append({"type": k, "title": titles[_rng.randi() % titles.size()] if not (first and k == "raider") else "RAIDER PATROL",
				"spot": spot_i, "done": false, "stars": 0})


func all_done() -> bool:
	for m in list:
		if not m.done:
			return false
	return true


static func star_lines(m: Dictionary) -> Array:
	var t: Dictionary = TYPES[m.type]
	var par: float = m.get("par", t.par)
	var lines: Array = (t.stars as Array).duplicate()
	lines[2] = lines[2] % ("%d:%02d" % [int(par) / 60, int(par) % 60])
	return lines


static func description(m: Dictionary) -> String:
	return TYPES[m.type].desc


func is_active() -> bool:
	return not active.is_empty()


# ------------------------------------------------------------------ playing

func start(idx: int) -> void:
	story.ensure_armed_for_fight()
	if is_active():
		abandon()
	active = list[idx]
	active["idx"] = idx
	var spots: Array = RAIDER_SPOTS if active.type == "raider" else (TARGET_SPOTS if active.type == "targets" else RESCUE_SPOTS)
	var sp: Vector2 = spots[int(active.spot) % spots.size()]
	_spot = main.world.ground_point(sp.x, sp.y)
	_arrived = false
	_clock = 0.0
	_min_health = 100.0
	_hits = 0
	_shots0 = main.shots_fired
	cage_ready = false
	_beacon = _make_beacon(_spot)
	match active.type:
		"raider":
			_stage = "fight"
			main.raider.activate(_spot + Vector3(0, 0.3, 0))
		"targets":
			_stage = "targets"
			_build_course()
		"rescue":
			_stage = "fight"
			_build_cage()
			main.raider.activate(_spot + Vector3(3.0, 0.3, 2.0))
	main.hud.banner(active.title, "Mission started", "alert", 2.6)


## The first Raider, as part of the story (not picked from the computer).
## Uses the rescue flow, so completion, stars, bond and rewards work as usual.
func start_story() -> void:
	story.ensure_armed_for_fight()
	if is_active():
		abandon()
	active = {"type": "rescue", "title": "FIRST CONTACT", "story": true, "idx": -1, "par": 150.0}
	_spot = main.world.ground_point(STORY_SPOT.x, STORY_SPOT.y)
	_arrived = false
	_clock = 0.0
	_min_health = 100.0
	_hits = 0
	_shots0 = main.shots_fired
	cage_ready = false
	last_grub = null
	_beacon = null
	_stage = "stalk"
	_build_cage(1)
	var r: Raider = main.raider
	r.activate(_spot + Vector3(-0.2, 0.3, 1.25))
	r.scripted = true
	r.tutorial = true
	r.leash = 11.0


func is_story() -> bool:
	return is_active() and bool(active.get("story", false))


## The reveal is over: he's seen you.
func begin_fight() -> void:
	story.ensure_armed_for_fight()
	if not is_story() or _stage != "stalk":
		return
	_stage = "fight"
	_arrived = true
	var r: Raider = main.raider
	r.scripted = false
	r._engage()


func abandon() -> void:
	_cleanup()
	active = {}
	story.ui.set_objective("")


func on_player_respawn() -> void:
	if is_story() and _stage == "fight":
		# back at the treeline; he's licked his wounds a little, still a fight
		var r: Raider = main.raider
		var hp := r.health
		r.activate(_spot + Vector3(-0.2, 0.3, 1.25))
		r.tutorial = true
		r.leash = 11.0
		r.health = maxf(hp, r.max_health * 0.6)
		main.hud.enemy = r.health / r.max_health
		return
	if is_active() and _stage == "fight":
		# The Raider heals up and goes back to his post
		var off := Vector3(3.0, 0.3, 2.0) if active.type == "rescue" else Vector3(0, 0.3, 0)
		main.raider.activate(_spot + off)
	elif not main.raider.alive:
		main.raider.park()


func _process(dt: float) -> void:
	if not is_active():
		return
	var p: Player = main.player
	var d := p.global_position.distance_to(_spot)
	if not _arrived and d < ARRIVE_DIST and story.place == "woods":
		_arrived = true
		main.sfx.play("alert", -8.0, 0.0)
	if _arrived:
		_clock += dt
		_min_health = minf(_min_health, p.health)
	if _beacon:
		_beacon.visible = not _arrived or _stage == "free"
	if _stage == "stalk":
		return
	var where := "" if _arrived or story.place != "woods" else "  ·  %dm" % int(d)
	var goal := ""
	match _stage:
		"fight":
			goal = "Defeat the Raider"
		"targets":
			goal = "Knock down the targets  (%d/%d)" % [_hits, _discs.size()]
		"free":
			goal = "Free the caged Grub"
		"done":
			goal = "Mission complete"
	var clock := "  ·  %d:%02d" % [int(_clock) / 60, int(_clock) % 60] if _arrived else ""
	if story.place != "woods":
		goal = active.title + ": head outside"
	story.ui.set_objective(goal + where + clock)


func _on_raider_down() -> void:
	if not is_active() or not (_stage == "fight" or (_stage == "stalk" and is_story())):
		return
	if active.type == "rescue":
		_stage = "free"
		cage_ready = true
		main.hud.set_hint("Open the cage and let the Grub go")
	else:
		get_tree().create_timer(1.4).timeout.connect(_complete)


func free_grub() -> void:
	if _stage != "free":
		return
	_stage = "done"
	cage_ready = false
	main.hud.set_hint("")
	if is_story():
		_free_story_grub()
		return
	# Door swings open, the Grub hops out, looks back, and bolts for the trees
	var door: Node3D = _cage.get_node("Door")
	var tw := create_tween()
	tw.tween_property(door, "rotation:y", -1.9, 0.35).set_trans(Tween.TRANS_BACK)
	main.sfx.play("lockin", -2.0)
	var g := _cage_grub
	var pp: Vector3 = (main.player as Node3D).global_position
	var away: Vector3 = (g.global_position - pp) * Vector3(1, 0, 1)
	var run_to: Vector3 = g.global_position + away.normalized() * 14.0
	var hop := create_tween()
	hop.tween_interval(0.35)
	hop.tween_property(g, "position", g.position + Vector3(0, 0.5, 0.9), 0.25).set_ease(Tween.EASE_OUT)
	hop.tween_property(g, "position", g.position + Vector3(0, 0.0, 1.5), 0.2).set_ease(Tween.EASE_IN)
	hop.tween_callback(func():
		g.look_at(Vector3(pp.x, g.global_position.y, pp.z))
		main.sfx.guppy("happy", true, -2.0))
	hop.tween_interval(0.6)
	hop.tween_property(g, "global_position", run_to, 1.4)
	hop.tween_property(g, "scale", Vector3.ZERO, 0.3)
	main.hud.banner("GRUB FREED", "Back to the wild", "victory", 2.6)
	get_tree().create_timer(2.8).timeout.connect(_complete)


## The story Grub doesn't run: it hops out, looks at you, and stays.
func _free_story_grub() -> void:
	var door: Node3D = _cage.get_node("Door")
	var tw := create_tween()
	tw.tween_property(door, "rotation:y", -1.9, 0.35).set_trans(Tween.TRANS_BACK)
	main.sfx.play_at("cage_slam", _cage.global_position, -6.0)
	var g := _cage_grub
	last_grub = g
	var pp: Vector3 = (main.player as Node3D).global_position
	var toward: Vector3 = (pp - g.global_position) * Vector3(1, 0, 1)
	var out: Vector3 = g.global_position + toward.normalized() * 1.5
	var hop := create_tween()
	hop.tween_interval(0.35)
	hop.tween_property(g, "global_position", (g.global_position + out) * 0.5 + Vector3(0, 0.5, 0), 0.25).set_ease(Tween.EASE_OUT)
	hop.tween_property(g, "global_position", out, 0.2).set_ease(Tween.EASE_IN)
	hop.tween_callback(func():
		g.look_at(Vector3(pp.x, g.global_position.y, pp.z))
		main.sfx.play_at("wild_squeak", g.global_position, -2.0))
	main.hud.banner("GRUB FREED", "It isn't running", "victory", 2.6)
	get_tree().create_timer(1.6).timeout.connect(_complete)


func _on_disc(_t: TrainTarget) -> void:
	_hits += 1
	main.sfx.play("ui_tick", -4.0)
	if _hits >= _discs.size():
		_stage = "done"
		get_tree().create_timer(0.8).timeout.connect(_complete)


func _complete() -> void:
	if not is_active():
		return
	var stars := 1
	var checks := [true, false, false]
	var par: float = active.get("par", TYPES[active.type].par)
	if active.type == "targets":
		var shots := maxi(main.shots_fired - _shots0, 1)
		checks[1] = float(_hits) / shots >= 0.6
	else:
		checks[1] = _min_health > 50.0
	checks[2] = _clock <= par
	stars = 1 + int(checks[1]) + int(checks[2])
	var bp := stars * 10 + (5 if active.type != "targets" else 0)
	var m: Dictionary = list[int(active.idx)] if int(active.idx) >= 0 else active.duplicate()
	m.done = true
	m.stars = stars
	var result := {"story": bool(active.get("story", false)), "title": active.title, "type": active.type, "stars": stars, "checks": checks,
			"time": _clock, "bond": float(stars), "bp": bp, "lines": star_lines(m)}
	_cleanup()
	active = {}
	story.ui.set_objective("")
	finished.emit(result)


func _cleanup() -> void:
	for d in _discs:
		if is_instance_valid(d):
			d.queue_free()
	_discs.clear()
	if _cage and is_instance_valid(_cage):
		var c := _cage
		get_tree().create_timer(4.0).timeout.connect(func():
			if is_instance_valid(c):
				c.queue_free())
	_cage = null
	if _beacon and is_instance_valid(_beacon):
		_beacon.queue_free()
	_beacon = null
	if main.raider.alive and main.raider.visible:
		main.raider.park()
	main.hud.enemy_reset()
	cage_ready = false


func cage_pos() -> Vector3:
	return _cage.global_position if _cage else Vector3(0, -999, 0)


# ------------------------------------------------------------------ props

func _make_beacon(at: Vector3) -> Node3D:
	var b := Node3D.new()
	main.add_child(b)
	b.global_position = at
	var col := Color(1.0, 0.66, 0.2)
	var beam := Mat.mesh(b, Mat.cyl(0.35, 0.6, 60.0, 12), Mat.additive(Color(col, 0.18)), Vector3(0, 30.0, 0))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Mat.mesh(b, Mat.torus(1.2, 1.5, 24), Mat.additive(Color(col, 0.5)), Vector3(0, 0.2, 0))
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 2.0
	l.omni_range = 8.0
	l.position = Vector3(0, 2.0, 0)
	b.add_child(l)
	return b


func _build_course() -> void:
	_discs.clear()
	for i in 8:
		var a := TAU * float(i) / 8.0 + _rng.randf_range(-0.2, 0.2)
		var r := _rng.randf_range(4.0, 9.0)
		var x := _spot.x + cos(a) * r
		var z := _spot.z + sin(a) * r
		var t := TrainTarget.make(main, "disc", main.world.ground_point(x, z))
		t.rotation.y = atan2(_spot.x - x, _spot.z - z) + PI
		t.hit_once.connect(_on_disc)
		_discs.append(t)
		get_tree().create_timer(0.1 * i).timeout.connect(t.pop_up)


func _build_cage(color_i: int = -1) -> void:
	_cage = Node3D.new()
	main.add_child(_cage)
	_cage.global_position = _spot
	var iron := Mat.std(Color(0.25, 0.22, 0.2), 0.5, 0.7)
	var rust := Mat.std(Color(0.55, 0.28, 0.12), 0.6, 0.4)
	Mat.mesh(_cage, Mat.box(Vector3(1.3, 0.12, 1.3)), rust, Vector3(0, 0.06, 0))
	Mat.mesh(_cage, Mat.box(Vector3(1.3, 0.1, 1.3)), rust, Vector3(0, 1.3, 0))
	# Bars on three sides; the front (-Z) is the door
	for k in 5:
		var t := -0.56 + k * 0.28
		for bp: Vector3 in [Vector3(0.62, 0, t), Vector3(-0.62, 0, t), Vector3(t, 0, 0.62)]:
			Mat.mesh(_cage, Mat.cyl(0.025, 0.025, 1.2, 6), iron, bp + Vector3(0, 0.68, 0))
	var door := Node3D.new()
	door.name = "Door"
	door.position = Vector3(-0.62, 0, -0.62)
	_cage.add_child(door)
	for k in 5:
		Mat.mesh(door, Mat.cyl(0.025, 0.025, 1.2, 6), iron, Vector3(0.06 + k * 0.29, 0.68, 0))
	Mat.mesh(door, Mat.box(Vector3(1.24, 0.06, 0.06)), rust, Vector3(0.62, 0.7, 0))
	var cols := [[Color(0.42, 0.28, 0.22), Color(1.0, 0.4, 0.55)], [Color(0.25, 0.5, 0.62), Color(0.5, 1.0, 1.0)],
			[Color(0.62, 0.4, 0.18), Color(1.0, 0.82, 0.4)], [Color(0.2, 0.45, 0.3), Color(0.4, 1.0, 0.5)]]
	var c: Array = cols[color_i if color_i >= 0 else _rng.randi() % cols.size()]
	_cage_grub = GrubModel.build(_cage, c[0], c[1], false, 1.8)
	_cage_grub.scale = Vector3.ONE * 1.1
	_cage_grub.position = Vector3(0, 0.15, 0)
	var sc := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.3, 1.4, 1.3)
	sc.shape = bs
	sc.position = Vector3(0, 0.7, 0)
	var body := StaticBody3D.new()
	body.add_child(sc)
	_cage.add_child(body)
