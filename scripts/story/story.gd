class_name Story
extends Node
## Runs the opening: tunnel backstory -> your room in Ryder's cabin ->
## tutorial -> first Raider fight -> bring the loot home.
## After that the cabin is a hub you can come back to any time.

signal interacted(id: String)
signal acted(id: String)

const HOME_OFF := Vector3(2000, 0, 0)
const INTRO_OFF := Vector3(1000, 0, 0)
const LAB_OFF := Vector3(3000, 0, 0)
const SAVE_PATH := "user://story.json"
const LOOT := [
	{"id": "scrap", "name": "Scrap Bundle", "color": Color(1.0, 0.6, 0.2)},
	{"id": "shard", "name": "Glow Shard", "color": Color(0.7, 0.35, 1.0)},
	{"id": "lock", "name": "Cage Lock", "color": Color(0.5, 0.9, 1.0)},
]

var main: Node
var ui: StoryUI
var home: Home
var lab: Lab
var capsules := 0
var place := "woods"
var intro: IntroSet
var wardrobe: Wardrobe
var cut_cam: Camera3D
var outfit := "default"
var look := PlayerLook.defaults()
var done := false
var grubs: Dictionary = GrubData.fresh()
var arsenal_unlocked := false
var missions: Missions
var computer: LabComputer
var mission_list_saved: Array = []
signal mission_wrapped(result: Dictionary)
var carried: Dictionary = {}
var stash: Dictionary = {}
var inside := false
var auto_test := false
var door_open := true

var _look := Vector3.ZERO
var _cutscene := false
var _busy := false
var _prompt_id := ""
var _loot_nodes: Dictionary = {}
var _loot_seq := 0
var _raw_target := ""
var _t := 0.0


func setup(m: Node) -> void:
	main = m
	load_save()
	main.player.set_outfit(outfit)
	main.player.set_look(look)
	ui = StoryUI.new()
	ui.touch_mode = not main.pc_mode
	add_child(ui)
	ui.set_fade(0.0)
	wardrobe = Wardrobe.new()
	add_child(wardrobe)
	cut_cam = Camera3D.new()
	cut_cam.fov = 62.0
	cut_cam.far = 200.0
	add_child(cut_cam)
	Look.add_outline(cut_cam)
	home = Home.new()
	home.position = HOME_OFF
	main.add_child(home)
	home.build()
	lab = Lab.new()
	lab.position = LAB_OFF
	main.add_child(lab)
	lab.build()
	missions = Missions.new()
	add_child(missions)
	missions.setup(self)
	if mission_list_saved.size() == 3:
		missions.list = mission_list_saved
	else:
		missions.generate(true)
	missions.finished.connect(_on_mission_finished)
	computer = LabComputer.new()
	computer.story = self
	add_child(computer)
	main.raider.park()
	interacted.connect(_dispatch)
	main.raider.defeated.connect(func():
		var at: Vector3 = main.raider.global_position
		get_tree().create_timer(2.0).timeout.connect(func(): _spawn_loot(at)))


# ------------------------------------------------------------------ save

func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		done = bool(d.get("done", false))
		arsenal_unlocked = bool(d.get("arsenal", false))
		var gs: Variant = d.get("grubs", null)
		if gs is Dictionary and (gs as Dictionary).has("guppy"):
			var base := GrubData.fresh()
			for k in base.guppy:
				if not (gs.guppy as Dictionary).has(k):
					gs.guppy[k] = base.guppy[k]
			grubs = gs
		var ml: Variant = d.get("missions", [])
		if ml is Array:
			mission_list_saved = ml
		outfit = str(d.get("outfit", "default"))
		look = PlayerLook.normalize(d.get("look", outfit))
		outfit = look.color
		var st: Variant = d.get("stash", {})
		if st is Dictionary:
			stash = st


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"done": done, "arsenal": arsenal_unlocked, "grubs": grubs,
				"missions": missions.list if missions else [], "outfit": outfit, "look": look, "stash": stash}))


# ------------------------------------------------------------------ flow

func run(skip_to_hub: bool = false) -> void:
	ui.set_fade(1.0)
	var p: Player = main.player
	p.armed = false
	p.frozen = true
	p.apply_grub(grubs.guppy)
	p.power = 0.0
	main.hud.power = 0.0
	p.viewmodel.visible = done or skip_to_hub
	main.hud.visible = false
	if done or skip_to_hub:
		await _enter_home_free()
		return
	await _run_intro()
	await _wake_and_tutorial()


## Dev: just the hub cutscenes (handoff, lab tour, debrief), for a movie.
func hub_movie() -> void:
	await get_tree().create_timer(1.5).timeout
	main.world.set_mood("day")
	_to_home(home.bed_pos + Vector3(1.9, 0, 0.2), -0.27)
	main.player.frozen = true
	await _blaster_handoff()
	await _lab_tour()
	_to_home(home.ryder_pos + Vector3(-0.1, 0, -1.6), 0.0)
	await _home_debrief()
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func _enter_home_free() -> void:
	main.hud.visible = true
	main.player.armed = true
	main.player.set_drawn(true)
	_to_home(home.bed_pos + Vector3(1.9, 0, 0), PI * 0.5)
	main.player.cam.make_current()
	ui.set_objective("")
	if not GrubData.burst_unlocked(grubs.guppy):
		ui.set_objective("Check the lab computer for training missions")
	arsenal_unlocked = true
	await ui.fade_to(0.0, 0.6)
	main.player.frozen = false
	await _hub_loop("")


func _run_intro() -> void:
	main.world.set_mood("night")   # the drop-off happens at night
	intro = IntroSet.new()
	intro.position = INTRO_OFF
	main.add_child(intro)
	intro.build()
	cut_cam.position = INTRO_OFF + Vector3(3.5, 1.1, 6.5)
	_look = INTRO_OFF + Vector3(0, 1.0, 1.0)
	cut_cam.look_at(_look)
	cut_cam.make_current()
	_cutscene = true
	ui.fade_to(1.0, 0.0)
	ui.letterbox(true)
	ui.set_skippable(true)

	# Each scene sets up its own actors, so skipping one (TAB / tap) just moves
	# on to the next; skipping twice in a row skips the whole opening.
	var steps: Array[Callable] = [_s1_lantern, _s2_lights, _s3_ryder, _s4_years]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--introfrom="):
			var k := clampi(int(a.trim_prefix("--introfrom=")) - 1, 0, 3)
			_intro_reset()
			if k >= 1:
				var lk0 := PlayerModel.locket(intro.kid)
				if lk0:
					lk0.visible = true
			steps = steps.slice(k)
		if a.begins_with("--introto="):
			var n := clampi(int(a.trim_prefix("--introto=")), 1, 4)
			steps = steps.slice(0, n - (4 - steps.size()))
	for st in steps:
		if ui.skip_all:
			break
		ui.skipping = false
		await st.call()
		if ui.skipping and not ui.skip_all:
			ui.set_fade(1.0)
			ui.white(0.0, 0.0)

	ui.skipping = true
	await ui.fade_to(1.0, 0.0)
	ui.white(0.0, 0.0)
	_montage_clear()
	ui.letterbox(false)
	ui.set_skippable(false)
	ui.skipping = false
	_music("", "")
	intro.queue_free()
	intro = null
	await ui.title_card("TEN YEARS LATER", 2.0)


# --------------------------------------------------------------- opening helpers

func _music(track: String, amb: String) -> void:
	var m := main.get_node_or_null("Music")
	if m:
		m.forced = track
		m.forced_amb = amb


## Camera to `pos` looking at `look`, over `secs` (0 = cut). Returns the tween.
var _drift: Tween


