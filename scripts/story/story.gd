class_name Story
extends Node
## Runs the opening: tunnel backstory -> your room in Ryder's cabin ->
## tutorial -> first Raider fight -> bring the loot home.
## After that the cabin is a hub you can come back to any time.

signal interacted(id: String)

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
var done := false
var burst_unlocked := false
var _train_start := 0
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
var _t := 0.0


func setup(m: Node) -> void:
	main = m
	load_save()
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


# ------------------------------------------------------------------ save

func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		done = bool(d.get("done", false))
		burst_unlocked = bool(d.get("burst", false))
		outfit = str(d.get("outfit", "default"))
		var st: Variant = d.get("stash", {})
		if st is Dictionary:
			stash = st


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"done": done, "burst": burst_unlocked, "outfit": outfit, "stash": stash}))


# ------------------------------------------------------------------ flow

func run(skip_to_hub: bool = false) -> void:
	ui.set_fade(1.0)
	var p: Player = main.player
	p.armed = false
	p.frozen = true
	p.burst_unlocked = burst_unlocked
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
	if not burst_unlocked:
		_coach_ready()
	await ui.fade_to(0.0, 0.6)
	main.player.frozen = false
	await _hub_loop("")


func _run_intro() -> void:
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
	p.frozen = false
	door_open = true
	ui.set_objective("Go upstairs, then head outside")
	await _hub_loop("door")

	# Outside
	await _go_outside()
	main.hud.banner("RYDER'S WOODS", "Something's moving up north", "zone", 3.0)
	main.hud.set_hint("Follow the trail north and find the Raider")
	ui.set_objective("Find and defeat the Raider")
	var r: Raider = main.raider
	if r.alive:
		await r.defeated
	await _wait(2.6)
	_spawn_loot(r.global_position)
	ui.set_objective("Pick up the loot  (0/%d)" % LOOT.size())
	await _woods_loop()

	# Back home with loot
	ui.set_objective("Put the loot in the chest")
	await ui.say_lines([
		["RYDER", "You're in one piece. Good. What did he drop?"],
		["RYDER", "Dump it in the chest by the Grub station. Anything we pull off Grabbers goes in there."],
	])
	main.player.frozen = false
	await _hub_loop("chest")
	main.player.frozen = true
	await ui.say_lines([
		["RYDER", "Not bad for a first run. Guppy looks proud of himself."],
		["RYDER", "He's been holding something back, though. Every Obsidian Grit Grub has a second form."],
		["RYDER", "Meet me at the training ring downstairs. Time he showed you."],
	])
	done = true
	save()
	_coach_ready()
	main.player.frozen = false
	await _hub_loop("train")

	var secs := (Time.get_ticks_msec() - start_ms) / 1000
	var acc := "--" if main.shots_fired == 0 else "%d%%" % roundi(100.0 * main.shots_hit / main.shots_fired)
	ui.set_objective("")
	await main.show_results("TUTORIAL COMPLETE", "Home is yours. The woods are waiting.", [
		["TIME", "%d:%02d" % [secs / 60, secs % 60]],
		["RAIDER", "DEFEATED"],
		["LOOT STASHED", "%d / %d" % [LOOT.size(), LOOT.size()]],
		["GUPPY ACCURACY", acc],
		["OBSIDIAN BURST", "UNLOCKED"],
	])
	main.player.frozen = false
	ui.set_objective("")
	main.hud.set_hint("Explore, stash loot, change your fit. Head out when you're ready.")
	await _hub_loop("")


# ------------------------------------------------------------------ Guppy's training

## Ryder waits at the training ring until Guppy has learned the Burst.
func _coach_ready() -> void:
	ui.set_objective("Meet Ryder at the training ring (downstairs)")
	lab.ryder.visible = true
	lab.ryder.position = lab.coach_pos
	lab.ryder.rotation.y = PI * 0.75


