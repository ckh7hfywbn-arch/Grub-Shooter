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
	var o := INTRO_OFF
	cut_cam.position = o + Vector3(0.2, 0.95, 3.4)
	_look = o + Vector3(0, 1.45, 0)
	cut_cam.look_at(_look)
	cut_cam.make_current()
	_cutscene = true
	ui.fade_to(1.0, 0.0)
	ui.letterbox(true)
	ui.set_skippable(true)

	var steps: Array[Callable] = [_i_parents, _i_leave, _i_wait, _i_ryder]
	for s in steps:
		if ui.skipping:
			break
		await s.call()

	await ui.fade_to(1.0, 0.9)
	ui.letterbox(false)
	ui.set_skippable(false)
	ui.skipping = false
	intro.queue_free()
	intro = null
	await ui.title_card("TEN YEARS LATER", 2.6)


func _i_parents() -> void:
	await ui.title_card("Eight years old. The edge of the glow woods.", 2.8)
	await ui.fade_to(0.0, 1.8)
	await _wait(0.8)
	# mom kneels down to his height; dad talks with his hands
	if intro.mom is ParentModel:
		(intro.mom as ParentModel).pose = "kneel"
	if intro.dad is ParentModel:
		(intro.dad as ParentModel).talking = true
	await ui.say_lines([
		["MOM", "Look at me, sweetheart. You're going to wait right here."],
		["DAD", "This is Guppy. He's yours now. You two take care of each other."],
		["DAD", "Stay by the lantern. Whatever you hear tonight, you stay put."],
		["YOU", "Are you coming back?"],
		["MOM", "We'll come back for you. I promise."],
		["DAD", "They're getting close. They can't find you. Not you."],
		["MOM", "We love you. Don't ever forget that."],
	])