func _cam(pos: Vector3, look: Vector3, secs: float = 0.0, trans := Tween.TRANS_SINE, fov: float = 62.0) -> Tween:
	cut_cam.fov = fov
	if _drift and _drift.is_valid():
		_drift.kill()
	if secs <= 0.0 or ui.skipping:
		cut_cam.position = pos
		_look = look
		cut_cam.look_at(_look)
		# no locked-off shots: every cut keeps creeping in, slowly, until the next one
		if not ui.skipping:
			var d := look - pos
			var creep := pos + d.normalized() * minf(d.length() * 0.07, 0.35) + Vector3(0, 0.02, 0)
			_drift = create_tween()
			_drift.tween_property(cut_cam, "position", creep, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		return null
	var tw := create_tween().set_parallel(true)
	_drift = tw
	tw.tween_property(cut_cam, "position", pos, secs).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_look", look, secs).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	return tw


func _fov(v: float, secs: float = 0.0) -> void:
	if secs <= 0.0 or ui.skipping:
		cut_cam.fov = v
		return
	create_tween().tween_property(cut_cam, "fov", v, secs).set_trans(Tween.TRANS_SINE)


## Where a character's head is right now (the "head" bone), in world space.
func _head(n: Node3D) -> Vector3:
	var sk := n.find_children("*", "Skeleton3D", true, false)
	if not sk.is_empty():
		var k: Skeleton3D = sk[0]
		var i := k.find_bone("head")
		if i >= 0:
			return k.global_transform * (k.get_bone_global_pose(i).origin + Vector3(0, 0.07, 0))
	return n.global_position + Vector3(0, 1.5, 0)


## The way a character faces (parents and hunters face +Z, everyone else -Z).
func _facing(n: Node3D) -> Vector3:
	var f := n.global_basis.z * (1.0 if n is ParentModel else -1.0)
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


## A face close-up: the camera sits `ang` degrees off the way they face (+ to
## their left), `dist` metres from their head, a touch below eye line.
func _cu(n: Node3D, ang: float, dist: float = 2.4, secs: float = 0.0, lift: float = -0.04) -> Tween:
	# shot from outside the group on a long lens, so nobody standing close by
	# ends up between the camera and the face
	var h := _head(n)
	var dir := _facing(n).rotated(Vector3.UP, deg_to_rad(ang))
	return _cam(h + dir * dist + Vector3(0, lift + 0.05, 0), h + Vector3(0, -0.05, 0), secs, Tween.TRANS_SINE, 24.0)


## A waist-up medium shot of one character.
func _med(n: Node3D, ang: float, dist: float = 1.9, secs: float = 0.0) -> Tween:
	var h := _head(n)
	var dir := _facing(n).rotated(Vector3.UP, deg_to_rad(ang))
	return _cam(h + dir * dist * 1.6 + Vector3(0, -0.12, 0), h + Vector3(0, -0.32, 0), secs, Tween.TRANS_SINE, 40.0)


## Two characters side on: the camera sits off to one side of the line between them.
func _two(a: Node3D, b: Node3D, side: float = 1.0, dist: float = 2.4, height: float = 0.0, secs: float = 0.0) -> Tween:
	var ha := _head(a)
	var hb := _head(b)
	var mid := (ha + hb) * 0.5
	var line := hb - ha
	line.y = 0.0
	var perp := Vector3(line.z, 0, -line.x).normalized() * side
	return _cam(mid + perp * dist + Vector3(0, height, 0), mid + Vector3(0, -0.15, 0), secs)


## A slow arc around two characters for a whole exchange: one continuous
## shot instead of a cut on every line. Not awaited; the next _cam ends it.
func _orbit(a: Node3D, b: Node3D, side: float = 1.0, dist: float = 2.4, height: float = 0.1, arc: float = 24.0, secs: float = 10.0, fov: float = 44.0) -> void:
	var ha := _head(a)
	var hb := _head(b)
	var mid := (ha + hb) * 0.5 + Vector3(0, -0.12, 0)
	var line := hb - ha
	line.y = 0.0
	var perp := Vector3(line.z, 0, -line.x).normalized() * side
	_cam(mid + perp.rotated(Vector3.UP, deg_to_rad(-arc * 0.5)) * dist + Vector3(0, height, 0), mid, 0.0, Tween.TRANS_SINE, fov)
	if ui.skipping:
		return
	if _drift and _drift.is_valid():
		_drift.kill()
	_drift = create_tween()
	_drift.tween_method(func(t: float):
		cut_cam.position = mid + perp.rotated(Vector3.UP, deg_to_rad(-arc * 0.5 + arc * t)) * (dist - 0.25 * t) + Vector3(0, height, 0)
		_look = mid, 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _cam_wait(pos: Vector3, look: Vector3, secs: float, fov: float = 62.0) -> void:
	var tw := _cam(pos, look, secs, Tween.TRANS_SINE, fov)
	if tw:
		await _tw(tw)


## Turn a figure toward a point. Parents/hunters face +Z, Ryder and the kid face -Z.
func _face(n: Node3D, target: Vector3, secs: float = 0.0) -> void:
	var d := target - n.global_position
	var yaw := atan2(d.x, d.z)
	if not (n is ParentModel):
		yaw += PI
	if secs <= 0.0 or ui.skipping:
		n.rotation.y = yaw
		return
	var cur := n.rotation.y
	yaw = cur + wrapf(yaw - cur, -PI, PI)
	create_tween().tween_property(n, "rotation:y", yaw, secs).set_trans(Tween.TRANS_SINE)


func _move(n: Node3D, to: Vector3, secs: float) -> Tween:
	if ui.skipping:
		n.position = to
		return null
	var tw := create_tween()
	tw.tween_property(n, "position", to, secs).set_trans(Tween.TRANS_LINEAR)
	return tw


func _kid_anim(clip: String) -> void:
	var ap := PlayerModel.anim_player(intro.kid)
	if ap and ap.has_animation(clip):
		ap.play(clip, 0.35)


func _sfx(n: String, at: Variant = null, db: float = 0.0) -> void:
	if ui.skipping or main.sfx == null:
		return
	if at is Vector3:
		main.sfx.play_at(n, at, db)
	else:
		main.sfx.play(n, db)


## Everything in the opening set back to where Scene 1 starts.
func _intro_reset() -> void:
	var o := INTRO_OFF
	for who: Node3D in [intro.mom, intro.dad]:
		who.visible = true
		if who is ParentModel:
			(who as ParentModel).pose = "idle"
			(who as ParentModel).talking = false
	intro.mom.position = Vector3(-0.55, 0, 1.05)
	intro.dad.position = Vector3(0.78, 0, 0.9)
	intro.mom.rotation.y = 0.0
	intro.dad.rotation.y = 0.0
	intro.kid.visible = true
	intro.kid.position = IntroSet.KID
	intro.kid.rotation.y = 0.0
	_kid_anim("idle")
	if intro.kid_guppy:
		intro.kid_guppy.visible = true
		intro.kid_guppy.rotation.y = PI
	intro.guppy.visible = false
	var lk := PlayerModel.locket(intro.kid)
	if lk:
		lk.visible = false
	intro.lantern_root.visible = true
	intro.lantern_light.light_energy = 2.4
	intro.lantern_glow.emission_energy_multiplier = 3.0
	intro.kid_light.light_energy = 0.0
	if intro.dad_lamp:
		intro.dad_lamp.visible = false
	intro.set_beams(0.0)
	for i in intro.hunters.size():
		var h := intro.hunters[i]
		h.visible = true
		h.position = Vector3(-25.0 - i * 2.0, 0, -13.0 + i * 1.3 - (i % 2) * 1.4)
		h.rotation.y = atan2(-1.0, 2.4)
		if h is ParentModel:
			(h as ParentModel).pose = "search"
	intro.rock.visible = false
	cut_cam.fov = 62.0
	intro.ryder.visible = false
	if intro.ryder is RyderModel:
		(intro.ryder as RyderModel).kneeling = false
	intro.clip.visible = false
	intro.ryder_head_light.light_energy = 0.0
	var ks := KidScale.on(intro.ryder)
	if ks:
		ks.scales = {"grub": 1.0}
	cut_cam.position = o + Vector3(3.5, 1.1, 6.5)


# --------------------------------------------------------------- scene 1: the lantern

func _s1_lantern() -> void:
	var o := INTRO_OFF
	_intro_reset()
	var K := o + IntroSet.KID
	var kid := intro.kid
	var mom: ParentModel = intro.mom if intro.mom is ParentModel else null
	var dad: ParentModel = intro.dad if intro.dad is ParentModel else null
	_music("intro", "amb_woods")
	await ui.title_card("Eight years old. The edge of the Glow Woods.", 2.4)
	# establishing: a slow push through the glow-caps toward the family at the lantern
	var push := _cam(o + Vector3(1.9, 1.25, 5.0), o + Vector3(0.1, 1.05, 1.6), 5.5)
	ui.fade_to(0.0, 1.8)
	await _wait(3.4)
	# Guppy goes stiff and stares into the woods; the critters go quiet; the kid startles
	if push:
		push.kill()
	if intro.kid_guppy:
		intro.kid_guppy.one_shot("anticipate", true)
		create_tween().tween_property(intro.kid_guppy, "rotation:y", PI + 1.1, 0.25)
	_sfx("guppy_alarm", null, -4.0)
	_kid_shot("flinch", "nervous")
	_music("intro", "none")
	_cam(o + Vector3(-0.5, 1.0, 1.75), K + Vector3(0.0, 1.0, 0.0), 0.0, Tween.TRANS_SINE, 48.0)
	await _wait(1.7)
	# far off between the trees: a team of masked figures, torches raised
	_music("hunt", "none")
	_hunter_patrol()
	create_tween().tween_method(intro.set_beams, 0.0, 1.0, 1.6)
	_cam(o + Vector3(-0.9, 1.15, 3.0), o + Vector3(-26.0, 1.4, -11.0), 0.0, Tween.TRANS_SINE, 26.0)
	await _cam_wait(o + Vector3(-1.0, 1.15, 2.8), o + Vector3(-26.5, 1.35, -9.5), 3.8, 26.0)
	# Dad sees Guppy first, then the lights
	_face(intro.dad, o + Vector3(-26, 0, -10), 0.5)
	await _wait(0.6)
	_med(intro.dad, -55, 1.6)
	await ui.say("DAD", "They're here. Sooner than we thought.")
	# Mom steps in close and kneels to his height
	_face(intro.mom, K, 0.3)
	_two(intro.mom, kid, -1.0, 2.6, 0.1)
	await _tw_or(_move(intro.mom, Vector3(-0.18, 0, 1.7), 0.9))
	_face(intro.mom, K, 0.25)
	if mom:
		mom.pose = "kneel"
	await _wait(1.3)
	# one slow arc around Mom and the kid for the whole exchange
	_orbit(intro.mom, kid, -1.0, 2.5, 0.12, 28.0, 11.0)
	await ui.say("MOM", "Hey. Look at me, sweetheart. Just me.")
	if intro.kid_guppy:
		intro.kid_guppy.release("ride")
	await ui.say("YOU", "What are those lights?")
	await ui.say("MOM", "People who want something that isn't theirs.")
	# Dad comes in, kneels, a hand on the kid's shoulder
	_face(intro.dad, K, 0.3)
	_two(intro.dad, kid, 1.0, 2.5, 0.1)
	await _tw_or(_move(intro.dad, Vector3(0.78, 0, 1.85), 0.9))
	_face(intro.dad, K, 0.25)
	if dad:
		dad.pose = "shoulder"
	await _wait(1.3)
	_orbit(intro.dad, kid, 1.0, 2.6, 0.1, 22.0, 9.0)
	await ui.say("DAD", "This is Guppy. He's yours now. You two look after each other.")
	_kid_anim("hug_guppy")
	await ui.say("YOU", "Why can't I come with you?")
	# the line that matters: in close
	_cu(intro.dad, -25)
	await ui.say("DAD", "Because they can't find you. Not you.")
	# Dad gets up and steps back to keep watch on the lights
	if dad:
		dad.pose = "idle"
	_kid_anim("nervous")
	get_tree().create_timer(1.3).timeout.connect(func():
		if intro and is_instance_valid(intro) and not ui.skipping:
			_face(intro.dad, o + Vector3(0.95, 0, 1.15), 0.3)
			var back_tw := _move(intro.dad, Vector3(0.95, 0, 1.15), 1.0)
			if back_tw:
				back_tw.finished.connect(func(): _face(intro.dad, o + Vector3(-20, 0, -7), 0.8)))
	# Mom lifts the locket off her own neck and over his head
	if mom:
		mom.pose = "give"
	_two(intro.mom, kid, -1.0, 1.9, 0.05)
	await _wait(1.5)
	var lk := PlayerModel.locket(kid)
	if lk:
		lk.visible = true
		lk.scale = Vector3.ONE * 0.01
		create_tween().tween_property(lk, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK)
	await _wait(0.8)
	# insert: the locket on his chest, his face above it
	if lk:
		var lp := lk.global_position
		var f := _facing(kid).rotated(Vector3.UP, deg_to_rad(-38))
		_cam(lp + f * 0.62 + Vector3(0, 0.14, 0), lp + Vector3(0, 0.16, 0))
		await _cam_wait(lp + f * 0.46 + Vector3(0, 0.1, 0), lp + Vector3(0, 0.12, 0), 2.0)
	await ui.say("MOM", "Never take this off or give it to anyone.")
	_kid_anim("clutch")
	_orbit(intro.mom, kid, -1.0, 2.1, 0.08, 20.0, 8.0)
	await ui.say("YOU", "What is it?")
	await ui.say("MOM", "Something you'll understand when you're older.")
	_face(intro.dad, K, 0.4)
	await _wait(0.2)
	_med(intro.dad, -35)
	await ui.say("DAD", "Stay by the lantern. Whatever you hear tonight, you stay put.")
	_cu(kid, 90)
	await ui.say("YOU", "Are you coming back?")
	# she pulls him into a hug; a long pause; she doesn't promise
	if mom:
		mom.pose = "hug"
	_kid_anim("idle")
	_two(intro.mom, kid, -1.0, 2.1, 0.15)
	await _tw_or(_two(intro.mom, kid, -1.0, 1.6, 0.1, 2.6))
	await ui.say("MOM", "We love you. Don't ever forget that.")


## The hunters move through the trees as a spread team, torches raised. The
## lead stops and signals; the others freeze, too still; then all scan.
func _hunter_patrol() -> void:
	var hs := intro.hunters
	var tw := create_tween().set_parallel(true)
	for i in hs.size():
		var h := hs[i]
		if h is ParentModel:
			(h as ParentModel).pose = "search"
		var to := h.position + Vector3(-1.0, 0, 2.4) + Vector3(-0.15 * i, 0, 0.1 * i)
		h.rotation.y = atan2(-1.0, 2.4)
		tw.tween_property(h, "position", to, 4.2 + i * 0.25).set_delay(i * 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(5.4).timeout
	if intro == null or not is_instance_valid(intro) or ui.skipping:
		return
	if hs[0] is ParentModel:
		(hs[0] as ParentModel).gesture("signal")
	for i in range(1, hs.size()):
		if hs[i] is ParentModel:
			(hs[i] as ParentModel).pose = "still"
	await get_tree().create_timer(4.5).timeout
	if intro == null or not is_instance_valid(intro) or ui.skipping:
		return
	for h in hs:
		if h is ParentModel:
			(h as ParentModel).pose = "search"
		_face(h, INTRO_OFF + Vector3(-40.0, 0, 2.0) + Vector3(0, 0, randf_range(-6.0, 6.0)), 1.6)


func _tw_or(tw: Tween) -> void:
	if tw:
		await _tw(tw)


## A kid one-shot (flinch) and the loop he settles into after it.
func _kid_shot(clip: String, after: String) -> void:
	_kid_anim(clip)
	var ap := PlayerModel.anim_player(intro.kid)
	if ap == null or not ap.has_animation(clip):
		return
	await get_tree().create_timer(maxf(ap.get_animation(clip).length - 0.25, 0.1)).timeout
	if intro and is_instance_valid(intro) and ap.current_animation == clip:
		_kid_anim(after)


# --------------------------------------------------------------- scene 2: the lights pass

func _s2_lights() -> void:
	var o := INTRO_OFF
	var K := o + IntroSet.KID
	var mom: ParentModel = intro.mom if intro.mom is ParentModel else null
	var dad: ParentModel = intro.dad if intro.dad is ParentModel else null
	if intro.kid_guppy:
		intro.kid_guppy.visible = true
	var lk := PlayerModel.locket(intro.kid)
	if lk:
		lk.visible = true
		lk.scale = Vector3.ONE
	intro.set_beams(1.0)
	_music("hunt", "none")
	ui.set_fade(0.0)
	# they stand back up, low and quiet
	for who in [mom, dad]:
		if who:
			who.pose = "idle"
	_kid_anim("clutch")
	_cam(o + Vector3(1.9, 1.2, 4.4), o + Vector3(0.2, 1.1, 1.5))
	await _wait(1.3)
	_face(intro.dad, intro.mom.global_position, 0.5)
	await _wait(0.3)
	_orbit(intro.dad, intro.mom, 1.0, 2.6, 0.2, 16.0, 5.0, 40.0)
	await ui.say("DAD", "Let's give them something to chase.")
	# they slip off the OTHER way: south-west, away from the lights and the kid
	var side := Vector3(-7.5, 0, 7.0)
	for who: Node3D in [intro.mom, intro.dad]:
		_face(who, o + side, 0.6)
	await _wait(0.5)
	var walk := create_tween().set_parallel(true)
	walk.tween_property(intro.mom, "position", Vector3(-3.4, 0, 3.6), 3.4).set_trans(Tween.TRANS_SINE)
	walk.tween_property(intro.dad, "position", Vector3(-3.0, 0, 2.9), 3.4).set_trans(Tween.TRANS_SINE)
	_kid_anim("nervous")
	# from behind the kid: the hunters' lights still far off to the right, sweeping elsewhere
	_cam(o + Vector3(1.6, 1.15, 4.6), o + Vector3(-4.0, 1.1, 2.4), 0.0, Tween.TRANS_SINE, 44.0)
	await _wait(3.2)
	# Mom stops, and looks back once
	if mom:
		mom.pose = "look_back"
	_cam(K + Vector3(0.4, 1.4, 0.55), intro.mom.global_position + Vector3(0, 1.3, 0), 0.0, Tween.TRANS_SINE, 28.0)
	await _wait(2.1)
	if mom:
		mom.pose = "idle"
	_face(intro.mom, o + side, 0.6)
	await _wait(0.4)
	walk = create_tween().set_parallel(true)
	walk.tween_property(intro.mom, "position", side + Vector3(0.4, 0, 0.5), 4.2).set_trans(Tween.TRANS_SINE)
	walk.tween_property(intro.dad, "position", side + Vector3(0.6, 0, -0.4), 4.0).set_trans(Tween.TRANS_SINE)
	_cam(o + Vector3(0.6, 1.1, 4.2), o + Vector3(-6.5, 1.2, 6.2), 0.0, Tween.TRANS_SINE, 38.0)
	await _tw(walk)
	# only now, well away from the kid, Dad lights the lamp and holds it high
	if intro.dad_lamp:
		intro.dad_lamp.visible = true
		create_tween().tween_property(intro.dad_lamp_light, "light_energy", 3.5, 0.6)
	if dad:
		dad.pose = "raise"
	_face(intro.dad, o + Vector3(-27, 0, -6), 0.5)
	_face(intro.mom, o + Vector3(-27, 0, -6), 0.5)
	_sfx("lamp_on", intro.dad.global_position)
	# over Dad's shoulder, lamp held high, toward the far-off lights
	var far := o + Vector3(-27.0, 1.4, -6.0)
	var back := intro.dad.global_position - far
	back.y = 0.0
	back = back.normalized()
	var sideways := Vector3(back.z, 0, -back.x)
	_cam(intro.dad.global_position + back * 2.4 + sideways * 0.9 + Vector3(0, 1.9, 0), far, 0.0, Tween.TRANS_SINE, 40.0)
	await _wait(1.6)
	# the lights stop sweeping... and every one of them swings onto the lamp
	var hs := intro.hunters
	var lamp_at := intro.dad.global_position
	for h in hs:
		if h is ParentModel:
			(h as ParentModel).pose = "still"
		_face(h, lamp_at, 0.7)
	if hs[0] is ParentModel:
		(hs[0] as ParentModel).gesture("signal")
	_cam(o + Vector3(-3.0, 1.3, 7.0), o + Vector3(-26.0, 1.5, -6.0), 0.0, Tween.TRANS_SINE, 26.0)
	await _wait(2.2)
	# Mom and Dad run, further from the kid with every step; the hunters run after the lamp
	var run_to := Vector3(-30.0, 0, 26.0)
	for who: Node3D in [intro.mom, intro.dad]:
		_face(who, o + run_to, 0.35)
	if dad:
		dad.pose = "idle"
	walk = create_tween().set_parallel(true)
	walk.tween_property(intro.mom, "position", run_to + Vector3(0.6, 0, 0.4), 11.0)
	walk.tween_property(intro.dad, "position", run_to + Vector3(-0.5, 0, -0.3), 10.6)
	var follow := create_tween().set_parallel(true)
	for i in hs.size():
		var h := hs[i]
		if h is ParentModel:
			(h as ParentModel).pose = "idle"
		var chase := run_to + Vector3(-3.0 - i * 1.5, 0, -6.0 + i)
		# (off screen they close in; on screen they come through in a line)
		h.position = Vector3(-27.0 - i * 0.9, 0, -5.5 - i * 2.3)
		_face(h, o + chase, 0.0)
		follow.tween_property(h, "position", chase, 12.0).set_delay(0.4 + i * 0.25)
	# out in the trees, the line of white lights runs past after the lamp
	_cam(o + Vector3(-23.0, 1.0, 5.0), o + Vector3(-28.0, 1.3, -3.0), 0.0, Tween.TRANS_SINE, 44.0)
	await _cam_wait(o + Vector3(-23.2, 1.0, 5.4), o + Vector3(-29.5, 1.3, 2.5), 4.6, 44.0)
	# wide, from the kid's hiding spot: the lamp bobbing away to the left, the white
	# lights crossing far behind it, nowhere near him
	_cam(o + Vector3(1.4, 1.0, 3.9), o + Vector3(-12.0, 1.2, 8.0), 0.0, Tween.TRANS_SINE, 50.0)
	await _cam_wait(o + Vector3(1.2, 1.0, 3.6), o + Vector3(-16.0, 1.2, 9.0), 4.4, 46.0)
	intro.mom.visible = false
	intro.dad.visible = false
	walk.kill()
	follow.kill()

	# two lights drift back toward the clearing. Guppy slides down onto the
	# lantern and wraps around it: the clearing goes dark but for his glow.
	# The kid ducks behind the stump, down in the tall grass.
	_kid_anim("crouch")
	var hide := Vector3(1.95, 0, 3.2)
	_move(intro.kid, hide, 0.8)
	_face(intro.kid, o + Vector3(-8.0, 0, 1.0), 0.6)
	if intro.kid_guppy:
		intro.kid_guppy.visible = false
	intro.guppy.visible = true
	intro.guppy.position = IntroSet.KID + Vector3(0.25, 0.9, 0.0)
	var slide := create_tween().set_parallel(true)
	slide.tween_property(intro.guppy, "position", intro.lantern_root.position + Vector3(0, 0.3, 0), 0.7).set_trans(Tween.TRANS_QUAD)
	slide.tween_property(intro.lantern_light, "light_energy", 0.12, 1.6)
	slide.tween_property(intro.lantern_glow, "emission_energy_multiplier", 0.15, 1.6)
	slide.tween_property(intro.kid_light, "light_energy", 0.7, 1.6)
	intro.guppy.want("idle")
	_face(intro.guppy, o + Vector3(-6, 0, 0))
	_cam(o + Vector3(2.4, 1.0, 4.1), o + Vector3(0.8, 0.55, 2.6))
	await _wait(1.8)
	# one doubles back along the parents' trail and stops at the far edge of
	# the clearing. He's after the tracks, not the dark stump.
	var h0 := hs[0]
	var h1 := hs[1]
	var p0: ParentModel = h0 if h0 is ParentModel else null
	var stop := Vector3(-6.4, 0, 3.0)
	h0.position = Vector3(-7.0, 0, -4.0)
	h1.position = Vector3(-13.0, 0, 3.0)
	if p0:
		p0.pose = "search"
	_face(h0, o + stop)
	_face(h1, o + Vector3(-10.0, 0, 9.0))
	_move(h1, Vector3(-10.5, 0, 10.0), 9.0)
	var step := _move(h0, stop, 4.4)
	# from behind the stump, past the hidden kid, a long lens on the hunter
	_cam(o + hide + Vector3(0.75, 0.72, 0.45), o + stop + Vector3(0, 1.1, 0), 0.0, Tween.TRANS_SINE, 22.0)
	var rim := OmniLight3D.new()
	rim.light_color = Color(0.6, 0.72, 1.0)
	rim.light_energy = 1.6
	rim.omni_range = 3.0
	h0.add_child(rim)
	rim.position = Vector3(0.4, 2.2, -0.9)
	await _wait(2.6)
	await _tw_or(step)
	if p0:
		p0.pose = "still"
	# his light swings slowly across the clearing... and passes over the stump
	_face(h0, o + Vector3(-2.5, 0, -6.0), 1.6)
	_sfx("mask_breath", h0.global_position + Vector3(0, 1.7, 0), 2.0)
	await _wait(1.8)
	_kid_anim("flinch")
	_face(h0, o + Vector3(-14.0, 0, 4.0), 1.8)
	await _wait(1.6)
	_kid_anim("crouch")
	# he crouches over the ground where Mom and Dad walked: their tracks
	_face(h0, o + Vector3(-7.5, 0, 7.0), 0.8)
	await _wait(0.5)
	if p0:
		p0.pose = "kneel_look"
	_sfx("mask_breath", h0.global_position + Vector3(0, 1.0, 0), 0.0)
	await _wait(2.8)
	if p0:
		p0.pose = "search"
	await _wait(0.9)
	_face(h0, o + Vector3(-11.0, 0, 13.0), 0.8)
	var away := _move(h0, Vector3(-11.0, 0, 13.0), 5.0)
	await _wait(2.4)
	if away:
		away.kill()
	h0.visible = false
	h1.visible = false

	# the shot to remember: the locket in Guppy's purple light
	_music("none", "none")
	_face(intro.kid, o + Vector3(6.0, 0, 6.0), 0.0)
	if lk:
		var lp := lk.global_position
		intro.kid_light.global_position = lp + Vector3(0.25, 0.1, -0.3)
		intro.kid_light.light_energy = 1.4
		var f2 := _facing(intro.kid).rotated(Vector3.UP, deg_to_rad(-30))
		_cam(lp + f2 * 0.55 + Vector3(0, 0.2, 0), lp + Vector3(0, 0.14, 0))
		await _cam_wait(lp + f2 * 0.16 + Vector3(0, 0.02, 0), lp, 3.6)
	await _wait(0.4)
	await ui.fade_to(1.0, 1.6)
	for h in intro.hunters:
		h.visible = false
	await ui.title_card("Hours passed. The glow-caps dimmed.", 2.2)


# --------------------------------------------------------------- scene 3: Ryder

func _s3_ryder() -> void:
	var o := INTRO_OFF
	var K := o + IntroSet.KID
	intro.mom.visible = false
	intro.dad.visible = false
	for h in intro.hunters:
		h.visible = false
	intro.set_beams(1.0)
	intro.kid.position = IntroSet.KID
	intro.kid.rotation.y = 0.0
	_kid_anim("crouch")
	if intro.kid_guppy:
		intro.kid_guppy.visible = false
	intro.guppy.visible = true
	intro.guppy.position = intro.lantern_root.position + Vector3(0, 0.3, 0)
	intro.lantern_light.light_energy = 0.12
	intro.lantern_glow.emission_energy_multiplier = 0.15
	intro.kid_light.light_energy = 0.6
	intro.kid_light.position = IntroSet.KID + Vector3(0.3, 0.9, -0.3)
	var lk := PlayerModel.locket(intro.kid)
	if lk:
		lk.visible = true
	var r := intro.ryder
	var rm: RyderModel = r if r is RyderModel else null
	r.visible = false
	if rm:
		rm.kneeling = false
	var ks := KidScale.on(r)
	if ks:
		ks.scales = {"grub": 0.001}
	_music("none", "amb_woods")
	_cam(o + Vector3(2.6, 1.2, 5.0), o + Vector3(0.3, 0.7, 2.5))
	await ui.fade_to(0.0, 1.4)
	await _wait(0.5)
	# one beam comes back, slow and searching, straight for the clearing
	var h := intro.hunters[2]
	var hp: ParentModel = h if h is ParentModel else null
	h.visible = true
	h.position = Vector3(-15.0, 0, -1.0)
	if hp:
		hp.pose = "search"
	_face(h, o + Vector3(-4.5, 0, 2.0))
	_music("hunt", "none")
	var come := _move(h, Vector3(-6.5, 0, 1.4), 6.0)
	_cam(o + Vector3(1.4, 0.95, 3.4), o + Vector3(-8.0, 1.2, 1.2), 0.0, Tween.TRANS_SINE, 38.0)
	await _wait(3.4)
	# in the bushes behind the kid, a small light flickers on, then zips away
	intro.clip.visible = true
	intro.clip.position = Vector3(2.3, 0.6, 4.6)
	_sfx("clip_chirp", o + intro.clip.position)
	_cam(o + Vector3(-0.6, 0.9, 1.4), o + Vector3(1.8, 0.7, 4.2))
	await _wait(1.0)
	var fly := create_tween()
	fly.tween_property(intro.clip, "position", Vector3(-3.0, 0.9, 7.5), 1.6).set_trans(Tween.TRANS_SINE)
	fly.tween_property(intro.clip, "position", Vector3(-12.0, 0.8, 11.0), 2.0)
	fly.tween_property(intro.clip, "position", Vector3(-26.0, 1.0, 15.0), 3.0)
	_cam(o + Vector3(1.4, 0.8, 3.3), o + Vector3(-5.0, 1.0, 6.0), 0.0)
	var follow_cam := _cam(o + Vector3(1.2, 0.8, 3.2), o + Vector3(-14.0, 1.0, 9.0), 4.0)
	await _wait(1.0)
	if come:
		come.kill()
	# the hunter freezes, head turning after the glow, then goes after it
	if hp:
		hp.pose = "still"
	_face(h, o + Vector3(-12.0, 0, 11.0), 1.2)
	await _wait(1.0)
	if hp:
		hp.pose = "search"
	_move(h, Vector3(-22.0, 0, 14.0), 6.0)
	await _wait(1.6)
	_music("none", "amb_woods")
	# Ryder steps out of the dark behind the stump, watching the beam go
	r.visible = true
	r.position = Vector3(2.9, 0, 4.9)
	_face(r, o + Vector3(-12, 0, 11))
	intro.ryder_head_light.light_energy = 0.0
	if follow_cam:
		follow_cam.kill()
	_move(r, Vector3(1.6, 0, 3.9), 1.8)
	_cam(o + Vector3(-1.4, 1.3, 2.6), o + Vector3(1.8, 1.3, 4.2))
	await _wait(1.9)
	h.visible = false
	intro.clip.visible = false
	_cu(r, 30)
	await ui.say("RYDER", "Follow the shiny thing. Every single time.")
	# he turns. The kid is up and staring. Guppy flares up, ready to fight.
	_face(r, K, 0.5)
	_kid_shot("flinch", "nervous")
	_face(intro.kid, o + r.position, 0.4)
	intro.guppy.flash(1.0)
	intro.guppy.one_shot("anticipate", true)
	_face(intro.guppy, o + r.position)
	_sfx("guppy_alarm")
	create_tween().tween_method(func(v: float): intro.guppy.flash(v), 1.0, 0.0, 1.2)
	_two(r, intro.kid, -1.0, 2.6, 0.2)
	await _wait(0.7)
	_gesture(r, "wave")
	_med(r, 25, 2.0)
	await ui.say("RYDER", "Easy, easy. I'm on your side. Also I'm very old and fragile.")
	intro.guppy.release("idle")
	# he comes closer and gets down to the kid's height
	var RP := Vector3(0.62, 0, 3.3)
	var dir := (RP - IntroSet.KID).normalized()
	var side := Vector3(dir.z, 0, -dir.x)
	_face(r, o + RP, 0.3)
	await _tw_or(_move(r, RP, 1.2))
	_face(r, K, 0.4)
	_face(intro.kid, o + RP, 0.4)
	if rm:
		rm.kneeling = true
	_two(r, intro.kid, -1.0, 2.4, 0.0)
	await _wait(1.4)
	_orbit(r, intro.kid, -1.0, 2.4, 0.1, 24.0, 9.0)
	await ui.say("YOU", "My parents said to wait.")
	await ui.say("RYDER", "...Yeah. I bet they did.")
	# his eyes land on the locket; the joking stops; he tucks it away
	_two(r, intro.kid, -1.0, 1.5, 0.0)
	await _wait(0.8)
	_gesture(r, "kneel_tuck")
	await _wait(1.1)
	if lk:
		lk.visible = false
	await _wait(0.8)
	_cu(r, -40)
	await ui.say("RYDER", "Keep that tucked in, kid. Shiny things get noticed.")
	_gesture(r, "point")
	await ui.say("RYDER", "Ask them.")
	_cu(intro.kid, -40)
	await ui.say("YOU", "Do you know my mom and dad?")
	_cu(r, -40)
	_gesture(r, "laugh")
	await ui.say("RYDER", "Know them? Kid, I barely know me. Name's Ryder.")
	# a soft chirp; Clip zips back out of the trees and lands on his head
	intro.clip.visible = true
	intro.clip.position = Vector3(-8.0, 2.0, 9.0)
	_sfx("clip_chirp", o + intro.clip.position)
	var head := r.position + Vector3(0, 1.62, 0)
	var back := create_tween()
	back.tween_property(intro.clip, "position", head + Vector3(-0.8, 0.6, 0.6), 1.3).set_trans(Tween.TRANS_SINE)
	back.tween_property(intro.clip, "position", head, 0.4)
	_med(r, 30, 2.2)
	await _tw(back)
	intro.clip.visible = false
	if ks:
		ks.scales = {"grub": 1.0}
	create_tween().tween_property(intro.ryder_head_light, "light_energy", 1.4, 0.5)
	_sfx("clip_chirp", null, -6.0)
	_orbit(r, intro.kid, -1.0, 2.6, 0.15, 30.0, 14.0)
	await ui.say("RYDER", "And this genius is Clip. Those lights will figure out they chased a bug.")
	await ui.say("RYDER", "When they do, I'd like us to be somewhere with walls.")
	_cu(r, -40)
	await ui.say("RYDER", "My cabin's warm and the stew's hot. Your friend can come too. What's his name?")
	_cu(intro.kid, -40)
	await ui.say("YOU", "Guppy.")
	# Guppy looks at Clip. Clip chirps. Guppy unwinds and climbs back up.
	_face(intro.guppy, o + head)
	_cam(o + Vector3(2.3, 1.15, 1.9), o + Vector3(0.9, 0.85, 2.8))
	await _wait(0.6)
	_sfx("clip_chirp", null, -8.0)
	await _wait(0.6)
	intro.guppy.one_shot("happy")
	await _wait(0.5)
	var hop := create_tween()
	hop.tween_property(intro.guppy, "position", IntroSet.KID + Vector3(0.2, 1.05, 0.0), 0.45).set_trans(Tween.TRANS_QUAD)
	await _tw(hop)
	intro.guppy.visible = false
	if intro.kid_guppy:
		intro.kid_guppy.visible = true
	_kid_anim("hug_guppy")
	_orbit(r, intro.kid, -1.0, 2.3, 0.1, 20.0, 7.0)
	_gesture(r, "nod")
	await ui.say("RYDER", "Guppy says yes. Guppy has good taste.")
	await ui.say("YOU", "...Okay.")
	# he gets back up
	if rm:
		rm.kneeling = false
	_kid_anim("idle")
	_two(r, intro.kid, -1.0, 2.6, 0.15)
	await _wait(1.1)
	await ui.say("RYDER", "Stay close. Step where I step.")
	# he blows out the lantern and carries it; they walk off together
	_music("intro", "amb_woods")
	var out := create_tween().set_parallel(true)
	out.tween_property(intro.lantern_light, "light_energy", 0.0, 0.6)
	out.tween_property(intro.lantern_glow, "emission_energy_multiplier", 0.0, 0.6)
	out.tween_property(intro.kid_light, "light_energy", 0.0, 0.6)
	await _wait(0.7)
	intro.lantern_root.visible = false
	var away := Vector3(13.0, 0, 7.5)
	_face(r, o + away, 0.5)
	_face(intro.kid, o + away, 0.6)
	await _wait(0.4)
	_kid_anim("walk")
	var leave := create_tween().set_parallel(true)
	leave.tween_property(r, "position", away, 8.0)
	leave.tween_property(intro.kid, "position", away + Vector3(-0.6, 0, -0.5), 8.2).set_delay(0.3)
	_cam(o + Vector3(-1.2, 1.4, 1.4), o + Vector3(2.6, 1.0, 4.4))
	await _cam_wait(o + Vector3(-1.5, 1.6, 1.0), o + Vector3(5.0, 1.0, 5.2), 3.4)
	await ui.fade_to(1.0, 1.4)
	leave.kill()


# --------------------------------------------------------------- scene 4: ten years

var _mont: Node3D
var _mkid: Node3D
var _saved_ryders := {}


func _montage_clear() -> void:
	if _mont and is_instance_valid(_mont):
		_mont.queue_free()
	_mont = null
	for r: Node3D in _saved_ryders:
		if is_instance_valid(r):
			r.transform = _saved_ryders[r]
			var ks := KidScale.on(r)
			if ks:
				ks.scales = {}
			if r is RyderModel:
				(r as RyderModel).hold = ""
	_saved_ryders.clear()
	if lab and lab.symbol_screen:
		lab.symbol_screen.visible = false


func _memory_kid(age: int, at: Vector3, anim: String = "idle", guppy: bool = true) -> Node3D:
	if _mont and is_instance_valid(_mont):
		_mont.queue_free()
	_mont = Node3D.new()
	main.add_child(_mont)
	var k := PlayerModel.build_kid(_mont, age, anim, guppy)
	k.global_position = at
	return k


func _memory_ryder(r: Node3D) -> Node3D:
	if not _saved_ryders.has(r):
		_saved_ryders[r] = r.transform
	r.visible = true
	return r


## A soft white flash between memories; `setup` runs while the screen is white.
func _flash_to(setup: Callable) -> void:
	_sfx("memory_flash", null, -6.0)
	await ui.white(1.0, 0.45)
	ui.set_fade(0.0)
	await setup.call()
	await _wait(0.15)
	await ui.white(0.0, 0.8)


func _s4_years() -> void:
	ui.set_fade(1.0)
	_music("memory", "none")
	await _wait(0.6)
	var H := HOME_OFF
	# 1. First night at the cabin (8): asleep at the table; Ryder, the blanket, the locket
	var ry := _memory_ryder(home.ryder)
	await _flash_to(func():
		var bp := H + home.bed_pos
		_mkid = _memory_kid(8, bp, "idle", false)
		# lying on his back on the bed, head toward the pillow (-X)
		_mkid.global_basis = Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))
		_mkid.global_position = bp + Vector3(0.62, 0.74, 0.0)
		var gp := GuppyRig.make(_mont, 0.3, "idle", "ground")
		gp.global_position = bp + Vector3(-0.35, 0.72, 0.38)
		gp.rotation.y = -2.0
		var bl := Mat.mesh(_mont, Mat.sphere(0.5, 16, 8), Mat.std(Color(0.36, 0.3, 0.4), 0.95),
				bp + Vector3(0.4, 0.76, 0.0), Vector3.ZERO, Vector3(1.15, 0.16, 0.72))
		bl.scale = Vector3(0.01, 0.01, 0.01)
		_mont.set_meta("blanket", bl)
		ry.global_position = bp + Vector3(0.3, 0, -1.15)
		_face(ry, bp + Vector3(0.0, 0, 0.0))
		_gesture(ry, "give")
		_cam(bp + Vector3(1.9, 1.65, 1.55), bp + Vector3(-0.15, 0.75, -0.3))
		await get_tree().process_frame)
	var bl: Node3D = _mont.get_meta("blanket") if _mont and _mont.has_meta("blanket") else null
	if bl:
		create_tween().tween_property(bl, "scale", Vector3(1.15, 0.16, 0.72), 1.0).set_trans(Tween.TRANS_BACK).set_delay(0.5)
	await _cam_wait(H + home.bed_pos + Vector3(1.6, 1.5, 1.3), H + home.bed_pos + Vector3(-0.15, 0.8, -0.3), 2.0)
	_gesture(ry, "think")
	# he looks at the locket a long time
	var lk := PlayerModel.locket(_mkid)
	if lk:
		lk.visible = true
		await _cam_wait(lk.global_position + Vector3(0.5, 0.7, -0.55), lk.global_position + Vector3(0.1, 0.25, -0.3), 2.0)
	await _wait(0.4)

	# 2. The secret lab (11): Ryder at a screen showing the same symbol
	var L := LAB_OFF
	var lry := _memory_ryder(lab.ryder)
	await _flash_to(func():
		_mkid = _memory_kid(11, L + lab.computer_pos + Vector3(1.5, 0, 3.4), "idle", true)
		_face(_mkid, L + lab.computer_pos + Vector3(0, 0, 1.0))
		lry.global_position = L + lab.computer_pos + Vector3(0.35, 0, 0.95)
		_face(lry, L + lab.computer_pos + Vector3(0.35, 0, -1.0))
		lab.symbol_screen.visible = true
		var kp := _mkid.global_position
		# from the side: the kid peeking on the left, Ryder and the screen on the right
		_cam(kp + Vector3(1.6, 1.35, -0.3), L + lab.computer_pos + Vector3(-0.2, 1.2, 1.2))
		await get_tree().process_frame)
	await _cam_wait(_mkid.global_position + Vector3(1.5, 1.35, -0.6), L + lab.computer_pos + Vector3(-0.3, 1.25, 1.4), 2.4)
	await ui.say("RYDER", "Bed.")
	lab.symbol_screen.visible = false
	await _wait(0.8)

	# 3. The lights again (14): Ryder pulls him behind a rock, a hand over Guppy's glow
	var o := INTRO_OFF
	var iry := intro.ryder
	await _flash_to(func():
		intro.lantern_root.visible = false
		intro.lantern_light.light_energy = 0.0
		intro.kid.visible = false
		intro.guppy.visible = false
		intro.rock.visible = true
		_mkid = _memory_kid(14, o + Vector3(7.1, 0, 7.6), "crouch", true)
		_face(_mkid, o + Vector3(-15, 0, -4))
		iry.visible = true
		iry.position = Vector3(7.7, 0, 7.0)
		_face(iry, o + Vector3(-15, 0, -4))
		_gesture(iry, "give")
		intro.ryder_head_light.light_energy = 0.0
		intro.set_beams(1.0)
		for i in intro.hunters.size():
			var hh := intro.hunters[i]
			hh.visible = true
			hh.position = Vector3(-16.0 - i * 2.2, 0, -7.0 + i * 1.4)
			_face(hh, o + Vector3(10, 0, -12))
		_cam(o + Vector3(9.2, 1.1, 10.6), o + Vector3(3.0, 1.0, 4.5))
		await get_tree().process_frame)
	for hh in intro.hunters:
		_move(hh, hh.position + Vector3(5.0, 0, -2.0), 6.0)
	await _cam_wait(o + Vector3(8.8, 1.0, 10.0), o + Vector3(2.0, 1.0, 4.0), 3.4)

	# 4. Guppy on the shoulder (16): a ridge in daylight
	await _flash_to(func():
		main.world.set_mood("day")
		intro.set_beams(0.0)
		for hh in intro.hunters:
			hh.visible = false
		iry.visible = false
		var gp: Vector3 = main.world.ground_point(1.0, -9.0)
		_mkid = _memory_kid(16, gp, "idle", true)
		_mkid.rotation.y = PI - 0.5
		var sg := PlayerModel.shoulder_guppy(_mkid)
		if sg:
			sg.visible = false
		var g2 := GuppyRig.make(_mont, 0.34, "idle", "ground")
		g2.global_position = gp + Vector3(0.45, 0, -0.35)
		_mont.set_meta("g2", g2)
		_cam(gp + Vector3(1.3, 1.25, 2.3), gp + Vector3(0, 1.05, 0))
		await get_tree().process_frame)
	await _wait(1.2)
	var g2: GuppyRig = _mont.get_meta("g2") if _mont and _mont.has_meta("g2") else null
	if g2 and not ui.skipping:
		g2.one_shot("happy")
		var hop := create_tween()
		hop.tween_property(g2, "global_position", _mkid.global_position + Vector3(-0.25, 1.55, 0.05), 0.5).set_trans(Tween.TRANS_QUAD)
		await _tw(hop)
		g2.visible = false
		var sg := PlayerModel.shoulder_guppy(_mkid)
		if sg:
			sg.visible = true
	await _cam_wait(_mkid.global_position + Vector3(0.9, 1.45, 1.6), _mkid.global_position + Vector3(0, 1.35, 0), 2.0)

	# 5. Shoulder to shoulder (17): at the stove, both laughing
	await _flash_to(func():
		_mkid = _memory_kid(17, H + Vector3(6.05, 0, -0.25), "idle", true)
		_face(_mkid, H + Vector3(5.6, 0.0, 1.2))
		ry.global_position = H + Vector3(6.05, 0, 0.95)
		_face(ry, H + Vector3(5.6, 0.0, -0.6))
		_gesture(ry, "laugh")
		_cam(H + Vector3(3.9, 1.5, 0.5), H + Vector3(6.1, 1.35, 0.35))
		await get_tree().process_frame)
	_sfx("clip_chirp", null, -10.0)
	await _cam_wait(H + Vector3(4.3, 1.45, 0.45), H + Vector3(6.1, 1.35, 0.35), 2.8)

	# 6. The doorframe: height marks from 8 to 18, the newest one fresh
	await _flash_to(func():
		if _mont and is_instance_valid(_mont):
			_mont.queue_free()
		_mont = null
		ry.transform = _saved_ryders.get(ry, ry.transform)
		var m := H + home.marks_pos
		_cam(m + Vector3(-0.75, 1.0, 0.15), m + Vector3(0, 1.1, 0.1))
		await get_tree().process_frame)
	var m := H + home.marks_pos
	await _cam_wait(m + Vector3(-0.7, 2.0, 0.15), m + Vector3(0, 2.05, 0.1), 3.8)
	await ui.fade_to(1.0, 0.7)
	main.world.set_mood("night")


func _wake_and_tutorial() -> void:
	main.world.set_mood("day")
	var p: Player = main.player
	var start_ms := Time.get_ticks_msec()
	main.shots_fired = 0
	main.shots_hit = 0
	main.knockouts = 0
	_cutscene = false
	# sitting up by the bed, facing into the room toward the doorway
	_to_home(home.bed_pos + Vector3(1.9, 0, 0.2), -0.27)
	p.pitch = -0.06
	p.head.rotation.x = p.pitch
	p.cam.make_current()
	await ui.fade_to(0.0, 0.8)
	await ui.say("RYDER", "Hey! Glow-caps are up, and so should you. Get dressed and come find me.")
	p.frozen = false
	ui.set_objective("Look around. WASD to move, mouse to look.")
	door_open = false
	var start := p.global_position
	while p.global_position.distance_to(start) < 3.5:
		await get_tree().process_frame
	ui.set_objective("Change your fit at the wardrobe")
	await _hub_loop("wardrobe")
	ui.set_objective("Go talk to Ryder")
	await _hub_loop("ryder")

	# Ryder talks, takes the blaster off the wall, then shows you the lab
	p.frozen = true
	await _blaster_handoff()
	await _lab_tour()
	p.frozen = false
	door_open = true
	ui.set_objective("Use the lab computer")
	missions.generate(true)
	computer.tutorial_lock = true
	while true:
		await _hub_loop("computer")
		if missions.is_active():
			break
	computer.tutorial_lock = false
	ui.set_objective("Go upstairs, then head outside")

	# Out to the mission. It ends with the results card (and Guppy's unlock).
	var res: Dictionary = await mission_wrapped
	ui.set_objective("Grab the loot and bring it home")
	while true:
		await _hub_loop("chest")
		if carried.is_empty() and not stash.is_empty():
			break
	main.player.frozen = true
	await _home_debrief()
	arsenal_unlocked = true
	save()
	main.player.frozen = false
	ui.set_objective("Open the Grub Arsenal on the lab computer")
	await _hub_loop("computer")
	done = true
	save()
	main.hud.banner("TUTORIAL COMPLETE", "Home is yours. The woods are waiting.", "victory", 3.4)
	ui.set_objective("")
	main.hud.set_hint("Take missions from the lab computer. Stash loot, change your fit, explore.")
	await _hub_loop("")


# ------------------------------------------------------------------ missions

func _on_mission_finished(r: Dictionary) -> void:
	var p: Player = main.player
	var g: Dictionary = grubs.guppy
	var b0 := float(g.bond)
	var b1 := minf(b0 + float(r.bond), 100.0)
	g.bond = b1
	g.bp = int(g.bp) + int(r.bp)
	g.missions = int(g.missions) + 1
	g.stars = int(g.stars) + int(r.stars)
	if missions.all_done():
		missions.generate(false)
	save()
	var secs := int(r.time)
	var stats := []
	for i in 3:
		stats.append([r.lines[i], "★" if (i == 0 or r.checks[i]) else "--"])
	stats.append(["TIME", "%d:%02d" % [secs / 60, secs % 60]])
	await _wait(0.6)
	await main.show_results("MISSION COMPLETE", r.title, stats, {"stars": r.stars, "bond_from": b0, "bond_to": b1, "bp": r.bp})
	if b0 < GrubData.BURST_BOND and b1 >= GrubData.BURST_BOND:
		await _burst_unlock_scene()
	p.apply_grub(g)
	ui.set_objective("")
	if done:
		main.hud.set_hint("New missions are on the lab computer" if missions.list.all(func(m): return not m.done) else "")
	mission_wrapped.emit(r)


## Guppy hits 50% Grub Bond: he leaps off the blaster, cracks into his
## obsidian form mid-air, lets out a roar, and settles back in.
## The power button lights up for the first time.
func _burst_unlock_scene() -> void:
	var p: Player = main.player
	p.frozen = true
	p.set_drawn(true)
	ui.letterbox(true)
	main.hud.set_hint("")
	var cam := p.cam
	var fwd := -cam.global_basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var spot := p.global_position + fwd * 3.0
	spot.y = p.global_position.y + 0.9
	var gup := GuppyRig.make(main, 1.0, "bounce", "ground")
	gup.scale = Vector3.ONE * 1.3
	gup.global_position = p.muzzle.global_position
	gup.look_at(cam.global_position, Vector3.UP)
	gup.rotate_object_local(Vector3.UP, PI)
	p.chamber_guppy.visible = false
	# Hop out
	var tw := create_tween()
	tw.tween_property(gup, "global_position", spot + Vector3(0, 0.6, 0), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(gup, "global_position", spot, 0.25).set_ease(Tween.EASE_IN)
	await tw.finished
	gup.look_at(Vector3(cam.global_position.x, gup.global_position.y, cam.global_position.z), Vector3.UP)
	gup.rotate_object_local(Vector3.UP, PI)
	main.sfx.guppy("happy", true, 0.0)
	gup.play("happy")
	await _wait(0.4)
	# Energy gathers: he crouches and shakes as the transformation starts
	gup.transform_to_obsidian()
	main.sfx.play("charge", 0.0, 0.0)
	var aura := Mat.mesh(main, Mat.sphere(0.6, 16, 10), Mat.additive(Color(0.7, 0.3, 1.0, 0.0)))
	aura.global_position = spot + Vector3(0, 0.25, 0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.75, 0.35, 1.0)
	glow.light_energy = 0.0
	glow.omni_range = 6.0
	main.add_child(glow)
	glow.global_position = spot + Vector3(0, 0.6, 0)
	var g2 := create_tween().set_parallel(true)
	g2.tween_property(aura, "material_override:albedo_color:a", 0.35, 0.9)
	g2.tween_property(aura, "scale", Vector3.ONE * 1.6, 0.9)
	g2.tween_property(glow, "light_energy", 5.0, 0.9)
	g2.tween_method(func(v: float): gup.position.x = spot.x + sin(v * 80.0) * 0.02 * v, 0.0, 1.0, 0.9)
	p.shake(0.25)
	await g2.finished
	# Crack into obsidian form, in slow motion
	main.slowmo(1.1, 0.35)
	var form := gup
	FX.obsidian_burst(main, spot + Vector3(0, 0.4, 0), p.global_position.y)
	main.sfx.play("obsidian", 2.0, 0.0)
	p.shake(0.8)
	var f := create_tween().set_parallel(true)
	f.tween_property(form, "scale", Vector3.ONE * 1.5, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	f.tween_property(aura, "material_override:albedo_color:a", 0.0, 0.5)
	f.tween_property(aura, "scale", Vector3.ONE * 4.0, 0.5)
	await _wait(0.5)
	main.sfx.guppy("power", true, 2.0)
	main.hud.banner("OBSIDIAN BURST UNLOCKED", "50% Grub Bond", "power", 3.6)
	# The roar: rear up and bounce
	var roar := create_tween()
	roar.tween_property(form, "rotation:x", -0.45, 0.18)
	roar.tween_property(form, "scale", Vector3.ONE * 1.7, 0.12)
	roar.tween_property(form, "rotation:x", 0.0, 0.25)
	roar.tween_property(form, "scale", Vector3.ONE * 1.5, 0.2)
	await _wait(1.8)
	# Back to normal and back on the blaster
	var back := form
	back.revert()
	create_tween().tween_property(back, "scale", Vector3.ONE * 1.3, 0.25)
	FX.burst(main, form.global_position, GrubModel.OBSIDIAN, GrubModel.GUPPY_PURPLE, 18, 0.6, false)
	await _wait(0.5)
	var home_tw := create_tween()
	home_tw.tween_property(back, "global_position", p.muzzle.global_position + Vector3(0, 0.3, 0), 0.35).set_ease(Tween.EASE_IN_OUT)
	home_tw.parallel().tween_property(back, "scale", Vector3.ONE * 0.3, 0.35)
	await home_tw.finished
	back.queue_free()
	aura.queue_free()
	glow.queue_free()
	p.chamber_guppy.visible = true
	p.guppy_react("cheer")
	main.sfx.play("lockin", 0.0)
	# The power button lights up
	p.apply_grub(grubs.guppy)
	p.power = 100.0
	main.hud.power = 1.0
	main.hud.unlock_flash()
	main.sfx.play("power_ready", 0.0, 0.0)
	ui.letterbox(false)
	main.hud.set_hint("Right click to use the Obsidian Burst" if main.pc_mode else "Tap POWER to use the Obsidian Burst")
	p.frozen = false


# ------------------------------------------------------------------ set pieces

func _shot(from: Vector3, look: Vector3) -> void:
	cut_cam.position = from
	_look = look
	cut_cam.look_at(look)


## The 18-year-old on screen for a hub cutscene (in his current fit), facing
## Ryder, with heads that follow the conversation.
var _cast := {}
var _me: Node3D
var _me_armed := false


func _cast_begin(ryder: Node3D, me_local_pos: Vector3, base: Vector3) -> Node3D:
	_cast_end()
	_me = PlayerModel.build(main, look, true, "idle")
	_me.global_position = base + me_local_pos
	Attention.add(_me, 0.8)
	Attention.add(ryder, 0.75)
	_cast = {"RYDER": ryder, "YOU": _me}
	_face(_me, ryder.global_position)
	_face(ryder, _me.global_position)
	return _me


func _cast_end() -> void:
	if _me and is_instance_valid(_me):
		_me.queue_free()
	_me = null
	_me_armed = false
	_cast = {}
	_gaze_over.clear()


func _me_anim(clip: String, blend: float = 0.3) -> void:
	var ap := PlayerModel.anim_player(_me) if _me else null
	if ap and ap.has_animation(clip):
		ap.play(clip, blend)


## Walk someone (Ryder or the stand-in) to a spot at a natural pace, facing
## where they go, and turn them to `then_face` when they arrive.
func _walk_to(who: Node3D, to: Vector3, then_face: Variant = null, speed: float = 1.25) -> void:
	var d := who.global_position.distance_to(to)
	if d < 0.05:
		return
	if ui.skipping:
		who.global_position = to
		if then_face is Vector3:
			_face(who, then_face)
		elif then_face is Node3D:
			_face(who, (then_face as Node3D).global_position)
		return
	_face(who, to, 0.3)
	if who == _me:
		_me_anim("ready_walk" if _me_armed else "walk")
	var tw := create_tween()
	tw.tween_property(who, "global_position", to, d / speed).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tw(tw)
	if who == _me:
		_me_anim("ready" if _me_armed else "idle", 0.4)
	if then_face is Vector3:
		_face(who, then_face, 0.4)
	elif then_face is Node3D:
		_face(who, (then_face as Node3D).global_position, 0.4)


## A close-up of `n` from whichever side keeps everyone else (and what
## they're holding) out of the way.
func _cu_clear(n: Node3D, dist: float = 2.4) -> void:
	var h := _head(n)
	var others: Array[Vector3] = []
	for k in _cast:
		var o: Node3D = _cast[k]
		if o and o != n:
			others.append(_head(o))
			others.append(o.global_position + Vector3(0, 1.0, 0))
			for b in o.find_children("*", "BoneAttachment3D", true, false):
				others.append((b as Node3D).global_position)
	var best := 40.0
	var score := -1.0
	for ang: float in [35.0, -35.0, 20.0, -20.0, 50.0, -50.0]:
		var cam := h + _facing(n).rotated(Vector3.UP, deg_to_rad(ang)) * dist
		var worst := 99.0
		for o in others:
			var t := clampf((o - cam).dot(h - cam) / (h - cam).length_squared(), 0.0, 1.0)
			worst = minf(worst, (cam + (h - cam) * t).distance_to(o))
		if worst > score + 0.02 and score < 0.45:
			score = worst
			best = ang
	_cu(n, best, dist)


## While people cross the room: a wide shot from the side of their path,
## on the room's open side, so nobody walks through the lens.
func _walk_cam(from: Vector3, to: Vector3, room_mid: Vector3, dist: float = 4.2, fov: float = 52.0) -> void:
	var mid := (from + to) * 0.5
	var line := to - from
	line.y = 0.0
	var perp := Vector3(line.z, 0, -line.x).normalized()
	var toward := room_mid - mid
	toward.y = 0.0
	if perp.dot(toward) < 0.0:
		perp = -perp
	_cam(mid + perp * dist + Vector3(0, 1.75, 0), mid + Vector3(0, 0.95, 0), 0.0, Tween.TRANS_SINE, fov)


## Seat a blaster in someone's right hand, the barrel along their front while
## they play `clip` (measured once, like the third-person view does it).
func _hold_blaster(model: Node3D, clip: String, at: float) -> Node3D:
	var att := PlayerModel.attach(model, "hand.R")
	if att == null:
		return null
	var sk := att.get_parent() as Skeleton3D
	var a: AnimationPlayer = PlayerModel.anim_player(model)
	if a == null:
		for c in model.find_children("*", "AnimationPlayer", true, false):
			if (c as AnimationPlayer).has_animation(clip):
				a = c
				break
	var hb := sk.find_bone("hand.R")
	var hand := sk.get_bone_global_pose(hb)
	if a and a.has_animation(clip):
		var was := a.current_animation
		var pos := a.current_animation_position if was != "" else 0.0
		a.play(clip, 0.0)
		a.seek(at, true)
		hand = sk.get_bone_global_pose(hb)
		if was != "":
			a.play(was, 0.0)
			a.seek(pos, true)
	var want := Basis(Vector3.UP, PI)
	var orient := Node3D.new()
	orient.transform = Transform3D(hand.basis.inverse() * want, hand.basis.inverse() * (want * Vector3(0.0, 0.03, -0.05)))
	att.add_child(orient)
	var b := Node3D.new()
	b.scale = Vector3.ONE * 0.9
	b.position = Vector3(0, 0.15, -0.13) * 0.9
	orient.add_child(b)
	if BlasterArt.available():
		BlasterArt.build(b)
	b.set_meta("root", att)
	return b


func _drop_blaster(b: Node3D) -> void:
	if b and is_instance_valid(b) and b.has_meta("root"):
		(b.get_meta("root") as Node).queue_free()


## Ryder's morning talk, the blaster off the wall, and Guppy's first ride on it.
func _blaster_handoff() -> void:
	var p: Player = main.player
	var H := HOME_OFF
	var r := home.ryder
	var rm: RyderModel = r if r is RyderModel else null
	_cutscene = true
	ui.letterbox(true)
	await ui.fade_to(1.0, 0.35)
	r.position = home.ryder_pos
	var me := _cast_begin(r, home.ryder_pos + Vector3(-0.1, 0, -1.45), H)
	p.visible = false
	cut_cam.make_current()
	_orbit(r, me, 1.0, 2.8, 0.15, 26.0, 13.0, 42.0)
	ui.fade_to(0.0, 0.5)
	await ui.say("RYDER", "Morning. Nice fit. Now listen, because this part matters.")
	await ui.say("RYDER", "Grub Grabbers work these woods. They cage Grubs and sell them off like scrap.")
	_cu_clear(r)
	await ui.say("RYDER", "Guppy's been at your side since you were eight. About time he rode with a real Shooter.")
	_gesture(r, "think")
	_med(r, 30)
	await ui.say("RYDER", "Hang on. I've been saving something.")
	# over to the rack on the wall; you watch him go
	var rack_spot := H + Vector3(5.0, 0, -4.1)
	_gaze_set(me, r)
	_walk_cam(r.global_position, rack_spot, H + Vector3(0, 0, 0.5), 3.6)
	await _walk_to(r, rack_spot, H + home.rack_pos)
	_gesture(r, "give")
	_cam(H + Vector3(3.2, 1.6, -2.9), H + Vector3(5.2, 1.25, -4.6), 0.0, Tween.TRANS_SINE, 42.0)
	await _wait(0.55)
	home.rack_blaster.visible = false
	var held := _hold_blaster(r, "give", 0.5)
	_sfx("lockin", null, -8.0)
	await _wait(0.8)
	# he brings it over, both hands, like it matters
	var give_spot := me.global_position + (r.global_position - me.global_position).normalized() * 0.95
	give_spot.y = me.global_position.y
	_face(me, give_spot, 0.8)
	_gaze_set(me, null)
	_walk_cam(r.global_position, give_spot, H + Vector3(0, 0, 0.5), 3.4)
	await _walk_to(r, give_spot, me)
	await _wait(0.2)
	_two(r, me, 1.0, 1.9, 0.05)
	_gesture(r, "give")
	await _wait(0.65)
	_drop_blaster(held)
	var mine := _hold_blaster(me, "aim_idle", 0.0)
	_me_armed = true
	_me_anim("ready", 0.45)
	_sfx("lockin", null, -4.0)
	await _wait(0.4)
	# Guppy hops off the shoulder and onto the blaster's cradle
	var sg := PlayerModel.shoulder_guppy(me)
	if sg and mine:
		var hop := GuppyRig.make(main, 0.3, "bounce", "ground")
		hop.global_position = sg.global_position
		sg.visible = false
		var seat := mine.global_position + mine.global_basis.y * 0.16
		var to_r := r.global_position - me.global_position
		to_r.y = 0.0
		var perp := Vector3(to_r.z, 0, -to_r.x).normalized()
		# side on, down at the blaster in your hands
		_cam(seat + perp * 1.7 + Vector3(0, 0.5, 0), seat + Vector3(0, 0.1, 0), 0.0, Tween.TRANS_SINE, 38.0)
		var arc := create_tween()
		arc.tween_property(hop, "global_position", (hop.global_position + seat) * 0.5 + Vector3(0, 0.3, 0), 0.22).set_ease(Tween.EASE_OUT)
		arc.tween_property(hop, "global_position", seat, 0.2).set_ease(Tween.EASE_IN)
		main.sfx.guppy("happy", true, 0.0)
		await _tw(arc)
		hop.reparent(mine)
		hop.play("happy")
		_sfx("lockin", null, 0.0)
		await _wait(0.6)
	main.hud.banner("BLASTER ACQUIRED", "Guppy rides with you", "power", 3.2)
	_orbit(r, me, -1.0, 2.6, 0.12, 24.0, 12.0, 42.0)
	await ui.say("RYDER", "That's your blaster. Hold it right and your Grub does the rest.")
	await ui.say("RYDER", "Guppy rides your shoulder when the blaster's put away. Press H to holster or draw it. Click launches him.")
	_gesture(r, "point")
	await ui.say("RYDER", "Now come downstairs. There's something else you need to see.")
	await ui.fade_to(1.0, 0.4)
	_cast_end()
	p.visible = true
	home.rack_blaster.visible = false
	r.position = home.ryder_pos
	p.armed = true
	p.set_drawn(true)
	main.hud.visible = true
	p.guppy_react("happy")


## Downstairs: Ryder walks you through the lab, then the computer.
func _lab_tour() -> void:
	var p: Player = main.player
	var L := LAB_OFF
	home.ryder.visible = false
	lab.ryder.visible = true
	var r := lab.ryder
	_to_lab(lab.arrive_pos, -PI * 0.5)
	_cutscene = true
	ui.letterbox(true)
	r.global_position = L + lab.arrive_pos + Vector3(1.6, 0, -0.9)
	var me := _cast_begin(r, lab.arrive_pos, L)
	p.visible = false
	var guppy_seat := _hold_blaster(me, "aim_idle", 0.0)
	_me_armed = true
	_me_anim("ready", 0.0)
	cut_cam.make_current()
	_cam(L + lab.arrive_pos + Vector3(2.6, 1.6, 2.4), L + lab.arrive_pos + Vector3(1.6, 1.0, -1.4), 0.0, Tween.TRANS_SINE, 56.0)
	await ui.fade_to(0.0, 0.6)
	await ui.say("RYDER", "Welcome to the lab. This whole place sits under the shack.")
	_gesture(r, "point")
	_cam(L + Vector3(-1.0, 2.1, 3.6), L + Vector3(3.2, 0.8, -1.6), 3.5, Tween.TRANS_SINE, 58.0)
	_gaze_set(r, L + lab.pen_pos + Vector3(0, 0.8, 0))
	_gaze_set(me, L + lab.pen_pos + Vector3(0, 0.6, 0))
	await ui.say("RYDER", "That's the play pen. Grubs you're not using hang out there. Safe, fed, and out of trouble.")
	_gaze_set(r, null)
	_gaze_set(me, null)
	# over to the capsule shelf
	var cap_r := L + lab.capsule_pos + Vector3(1.3, 0, 0.6)
	var cap_me := L + lab.capsule_pos + Vector3(2.4, 0, 1.6)
	_walk_cam(r.global_position, cap_r, L + Vector3(0, 0, -1.0))
	_walk_to(me, cap_me, cap_r)
	await _walk_to(r, cap_r, me)
	_orbit(r, me, 1.0, 2.5, 0.15, 22.0, 10.0, 44.0)
	_gesture(r, "point")
	await ui.say("RYDER", "Capsules. Empty ones go in your bag. Grubs you find out in the wild ride in them till you get home.")
	await ui.say("RYDER", "Bring them back here and stow them in the pen, train them, or upgrade them.")
	# the bench and the ring
	var bench_r := L + lab.bench_pos + Vector3(0.7, 0, 1.3)
	var bench_me := L + lab.bench_pos + Vector3(1.9, 0, 2.2)
	_walk_cam(r.global_position, bench_r, L + Vector3(0, 0, -1.0))
	_walk_to(me, bench_me, bench_r)
	await _walk_to(r, bench_r, me)
	_gesture(r, "point")
	_orbit(r, me, -1.0, 2.5, 0.15, 22.0, 10.0, 44.0)
	await ui.say("RYDER", "Upgrade bench and training ring. That's where a good Grub turns into a great one.")
	await ui.say("RYDER", "Take a few capsules. You'll want them once you start finding wild Grubs.")
	capsules = 3
	main.hud.banner("3 CAPSULES", "Added to your bag", "zone", 2.2)
	# and the computer
	var pc_r := L + lab.computer_pos + Vector3(0.9, 0, 1.4)
	var pc_me := L + lab.computer_pos + Vector3(1.9, 0, 2.4)
	_walk_cam(r.global_position, pc_r, L + Vector3(0, 0, -1.0))
	_walk_to(me, pc_me, pc_r)
	await _walk_to(r, pc_r, me)
	_gesture(r, "point")
	_gaze_set(me, L + lab.computer_pos + Vector3(0, 1.3, 0))
	await ui.say("RYDER", "One more thing down here. That computer is how you and Guppy train.")
	_gaze_set(me, null)
	_orbit(r, me, 1.0, 2.4, 0.15, 22.0, 12.0, 44.0)
	await ui.say("RYDER", "I post jobs on it. Every one you two finish grows your Grub Bond. The stronger the bond, the more he'll show you.")
	_cu_clear(r)
	await ui.say("RYDER", "First job's already up. A Raider poking around the north woods. Go take it.")
	await ui.fade_to(1.0, 0.4)
	# hand control back right where the stand-in was standing
	var stand := me.global_position
	var yaw := me.rotation.y
	_cast_end()
	_drop_blaster(guppy_seat)
	p.visible = true
	ui.letterbox(false)
	_cutscene = false
	p.global_position = stand
	p.yaw = yaw
	p.rotation.y = yaw
	p.cam.make_current()
	r.global_position = L + lab.ryder_pos
	home.ryder.visible = true
	home.ryder.position = home.ryder_pos
	lab.ryder.visible = false
	await ui.fade_to(0.0, 0.5)


## Back home after the first job: a short talk, on screen.
func _home_debrief() -> void:
	var H := HOME_OFF
	var r := home.ryder
	_cutscene = true
	ui.letterbox(true)
	await ui.fade_to(1.0, 0.35)
	r.position = home.ryder_pos
	var me := _cast_begin(r, home.ryder_pos + Vector3(-0.1, 0, -1.45), H)
	var b := _hold_blaster(me, "aim_idle", 0.0)
	main.player.visible = false
	_me_armed = true
	_me_anim("ready", 0.0)
	cut_cam.make_current()
	_orbit(r, me, 1.0, 2.7, 0.15, 24.0, 12.0, 42.0)
	ui.fade_to(0.0, 0.5)
	_gesture(r, "laugh")
	await ui.say("RYDER", "You're in one piece, and so's Guppy. Good.")
	_cu_clear(r)
	await ui.say("RYDER", "I saw that flash from here. He's never trusted anyone like he trusts you.")
	_gesture(r, "point")
	_orbit(r, me, -1.0, 2.6, 0.12, 20.0, 9.0, 42.0)
	await ui.say("RYDER", "The computer's got a new tab now. Grub Arsenal. Go take a look at your partner.")
	await ui.fade_to(1.0, 0.35)
	_drop_blaster(b)
	_cast_end()
	main.player.visible = true
	ui.letterbox(false)
	_cutscene = false
	main.player.cam.make_current()
	await ui.fade_to(0.0, 0.45)


# ------------------------------------------------------------------ hub loop

## Runs the interaction loop until the player uses `target`. An empty
## target means "forever".
## Every interaction goes through here, all the time, so the world keeps
## working while the story waits on something else (like a mission).
func _dispatch(id: String) -> void:
	if id == _raw_target:
		acted.emit(id)
		return
	await _act(id)
	acted.emit(id)


## Waits until the player has used `target`. Empty target waits forever.
func _hub_loop(target: String) -> void:
	if target == "":
		await get_tree().create_timer(1.0e9).timeout
		return
	# Talking to Ryder is scripted by the tutorial, so skip his idle chatter
	_raw_target = "ryder" if target == "ryder" else ""
	while true:
		var id: String = await acted
		if id == target:
			_raw_target = ""
			return


## What happens when you press E on something.
func _act(id: String) -> void:
	var p: Player = main.player
	if id.begins_with("loot_"):
		_pickup(id.trim_prefix("loot_"))
		return
	_busy = true
	p.frozen = true
	match id:
		"wardrobe":
			wardrobe.open(look)
			var o: String = await wardrobe.closed
			outfit = o
			look = wardrobe.look.duplicate()
			main.player.set_outfit(outfit)
			main.player.set_look(look)
			save()
			if main.pc_mode:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		"bed":
			await ui.fade_to(1.0, 0.6)
			p.health = 100.0
			main.hud.health = 1.0
			await _wait(0.5)
			await ui.fade_to(0.0, 0.8)
		"station":
			await ui.say_lines([
				["YOU", "Guppy's tank. He's already asleep on the warm rock."],
				["RYDER", "More Grubs will bunk there as you collect them. Give it time."],
			])
		"ryder":
			if inside and carried.size() > 0:
				await ui.say("RYDER", "Dump the loot in the chest, kid. Over by the Grub station.")
			else:
				var chats := [
					"Stay sharp out there. Raiders get bolder every week.",
					"If a Grub trusts you, it'll fight for you. Don't waste that.",
					"Stew's on. Don't let it go cold.",
				]
				await ui.say("RYDER", chats[randi() % chats.size()])
		"chest":
			if carried.size() == 0:
				var n := 0
				for k in stash:
					n += int(stash[k])
				await ui.say("YOU", "Stash holds %d item%s." % [n, "" if n == 1 else "s"])
			else:
				for k in carried:
					stash[k] = int(stash.get(k, 0)) + int(carried[k])
				carried.clear()
				home.show_loot_glow(true)
				save()
				main.hud.banner("LOOT STASHED", "", "zone", 2.0)
				await _wait(1.0)
		"hatch":
			if door_open:
				await ui.fade_to(1.0, 0.4)
				_to_lab(lab.arrive_pos, -PI * 0.5)
				await ui.fade_to(0.0, 0.5)
			else:
				await ui.say("YOU", "Ryder said to wait up here for now.")
		"up":
			await ui.fade_to(1.0, 0.4)
			_to_home(home.hatch_pos + Vector3(1.6, 0, 0.4), PI * 0.5)
			await ui.fade_to(0.0, 0.5)
		"pen":
			await ui.say_lines([
				["YOU", "Guppy's friends are in here. Right now it's just the starters Ryder rescued."],
				["RYDER", "Every Grub you catch gets a spot in here. Keep them happy."],
			])
		"capsules":
			if capsules >= 9:
				await ui.say("YOU", "Bag's full. Nine capsules is plenty.")
			else:
				capsules = mini(capsules + 3, 9)
				main.hud.banner("+3 CAPSULES", "Bag: %d" % capsules, "zone", 1.8)
				await _wait(0.8)
		"bench":
			await ui.say_lines([
				["RYDER", "Upgrade bench. Soon you'll tune your Grubs here: damage, speed, glow."],
				["RYDER", "Right now it's still waiting on parts."],
			])
		"train":
			await ui.say("RYDER", "The ring's for drills. Real training comes from the jobs on the computer.")
		"computer":
			computer.open("arsenal" if (arsenal_unlocked and not done and missions.is_active() == false and ui._obj_text.text.contains("Arsenal")) else "training")
			var pick: Array = []
			var cb := func(i: int): pick.append(i)
			computer.mission_chosen.connect(cb, CONNECT_ONE_SHOT)
			await computer.closed
			if computer.mission_chosen.is_connected(cb):
				computer.mission_chosen.disconnect(cb)
			if main.pc_mode:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			if not pick.is_empty():
				missions.start(pick[0])
				door_open = true
		"cage":
			missions.free_grub()
		"door":
			if inside:
				if door_open:
					await _go_outside()
				else:
					await ui.say("YOU", "Not yet. Ryder wants a word first.")
		"cabin_door":
			await _go_inside()
	p.frozen = false
	_busy = false


func _go_outside() -> void:
	await ui.fade_to(1.0, 0.4)
	_to_woods()
	await ui.fade_to(0.0, 0.5)


func _go_inside() -> void:
	await ui.fade_to(1.0, 0.4)
	_to_home(home.door_pos + Vector3(0, 0, 1.4), PI)
	await ui.fade_to(0.0, 0.5)


func _spawn_loot(at: Vector3) -> void:
	for i in LOOT.size():
		var d: Dictionary = LOOT[i]
		var c: Color = d.color
		var node := Node3D.new()
		var a := TAU * float(i) / LOOT.size() + 0.6
		node.position = at + Vector3(cos(a) * 1.6, 0.0, sin(a) * 1.6)
		node.position.y = main.world.height_at(node.position.x, node.position.z) + 0.7
		Mat.mesh(node, Mat.sphere(0.2, 10, 6), Mat.glow(c * 0.6, c, 3.0))
		var l := OmniLight3D.new()
		l.light_color = c
		l.light_energy = 1.6
		l.omni_range = 5.0
		node.add_child(l)
		main.add_child(node)
		_loot_seq += 1
		_loot_nodes["%s#%d" % [d.id, _loot_seq]] = node
	main.sfx.play("victory", -8.0, 0.0)


func _pickup(item_id: String) -> void:
	if not _loot_nodes.has(item_id):
		return
	(_loot_nodes[item_id] as Node3D).queue_free()
	_loot_nodes.erase(item_id)
	var base := item_id.split("#")[0]
	carried[base] = int(carried.get(base, 0)) + 1
	var nm := base
	for d: Dictionary in LOOT:
		if d.id == base:
			nm = d.name
	main.hud.banner(nm.to_upper(), "Picked up", "zone", 1.6)


# ------------------------------------------------------------------ places

func _to_home(local: Vector3, yaw: float) -> void:
	var p: Player = main.player
	inside = true
	place = "home"
	p.global_position = HOME_OFF + local + Vector3(0, 0.1, 0)
	p.velocity = Vector3.ZERO
	p.yaw = yaw
	p.pitch = 0.0
	p.rotation.y = yaw
	p.head.rotation.x = 0.0


func _to_lab(local: Vector3, yaw: float) -> void:
	var p: Player = main.player
	inside = false
	place = "lab"
	p.global_position = LAB_OFF + local + Vector3(0, 0.1, 0)
	p.velocity = Vector3.ZERO
	p.yaw = yaw
	p.pitch = 0.0
	p.rotation.y = yaw
	p.head.rotation.x = 0.0


func _to_woods() -> void:
	var p: Player = main.player
	inside = false
	place = "woods"
	p.global_position = main.world.ground_point(1.0, -2.2) + Vector3(0, 0.1, 0)
	p.velocity = Vector3.ZERO
	p.yaw = 0.0
	p.pitch = 0.0
	p.rotation.y = 0.0
	p.head.rotation.x = 0.0


# ------------------------------------------------------------------ interaction

func _interactables() -> Array:
	var list: Array = []
	if place == "lab":
		var l := LAB_OFF
		list.append({"id": "up", "pos": l + lab.stairs_pos, "r": 2.0, "label": "E   Go upstairs"})
		list.append({"id": "pen", "pos": l + lab.pen_pos, "r": 2.6, "label": "E   Visit the play pen"})
		list.append({"id": "capsules", "pos": l + lab.capsule_pos, "r": 2.0, "label": "E   Grab capsules"})
		list.append({"id": "bench", "pos": l + lab.bench_pos, "r": 1.9, "label": "E   Upgrade bench"})
		list.append({"id": "train", "pos": l + lab.train_pos, "r": 2.2, "label": "E   Training ring"})
		list.append({"id": "computer", "pos": l + lab.computer_pos, "r": 2.0, "label": "E   Use computer"})
	elif inside:
		var h := HOME_OFF
		list.append({"id": "wardrobe", "pos": h + home.wardrobe_pos, "r": 1.9, "label": "E   Change outfit"})
		list.append({"id": "bed", "pos": h + home.bed_pos, "r": 2.2, "label": "E   Rest"})
		list.append({"id": "chest", "pos": h + home.chest_pos, "r": 1.9,
				"label": "E   Stash loot" if carried.size() > 0 else "E   Open stash"})
		list.append({"id": "station", "pos": h + home.station_pos, "r": 1.9, "label": "E   Visit Guppy"})
		list.append({"id": "ryder", "pos": h + home.ryder_pos, "r": 1.9, "label": "E   Talk to Ryder"})
		list.append({"id": "hatch", "pos": h + home.hatch_pos, "r": 1.6, "label": "E   Go downstairs"})
		list.append({"id": "door", "pos": h + home.door_pos, "r": 1.7, "label": "E   Go outside"})
	else:
		list.append({"id": "cabin_door", "pos": main.world.ground_point(1.0, -0.9), "r": 2.2, "label": "E   Go inside"})
		if missions.cage_ready:
			list.append({"id": "cage", "pos": missions.cage_pos(), "r": 2.4, "label": "E   Open the cage"})
		for k in _loot_nodes:
			list.append({"id": "loot_" + k, "pos": (_loot_nodes[k] as Node3D).global_position, "r": 2.6, "label": "E   Pick up"})
	return list


## Who looks where in the opening. By default everyone listening looks at
## whoever is talking, and the speaker looks back at the kid (or, when the kid
## talks, at whoever spoke to him last). _gaze_set() overrides one character.
var _gaze_over := {}
var _last_talker: Node3D


func _gaze_set(who: Node3D, at: Variant) -> void:
	if at == null:
		_gaze_over.erase(who)
	else:
		_gaze_over[who] = at


var _kid_before_talk := ""


func _gaze_update() -> void:
	if not _cast.is_empty():
		_gaze_cast(_cast)
		return
	if intro == null or not is_instance_valid(intro):
		return
	# the kid talks with his hands a little when it's his line
	var kap := PlayerModel.anim_player(intro.kid)
	if kap and kap.has_animation("talk"):
		if StoryUI.speaking == "YOU" and kap.current_animation in ["idle", "nervous"]:
			_kid_before_talk = kap.current_animation
			kap.play("talk", 0.35)
		elif StoryUI.speaking != "YOU" and kap.current_animation == "talk" and _kid_before_talk != "":
			kap.play(_kid_before_talk, 0.45)
			_kid_before_talk = ""
	_gaze_cast({"MOM": intro.mom, "DAD": intro.dad, "YOU": intro.kid, "RYDER": intro.ryder})


func _gaze_cast(cast: Dictionary) -> void:
	var me: Node3D = cast.get("YOU", null)
	var talker: Node3D = cast.get(StoryUI.speaking, null)
	if talker and talker != me:
		_last_talker = talker
	for key: String in cast:
		var who: Node3D = cast[key]
		if who == null or not who.visible:
			continue
		var target: Variant = null
		if _gaze_over.has(who):
			var o: Variant = _gaze_over[who]
			target = _head(o) if o is Node3D else o
		elif talker and talker != who and talker.visible and talker.global_position.distance_to(who.global_position) < 5.0:
			target = _head(talker)
		elif talker == who:
			var other: Node3D = me if who != me else _last_talker
			if other and other.visible and other.global_position.distance_to(who.global_position) < 5.0:
				target = _head(other)
		if target == null:
			target = _head(who) + _facing(who) * 3.0
		Attention.aim(who, target)


func _process(dt: float) -> void:
	_t += dt
	if _cutscene:
		_gaze_update()
		# a camera operator's hands: a slow, tiny drift so no shot is ever frozen
		var sway := Vector3(sin(_t * 0.53) * 0.012 + sin(_t * 1.31) * 0.004, sin(_t * 0.71) * 0.008 + sin(_t * 1.7) * 0.003, 0.0)
		cut_cam.look_at(_look + cut_cam.global_basis * sway * maxf(0.4, cut_cam.global_position.distance_to(_look) * 0.35))
		cut_cam.position.y += sin(_t * 0.8) * 0.0006
	var p: Player = main.player
	if _busy or _cutscene or ui.dialogue_open() or wardrobe.visible or not p.alive:
		ui.show_prompt("")
		_prompt_id = ""
		return
	var best := ""
	var best_d := 1e9
	var label := ""
	for it: Dictionary in _interactables():
		var d: float = p.global_position.distance_to(it.pos)
		if d < float(it.r) and d < best_d:
			best_d = d
			best = it.id
			label = it.label
	_prompt_id = best
	ui.show_prompt(label)


## Phones: tap the prompt itself to use things.
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed and _prompt_id != "" and not _busy \
			and ui.prompt_rect().has_point((e as InputEventScreenTouch).position):
		var id := _prompt_id
		_prompt_id = ""
		get_viewport().set_input_as_handled()
		interacted.emit(id)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_TAB and ui.skippable:
			ui.request_skip()
		elif e.keycode == KEY_E and _prompt_id != "" and not _busy:
			var id := _prompt_id
			_prompt_id = ""
			get_viewport().set_input_as_handled()
			interacted.emit(id)


# ------------------------------------------------------------------ helpers

func _wait(t: float) -> void:
	if ui.skipping:
		return
	await get_tree().create_timer(t).timeout


func _tw(tw: Tween) -> void:
	while tw.is_running() and not ui.skipping:
		await get_tree().process_frame
	if ui.skipping:
		tw.kill()



## Rigged characters play a gesture; the old built-in bodies ignore it.
func _gesture(who: Node3D, clip: String) -> void:
	if who is RyderModel:
		(who as RyderModel).play(clip)



## Dev: stage the opening's close-up moments and snap a fan of camera angles,
## to pick ones where nobody blocks a face.
func shot_lab(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	print("SHOTLAB start")
	var o := INTRO_OFF
	main.world.set_mood("night")
	intro = IntroSet.new()
	intro.position = INTRO_OFF
	main.add_child(intro)
	intro.build()
	cut_cam.make_current()
	_cutscene = true
	_intro_reset()
	var K := o + IntroSet.KID
	intro.set_beams(1.0)
	var mom: ParentModel = intro.mom
	var dad: ParentModel = intro.dad
	intro.mom.position = Vector3(-0.18, 0, 1.7)
	intro.dad.position = Vector3(0.78, 0, 1.85)
	_face(intro.mom, K)
	_face(intro.dad, K)
	_face(intro.kid, o + Vector3(0.2, 0, 1.85))
	mom.pose = "kneel"
	dad.pose = "shoulder"
	var lk := PlayerModel.locket(intro.kid)
	if lk:
		lk.visible = true
	await get_tree().create_timer(2.5).timeout
	main.hud.visible = false
	_cam(o + Vector3(-0.2, 1.6, 4.2), o + Vector3(0.2, 1.0, 1.9), 0.0, Tween.TRANS_SINE, 40.0)
	for who in ["DAD", "MOM", "YOU"]:
		StoryUI.speaking = who
		await get_tree().create_timer(1.2).timeout
		await main._snap(dir, "gaze_%s" % who)
	print("SHOTLAB s1 done")
	get_tree().quit()
	return
	# Ryder kneeling with the kid
	intro.mom.visible = false
	intro.dad.visible = false
	for h in intro.hunters:
		h.visible = false
	var r := intro.ryder
	r.visible = true
	var RP := Vector3(0.62, 0, 3.3)
	r.position = RP
	_face(r, K)
	_face(intro.kid, o + RP)
	if r is RyderModel:
		(r as RyderModel).kneeling = true
	await get_tree().create_timer(2.5).timeout
	for spec in [["ryder", 30], ["ryder", 50], ["ryder", -40], ["kid", -40], ["kid", -60], ["kid", 50]]:
		var who: Node3D = r if spec[0] == "ryder" else intro.kid
		_cu(who, spec[1])
		await get_tree().process_frame
		await get_tree().process_frame
		await main._snap(dir, "s3_%s_%d" % [spec[0], spec[1]])
	for spec in [[-1.0, 2.4], [1.0, 2.4]]:
		_two(r, intro.kid, spec[0], spec[1], 0.1)
		await get_tree().process_frame
		await main._snap(dir, "s3_two_%d" % int(spec[0]))
	_med(r, 30)
	await get_tree().process_frame
	await main._snap(dir, "s3_med")
	print("SHOTLAB done")
	get_tree().quit()