func _training() -> void:
	var p: Player = main.player
	_train_start = Time.get_ticks_msec()
	await ui.fade_to(1.0, 0.4)
	_to_lab(lab.train_pos + Vector3(0, 0, 0.6), -PI * 0.5)
	p.set_drawn(true)
	p.power = 0.0
	main.hud.power = 0.0
	_cutscene = true
	ui.letterbox(true)
	var L := LAB_OFF
	_shot(L + Vector3(-1.4, 1.9, 6.2), L + Vector3(4.5, 1.0, 2.6))
	cut_cam.make_current()
	await ui.fade_to(0.0, 0.5)
	await ui.say_lines([
		["RYDER", "Every solid hit Guppy lands charges him up. Fill him all the way and he can turn into living glass."],
		["RYDER", "Obsidian form. Only lasts a second, but it hits like a rockslide."],
		["RYDER", "First, the charge. Targets are coming up. Knock every one of them down."],
	])
	ui.letterbox(false)
	_cutscene = false
	p.cam.make_current()
	# Step 1: land hits to fill the meter for the first time
	p.burst_unlocked = true
	p.burst_hold = true
	var down := 0
	var total := lab.discs.size()
	ui.set_objective("Knock down the targets  (0/%d)" % total)
	main.hud.set_hint("Click to launch Guppy at the targets")
	p.frozen = false
	_busy = true
	for i in total:
		get_tree().create_timer(0.15 * i).timeout.connect(lab.discs[i].pop_up)
	while down < total:
		await _any_disc_hit()
		down += 1
		ui.set_objective("Knock down the targets  (%d/%d)" % [down, total])
		main.sfx.play("ui_tick", -4.0)
	main.hud.set_hint("")
	# Make sure he's full even if a shot or two missed
	await _wait(0.6)
	if p.power < 100.0:
		p.power = 99.0
		p.add_power(5.0)
	p.frozen = true
	await ui.say_lines([
		["GUPPY", "Rrrrk!"],
		["RYDER", "Feel him buzzing? That's a full charge."],
		["RYDER", "Right click and keep steady. Let him change. Then send him into that rock."],
	])
	# Step 2: the Burst
	lab.boulder.visible = true
	lab.boulder.pop_up()
	p.burst_hold = false
	p.frozen = false
	ui.set_objective("Break the boulder with an Obsidian Burst")
	main.hud.set_hint("Right click to use the Obsidian Burst" if main.pc_mode else "Tap POWER to use the Obsidian Burst")
	var broke_flag: Array = []   # lambdas capture by value, so use an array
	lab.boulder.broken.connect(func(_t): broke_flag.append(true), CONNECT_ONE_SHOT)
	var regive := 0.0
	while broke_flag.is_empty():
		await get_tree().process_frame
		# Missed? Ryder tops him back up so you can try again
		if p.power <= 0.0 and not p.charging() and p.guppy_ready:
			regive += get_process_delta_time()
			if regive > 1.2:
				regive = 0.0
				await ui.say("RYDER", "Missed it. Here, he's still got some fire. Again.")
				p.power = 99.0
				p.add_power(5.0)
	main.hud.set_hint("")
	await _wait(1.2)
	p.frozen = true
	burst_unlocked = true
	save()
	main.hud.banner("OBSIDIAN BURST UNLOCKED", "Fill the meter in a fight, then let him loose", "power", 3.4)
	main.sfx.guppy("cheer", true, 0.0)
	p.guppy_react("cheer")
	await _wait(1.6)
	await ui.say_lines([
		["RYDER", "Ha! That's my boy. That's YOUR boy, I mean."],
		["RYDER", "Use it when it counts. A Raider won't stand up to that twice."],
	])
	_busy = false
	p.frozen = false
	ui.set_objective("")


func _any_disc_hit() -> TrainTarget:
	var got: Array = []
	var cbs: Array[Callable] = []
	for d in lab.discs:
		var cb := func(t: TrainTarget): got.append(t)
		d.hit_once.connect(cb, CONNECT_ONE_SHOT)
		cbs.append(cb)
	while got.is_empty():
		await get_tree().process_frame
	for i in lab.discs.size():
		if lab.discs[i].hit_once.is_connected(cbs[i]):
			lab.discs[i].hit_once.disconnect(cbs[i])
	return got[0]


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
	await _wait(0.3)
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
	await ui.say_lines([
		["RYDER", "Capsules. Empty ones go in your bag. Grubs you find out in the wild ride in them till you get home."],
		["RYDER", "Bring them back here and stow them in the pen, train them, or upgrade them."],
	])
	_shot(L + Vector3(0.0, 2.0, -1.0), L + Vector3(-2.6, 1.0, -5.9))
	await ui.say_lines([
		["RYDER", "Upgrade bench and training ring. That's where a good Grub turns into a great one. We'll use it soon."],
		["RYDER", "Take a few capsules. Then head up and outside. You've got a Raider to deal with."],
	])
	capsules = 3
	main.hud.banner("3 CAPSULES", "Added to your bag", "zone", 2.2)
	ui.letterbox(false)
	_cutscene = false
	p.cam.make_current()
	home.ryder.visible = true
	home.ryder.position = home.ryder_pos
	ui.set_objective("Go upstairs, then head outside")


# ------------------------------------------------------------------ hub loop

## Runs the interaction loop until the player uses `target`. An empty
## target means "forever".
func _hub_loop(target: String) -> void:
	while true:
		var id: String = await interacted
		if target != "" and id == target:
			# Ryder and the door are handled by the tutorial itself
			if id != "ryder" and id != "door":
				await _act(id)
			return
		await _act(id)


## What happens when you press E on something.
func _act(id: String) -> void:
	var p: Player = main.player
	_busy = true
	p.frozen = true
	match id:
		"wardrobe":
			wardrobe.open(outfit)
			var o: String = await wardrobe.closed
			outfit = o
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
			if not burst_unlocked:
				await _training()
			else:
				await ui.say("RYDER", "Ring's always open. Keep him sharp.")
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


func _woods_loop() -> void:
	# Pick up loot until the player is ready, then go inside via the cabin door.
	while true:
		var id: String = await interacted
		if id.begins_with("loot_"):
			_pickup(id.trim_prefix("loot_"))
			var n := 0
			for k in carried:
				n += int(carried[k])
			ui.set_objective("Pick up the loot  (%d/%d)" % [n, LOOT.size()] if n < LOOT.size() else "Take the loot home")
		elif id == "cabin_door":
			await _act(id)
			return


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
		_loot_nodes[d.id] = node
	main.sfx.play("victory", -8.0, 0.0)


func _pickup(item_id: String) -> void:
	if not _loot_nodes.has(item_id):
		return
	(_loot_nodes[item_id] as Node3D).queue_free()
	_loot_nodes.erase(item_id)
	carried[item_id] = 1
	var nm := item_id
	for d: Dictionary in LOOT:
		if d.id == item_id:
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
		list.append({"id": "train", "pos": l + lab.train_pos, "r": 2.2,
				"label": "E   Train with Ryder" if not burst_unlocked else "E   Training ring"})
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