func _i_leave() -> void:
	var o := INTRO_OFF
	for who: Node3D in [intro.mom, intro.dad]:
		if who is ParentModel:
			(who as ParentModel).pose = "idle"
			(who as ParentModel).talking = false
	await _wait(0.9)    # mom stands back up
	var tw := create_tween().set_parallel(true)
	for who: Node3D in [intro.mom, intro.dad]:
		who.rotation.y = -PI * 0.5
		tw.tween_property(who, "position", Vector3(-15.0, 0, who.position.z - 0.4), 7.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_look", o + Vector3(-6.0, 1.2, 0), 5.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(intro.lantern_light, "light_energy", 2.0, 7.0)
	await _tw(tw)
	await _wait(1.0)
	var tw2 := create_tween()
	tw2.tween_property(self, "_look", o + Vector3(0.55, 0.3, 2.2), 2.6).set_trans(Tween.TRANS_SINE)
	await _tw(tw2)
	await _wait(1.2)
	await ui.fade_to(1.0, 1.4)
	await ui.title_card("Hours passed. The glow-caps dimmed.", 2.6)


func _i_wait() -> void:
	intro.mom.visible = false
	intro.dad.visible = false
	var o := INTRO_OFF
	_look = o + Vector3(8.0, 1.2, 1.0)
	intro.ryder.visible = true
	intro.ryder_light.visible = true
	await ui.fade_to(0.0, 1.4)
	var r := intro.ryder
	r.rotation.y = PI * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(r, "position", Vector3(1.6, 0, 1.2), 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_look", o + Vector3(1.6, 1.3, 1.2), 6.5).set_trans(Tween.TRANS_SINE)
	await _tw(tw)


func _i_ryder() -> void:
	var r := intro.ryder
	var tw := create_tween()
	tw.tween_property(r, "rotation:y", PI * 0.85, 0.7)
	await _tw(tw)
	_gesture(r, "wave")
	_look = INTRO_OFF + Vector3(0.6, 1.0, 1.5)
	await ui.say_lines([
		["RYDER", "Well now. A little one, out here at this hour."],
		["YOU", "My parents said to wait."],
		["RYDER", "...Yeah. I bet they did."],
		["RYDER", "Name's Ryder. Raiders sweep this path after dark, and I'm not leaving you for them."],
		["RYDER", "My cabin's warm and the stew's hot. Come on, kid."],
		["YOU", "...Okay."],
	])


func _wake_and_tutorial() -> void:
	main.world.set_mood("day")
	var p: Player = main.player
	var start_ms := Time.get_ticks_msec()
	main.shots_fired = 0
	main.shots_hit = 0
	main.knockouts = 0
	_cutscene = false
	_to_home(home.bed_pos + Vector3(1.9, 0, 0.2), PI * 0.5)
	p.cam.make_current()
	await ui.fade_to(0.0, 1.5)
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

	# Ryder talks, then takes the blaster off the wall
	p.frozen = true
	await ui.say_lines([
		["RYDER", "Morning. Nice fit. Now listen, because this part matters."],
		["RYDER", "Grub Grabbers work these woods. They cage Grubs and sell them off like scrap."],
		["RYDER", "Guppy's been at your side since you were eight. About time he rode with a real Shooter."],
		["RYDER", "Hang on. I've been saving something."],
	])
	await _blaster_handoff()
	await ui.say_lines([
		["RYDER", "That's your blaster. Hold it right and your Grub does the rest."],
		["RYDER", "Guppy rides your shoulder when the blaster's put away. Press H to holster or draw it. Click launches him."],
		["RYDER", "Now come downstairs. There's something else you need to see."],
	])
	await _lab_tour()

	# The lab computer: Ryder's training jobs
	await ui.say_lines([
		["RYDER", "One more thing down here. That computer is how you and Guppy train."],
		["RYDER", "I post jobs on it. Every one you two finish grows your Grub Bond. The stronger the bond, the more he'll show you."],
		["RYDER", "First job's already up. A Raider poking around the north woods. Go take it."],
	])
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
	await ui.say_lines([
		["RYDER", "You're in one piece, and so's Guppy. Good."],
		["RYDER", "I saw that flash from here. He's never trusted anyone like he trusts you."],
		["RYDER", "The computer's got a new tab now. Grub Arsenal. Go take a look at your partner."],
	])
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


func _blaster_handoff() -> void:
	var p: Player = main.player
	var h := HOME_OFF
	_cutscene = true
	ui.letterbox(true)
	_shot(h + Vector3(2.0, 1.7, -1.2), h + home.rack_pos)
	cut_cam.make_current()
	var r := home.ryder
	var walk := create_tween()
	r.rotation.y = 0.0
	walk.tween_property(r, "position", Vector3(5.0, 0, -4.2), 2.0).set_trans(Tween.TRANS_SINE)
	await _tw(walk)
	await _wait(0.5)
	home.rack_blaster.visible = false
	main.sfx.play("alert", -8.0, 0.0)
	await _wait(0.5)
	var back := create_tween()
	back.tween_property(r, "position", Vector3(3.2, 0, -1.8), 1.6).set_trans(Tween.TRANS_SINE)
	await _tw(back)
	var d := cut_cam.position - (r.position + HOME_OFF)
	r.rotation.y = atan2(-d.x, -d.z)
	_gesture(r, "give")
	await _wait(0.6)
	p.armed = true
	p.set_drawn(true)
	main.hud.visible = true
	main.hud.banner("BLASTER ACQUIRED", "Guppy rides with you", "power", 3.2)
	main.sfx.guppy("happy", true, 0.0)
	p.guppy_react("happy")
	await _wait(1.4)
	ui.letterbox(false)
	_cutscene = false
	p.cam.make_current()


func _lab_tour() -> void:
	var p: Player = main.player
	await ui.fade_to(1.0, 0.5)
	home.ryder.visible = false
	lab.ryder.visible = true
	_to_lab(lab.arrive_pos, -PI * 0.5)
	_cutscene = true
	ui.letterbox(true)
	var L := LAB_OFF
	_shot(L + Vector3(-1.0, 2.1, 3.6), L + Vector3(4.6, 0.6, -2.2))
	cut_cam.make_current()
	await ui.fade_to(0.0, 0.7)
	await ui.say_lines([
		["RYDER", "Welcome to the lab. This whole place sits under the shack."],
		["RYDER", "That's the play pen. Grubs you're not using hang out there. Safe, fed, and out of trouble."],
	])
	_shot(L + Vector3(-4.6, 1.8, 0.8), L + Vector3(-9.0, 1.2, -2.4))
	_gesture(lab.ryder, "point")
	await ui.say_lines([
		["RYDER", "Capsules. Empty ones go in your bag. Grubs you find out in the wild ride in them till you get home."],
		["RYDER", "Bring them back here and stow them in the pen, train them, or upgrade them."],
	])
	_shot(L + Vector3(0.0, 2.0, -1.0), L + Vector3(-2.6, 1.0, -5.9))
	_gesture(lab.ryder, "point")
	await ui.say_lines([
		["RYDER", "Upgrade bench and training ring. That's where a good Grub turns into a great one."],
		["RYDER", "Take a few capsules. You'll want them once you start finding wild Grubs."],
	])
	capsules = 3
	main.hud.banner("3 CAPSULES", "Added to your bag", "zone", 2.2)
	ui.letterbox(false)
	_cutscene = false
	p.cam.make_current()
	home.ryder.visible = true
	home.ryder.position = home.ryder_pos
	lab.ryder.visible = false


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


func _process(dt: float) -> void:
	_t += dt
	if _cutscene:
		cut_cam.look_at(_look)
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
			ui.skipping = true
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
