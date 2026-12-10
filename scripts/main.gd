extends Node3D
## Grub Shooter prototype: Ryder's woods and the first Raider fight.

const SPAWN := Vector2(0, -7)
const RAIDER_SPAWN := Vector2(-4, -46)

var world: World
var player: Player
var raider: Raider
var hud: Hud
var touch: TouchControls
var sfx: Sfx
var pause_menu: PauseMenu
var story: Story
var moments: MomentScreens
var loading: LoadingScreen
var title: TitleScreen
static var skip_title_once := false
var shots_fired := 0
var shots_hit := 0
var knockouts := 0
var pc_mode := false
var _won := false
var _slow_until := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var testing := false
	for a in args:
		if a.begins_with("--shots=") or a == "--uitest" or a.begins_with("--pctest=") or a.begins_with("--storytest=") or a.begins_with("--looktest=") or a.begins_with("--guppytest=") or a.begins_with("--guppylook=") or a.begins_with("--ryderlook=") or a.begins_with("--roomlook=") or a.begins_with("--kidlook=") or a.begins_with("--introtest=") or a == "--intromovie" or a == "--hubmovie" or a == "--debriefmovie" or a == "--encmovie" or a.begins_with("--beamlook=") or a.begins_with("--shotlab=") or a.begins_with("--tptest=") or a == "--savetest" or a == "--gaitmovie" or a.begins_with("--packtest=") or a.begins_with("--uishots="):
			testing = true
	# Desktop builds play with mouse and keyboard. "--touch" forces the phone controls.
	pc_mode = (OS.has_feature("pc") or (OS.has_feature("web") and not DisplayServer.is_touchscreen_available())) and not ("--touch" in args)
	GameSettings.load_settings()
	sfx = Sfx.new()
	add_child(sfx)
	MenuScreen.sfx = sfx
	for a in args:
		if a.begins_with("--titletest="):
			_run_titletest(a.trim_prefix("--titletest="))
	if not testing:
		loading = LoadingScreen.new()
		add_child(loading)
		await get_tree().process_frame
		await get_tree().process_frame
	world = World.new()
	add_child(world)
	var steps := world.build_steps()
	for i in steps.size():
		if loading:
			loading.step(float(i) / (steps.size() + 2), steps[i][0])
			await get_tree().process_frame
		steps[i][1].call()

	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	ui.add_child(hud)
	touch = TouchControls.new()
	ui.add_child(touch)
	if pc_mode:
		touch.visible = false
		touch.set_process_input(false)
		touch.set_process(false)

	player = Player.new()
	player.main = self
	player.pc_mode = pc_mode
	player.sens_mult = GameSettings.sens
	player.touch = null if pc_mode else touch
	add_child(player)
	world.attach_spores(player)
	hud.main = self
	hud.player = player
	touch.player = player
	player.died.connect(_on_player_died)

	var music := Music.new()
	music.name = "Music"
	music.main = self
	add_child(music)
	raider = Raider.new()
	raider.main = self
	raider.player = player
	add_child(raider)
	raider.defeated.connect(_on_raider_defeated)

	respawn_player()
	raider.reset_to(world.ground_point(RAIDER_SPAWN.x, RAIDER_SPAWN.y) + Vector3(0, 0.2, 0))

	pause_menu = PauseMenu.new()
	pause_menu.main = self
	add_child(pause_menu)
	moments = MomentScreens.new()
	add_child(moments)
	GameSettings.apply(get_tree())

	var story_on := not testing or "--story" in args
	for a in args:
		if a.begins_with("--storytest=") or a.begins_with("--introtest=") or a.begins_with("--shotlab=") or a == "--intromovie" or a == "--hubmovie" or a == "--debriefmovie" or a == "--encmovie" or a == "--savetest" or a.begins_with("--packtest=") or a.begins_with("--uishots="):
			story_on = true
	if "--nostory" in args:
		story_on = false
	if story_on:
		if loading:
			loading.step(0.92, "Opening the cabin door")
			await get_tree().process_frame
		if "--savetest" in args or " ".join(args).contains("--packtest=") or " ".join(args).contains("--uishots="):
			_savetest_backup = _read_save_text()
			_write_save_text(JSON.stringify(_SAVETEST_PROGRESS))
		story = Story.new()
		add_child(story)
		story.setup(self)
		GameSettings.apply(get_tree())
		if "--freshstory" in args:
			story.reset_progress()
		if loading:
			loading.finish()
		if testing or skip_title_once:
			skip_title_once = false
			if pc_mode and not testing:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			if not " ".join(OS.get_cmdline_user_args()).contains("--shotlab=") and not "--savetest" in args:
				story.run("--hub" in args)
		else:
			_show_title()
	else:
		if loading:
			loading.finish()
		if pc_mode and not testing:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		hud.banner("RYDER'S WOODS", "Home turf", "zone", 3.0)
		if pc_mode:
			hud.set_hint("WASD moves  /  mouse looks  /  click launches Guppy  /  Esc for menu")
		else:
			hud.set_hint("Left side moves  /  right side looks  /  FIRE launches Guppy")
		get_tree().create_timer(6.0).timeout.connect(func():
			if raider.state == "idle":
				hud.set_hint("Something's moving out in the woods. Go see."))

	for a in args:
		if a.begins_with("--shots="):
			_run_shots(a.trim_prefix("--shots="))
		elif a == "--uitest":
			_run_uitest()
		elif a == "--savetest":
			_run_savetest()
		elif a.begins_with("--packtest="):
			_run_packtest(a.trim_prefix("--packtest="))
		elif a.begins_with("--uishots="):
			_run_uishots(a.trim_prefix("--uishots="))
		elif a == "--gaitmovie":
			_run_gaitmovie()
		elif a.begins_with("--pctest="):
			_run_pctest(a.trim_prefix("--pctest="))
		elif a.begins_with("--guppytest="):
			_run_guppytest(a.trim_prefix("--guppytest="))
		elif a.begins_with("--looktest="):
			_run_looktest(a.trim_prefix("--looktest="))
		elif a.begins_with("--guppylook="):
			_run_guppylook(a.trim_prefix("--guppylook="))
		elif a.begins_with("--ryderlook="):
			_run_ryderlook(a.trim_prefix("--ryderlook="))
		elif a.begins_with("--roomlook="):
			_run_roomlook(a.trim_prefix("--roomlook="))
		elif a.begins_with("--kidlook="):
			_run_kidlook(a.trim_prefix("--kidlook="))
		elif a.begins_with("--tptest="):
			_run_tptest(a.trim_prefix("--tptest="))
		elif a.begins_with("--storytest="):
			_run_storytest(a.trim_prefix("--storytest="))
		elif a.begins_with("--shotlab="):
			story.shot_lab(a.trim_prefix("--shotlab="))
		elif a.begins_with("--beamlook="):
			_run_beamlook(a.trim_prefix("--beamlook="))
		elif a.begins_with("--introtest="):
			_run_introtest(a.trim_prefix("--introtest="))
		elif a == "--intromovie":
			_run_intromovie()
		elif a == "--hubmovie":
			story.ui.auto_advance = true
			story.ui.auto_read = 1.2
			story.hub_movie()
		elif a == "--debriefmovie":
			story.ui.auto_advance = true
			story.ui.auto_read = 1.2
			story.debrief_movie()
		elif a == "--encmovie":
			story.ui.auto_advance = true
			story.ui.auto_read = 1.2
			story.enc_movie()


## What the title's save card shows, read from the loaded save.
func _save_info() -> Dictionary:
	var g: Dictionary = story.grubs.get("guppy", {})
	var jobs := 0
	var stars := 0
	if story.missions:
		for m in story.missions.list:
			if bool(m.get("done", false)):
				jobs += 1
				stars += int(m.get("stars", 0))
	return {"name": GrubData.display_name(g), "bond": float(g.get("bond", 44.0)), "bp": int(g.get("bp", 0)),
			"jobs": maxi(jobs, int(g.get("missions", 0))), "stars": maxi(stars, int(g.get("stars", 0)))}


func _show_title() -> void:
	hud.visible = false
	player.frozen = true
	pause_menu.blocked = true
	title = TitleScreen.new()
	title.main = self
	title.has_save = story.has_resumable_save()
	title.save_done = story.done
	title.save_info = _save_info()
	add_child(title)
	title.begin()
	_fullscreen_tip(title)
	var new_game: bool = await title.started
	pause_menu.blocked = false
	apply_title_choice(new_game)
	if pc_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	story.run()


## New Game or Continue, picked on the title screen.
func apply_title_choice(new_game: bool) -> void:
	if new_game:
		# Wipe the file AND everything already loaded from it (Guppy's bond and
		# skills, the mission board, pen Grubs, stash, outfit, seen things).
		Story.erase_save_file()
		story.reset_progress()
	elif not story.done:
		# A save from partway through the opening: the opening replays from the
		# top, so only the look is kept (its rewards must not be granted twice).
		story.reset_progress(true)


## Phones in a browser lose a big part of the screen to the browser's bars.
## Opened from the Home Screen, the game runs full screen, so say how.
func _fullscreen_tip(parent: Node) -> void:
	if pc_mode or not OS.has_feature("web"):
		return
	var standalone = JavaScriptBridge.eval("(window.navigator.standalone === true) || window.matchMedia('(display-mode: fullscreen)').matches || window.matchMedia('(display-mode: standalone)').matches", true)
	if standalone:
		return
	var kit := preload("res://scripts/ui/ui_kit.gd")
	var tip := Label.new()
	tip.text = "PLAY FULL SCREEN:  tap Share (or the menu)  >  Add to Home Screen,  then open Grub Shooter from your home screen"
	tip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tip.offset_top = -48
	tip.offset_bottom = -12
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_override("font", kit.display())
	tip.add_theme_font_size_override("font_size", 22)
	tip.add_theme_color_override("font_color", kit.BRASS)
	tip.add_theme_color_override("font_outline_color", kit.INK)
	tip.add_theme_constant_override("outline_size", 8)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tip)


## Results card at the end of a mission. Waits until the player closes it.
func show_results(title_text: String, sub: String, stats: Array, extra: Dictionary = {}) -> void:
	player.frozen = true
	moments.results(title_text, sub, stats, extra)
	await moments.results_closed
	player.frozen = false
	if pc_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func respawn_player() -> void:
	player.global_position = world.ground_point(SPAWN.x, SPAWN.y) + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.yaw = PI * 0.92
	player.pitch = 0.05
	# the story can put you back at a checkpoint (the treeline above a fight)
	if story and story.checkpoint != Vector2.ZERO:
		player.global_position = world.ground_point(story.checkpoint.x, story.checkpoint.y) + Vector3(0, 0.1, 0)
		player.yaw = story.checkpoint_yaw
		player.rotation.y = player.yaw
	player.health = 100.0
	player.alive = true
	hud.health = 1.0


func spawn_shot(pos: Vector3, dir: Vector3, speed: float, is_player: bool, dmg: float,
		is_power: bool, who: CollisionObject3D) -> void:
	var s := GrubShot.new()
	s.setup(pos, dir, speed, is_player, dmg, is_power, who)
	if is_player:
		s.trim_col = player.trim_color
	add_child(s)
	if is_player:
		shots_fired += 1
		sfx.play("launch", -1.0 if not is_power else 2.0)
		if is_power:
			sfx.guppy("power", true, 0.0)
		elif randf() < 0.65:
			sfx.guppy("launch")
		Sfx.buzz(20 if not is_power else 90)
		s.hit.connect(func(target: Node, d: float):
			var trainee: bool = target is Node and (target as Node).is_in_group("training")
			if trainee:
				player.add_power(d)
				player.on_shot_landed(is_power)
				hud.hitmark(is_power)
				sfx.play("shatter", -4.0)
			if target == raider:
				shots_hit += 1
				player.add_power(d)
				player.on_shot_landed(is_power)
				hud.hitmark(is_power)
				hud.damage_number(raider.global_position + Vector3(0, 2.1, 0), d, is_power)
				hitstop(0.13 if is_power else 0.055)
				Sfx.buzz(35 if not is_power else 140))
	else:
		sfx.play_at("rock_launch", pos, -3.0)


## An enemy caught in the Obsidian Burst shockwave.
func on_blast_hit(target: Node3D, dmg: float) -> void:
	hud.hitmark(true)
	hud.damage_number(target.global_position + Vector3(0, 2.1, 0), dmg, true)


## Freeze the action for a split second so hits land with weight.
func hitstop(secs: float, scale: float = 0.04) -> void:
	slowmo(secs, scale)


func slowmo(secs: float, scale: float) -> void:
	var until := Time.get_ticks_msec() + int(secs * 1000.0)
	if Engine.time_scale < 1.0 and until <= _slow_until:
		return
	_slow_until = until
	Engine.time_scale = minf(Engine.time_scale, scale) if Engine.time_scale < 1.0 else scale


func _notification(what: int) -> void:
	# Alt-tabbing away opens the menu so the mouse is free
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pc_mode and pause_menu and not _won:
		pause_menu.open()


func _process(_dt: float) -> void:
	# Real-clock timer, so slow motion always ends on time
	if Engine.time_scale < 1.0 and Time.get_ticks_msec() >= _slow_until:
		Engine.time_scale = 1.0


func on_raider_engaged() -> void:
	hud.enemy = raider.health / raider.max_health
	hud.enemy_engage()
	hud.set_hint("Take down the Raider")
	hud.banner("GRUB GRABBER!", "Raider spotted", "alert", 2.0)
	sfx.play("alert", -4.0, 0.0)


func _on_raider_defeated() -> void:
	_won = true
	hud.enemy_defeated()
	hud.set_hint("")
	hud.banner("RAIDER DOWN", "Grub Grabber defeated", "victory", 3.2)
	sfx.play_at("raider_down", raider.global_position, 0.0)
	get_tree().create_timer(0.35).timeout.connect(func():
		sfx.play("victory", -3.0, 0.0)
		sfx.guppy("cheer", true, 0.0)
		player.guppy_react("cheer"))


func _on_player_died() -> void:
	knockouts += 1
	moments.knocked_out(2.4)
	Engine.time_scale = 1.0
	get_tree().create_timer(2.6).timeout.connect(func():
		respawn_player()
		hud.enemy_reset()
		if story:
			story.missions.on_player_respawn()
		else:
			raider.reset_to(world.ground_point(RAIDER_SPAWN.x, RAIDER_SPAWN.y) + Vector3(0, 0.2, 0))
		if story == null:
			hud.set_hint("Something's moving out in the woods. Go see."))


# ------------------------------------------------------------ test modes
# Only run when launched with "-- --shots=DIR" or "-- --uitest". Never in normal play.

func _snap(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name + ".png"))
	print("saved ", name)


func _place(pos: Vector3, yaw_deg: float, pitch_deg: float) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.yaw = deg_to_rad(yaw_deg)
	player.pitch = deg_to_rad(pitch_deg)
	player.rotation.y = player.yaw
	player.head.rotation.x = player.pitch


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	e.relative = rel
	Input.parse_input_event(e)


func _run_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	raider.set_physics_process(false)
	await _wait(0.9)
	await _snap(dir, "01_zone_banner")
	await _wait(2.6)
	_place(world.ground_point(-7, -11) + Vector3(0, 0.1, 0), 200, 6)
	await _wait(0.6)
	await _snap(dir, "02_cabin_hint")
	# Fight
	_place(world.ground_point(-4, -36) + Vector3(0, 0.1, 0), 0, -2)
	raider.reset_to(world.ground_point(-4, -46) + Vector3(0, 0.2, 0))
	raider.set_physics_process(true)
	await _wait(0.25)
	await _snap(dir, "03_enemy_intro")
	await _wait(0.6)
	player.try_fire()
	await _wait(0.05)
	await _snap(dir, "04_launched")
	await _wait(0.2)
	await _snap(dir, "05a_hit")
	await _wait(0.1)
	await _snap(dir, "05_returning")
	await _wait(0.33)
	await _snap(dir, "06_locked_in")
	# A clean hit: freeze the Raider, aim at him, fire, catch the impact
	raider.set_physics_process(false)
	var chest := raider.global_position + Vector3(0, 1.25, 0)
	var dd := chest - player.cam.global_position
	player.yaw = atan2(-dd.x, -dd.z)
	player.pitch = atan2(dd.y, Vector2(dd.x, dd.z).length())
	await _wait(0.1)
	var hp0 := raider.health
	player.try_fire()
	for i in 60:
		await get_tree().process_frame
		if raider.health < hp0:
			break
	for i in 4:
		await get_tree().process_frame
	await _snap(dir, "06b_hit_confirm")
	raider.set_physics_process(true)
	await _wait(0.6)
	player.take_damage(48)
	player.add_power(35)
	await _wait(0.12)
	await _snap(dir, "07_hurt")
	player.take_damage(30)
	await _wait(1.6)
	await _snap(dir, "08_critical")
	player.add_power(40)
	await _wait(0.6)
	await _snap(dir, "09_power_ready")
	await _wait(0.4)
	player.try_power()
	await _wait(0.1)
	await _snap(dir, "10_burst")
	await _wait(1.4)
	raider.take_damage(500)
	await _wait(0.35)
	await _snap(dir, "11_defeated")
	await _wait(0.6)
	await _snap(dir, "12_raider_down")
	# bright background readability check: stare into the cabin's lit windows
	_place(world.ground_point(1, -3) + Vector3(0, 0.1, 0), 180, 6)
	await _wait(3.0)
	await _snap(dir, "13_bright")
	get_tree().quit()


var _fails := 0


func _check(name: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok:
		_fails += 1


## Fires Guppy at the outer edges of the Raider's body (no aim assist) and
## checks every one connects.
func _hitbox_test() -> void:
	raider.set_physics_process(false)
	raider.reset_to(world.ground_point(-4, -46) + Vector3(0, 0.2, 0))
	_place(world.ground_point(-4, -31) + Vector3(0, 0.1, 0), 0, 0)
	var to := player.global_position - raider.global_position
	raider.rotation.y = atan2(to.x, to.z)
	await _wait(0.3)
	var spots := {
		"left shoulder": Vector3(-0.5, 1.62, 0), "right shoulder": Vector3(0.48, 1.6, 0),
		"top of head": Vector3(0, 2.02, 0), "boot": Vector3(0.16, 0.12, 0),
		"blaster arm": Vector3(0.34, 1.6, -0.9), "left hand": Vector3(-0.45, 1.0, 0),
		"knee": Vector3(-0.16, 0.5, 0),
	}
	var hits := 0
	for k: String in spots:
		raider.health = raider.max_health
		var target := raider.to_global(spots[k])
		var from := player.cam.global_position
		spawn_shot(from, (target - from).normalized(), 44.0, true, 1.0, false, player)
		await _wait(0.6)
		var ok := raider.health < raider.max_health
		print("   edge shot ", k, ": ", "HIT" if ok else "miss")
		if ok:
			hits += 1
	_check("edge shots land (%d/%d)" % [hits, spots.size()], hits == spots.size())
	# Near misses with aim assist: crosshair a few degrees off his chest
	var assisted := 0
	var offs := [Vector2(4, 0), Vector2(-5, 1), Vector2(6, -2), Vector2(0, 5)]
	for o: Vector2 in offs:
		raider.health = raider.max_health
		var chest := raider.global_position + Vector3(0, 1.25, 0)
		var d := chest - player.cam.global_position
		player.yaw = atan2(-d.x, -d.z) + deg_to_rad(o.x)
		player.pitch = atan2(d.y, Vector2(d.x, d.z).length()) + deg_to_rad(o.y)
		player.rotation.y = player.yaw
		player.head.rotation.x = player.pitch
		await _wait(0.05)
		player.try_fire()
		await _wait(0.9)
		if raider.health < raider.max_health:
			assisted += 1
	_check("near-miss aim gets helped (%d/%d)" % [assisted, offs.size()], assisted == offs.size())
	raider.reset_to(world.ground_point(-4, -46) + Vector3(0, 0.2, 0))


func _run_uitest() -> void:
	raider.set_physics_process(false)
	await _wait(0.5)
	var sz := touch.size
	# joystick
	var jh := touch.joy_home()
	_touch(0, jh, true)
	_drag(0, jh + Vector2(60, 0), Vector2(60, 0))
	await _wait(0.05)
	_check("joystick moves right", touch.move_vector.x > 0.5)
	var p0: Vector3 = player.global_position
	await _wait(0.4)
	_check("player walks", player.global_position.distance_to(p0) > 0.5)
	_touch(0, jh + Vector2(60, 0), false)
	await _wait(0.05)
	_check("joystick released", touch.move_vector == Vector2.ZERO)
	# look
	var y0: float = player.yaw
	var lp := Vector2(sz.x * 0.62, sz.y * 0.45)
	_touch(1, lp, true)
	_drag(1, lp + Vector2(80, 0), Vector2(80, 0))
	await _wait(0.05)
	_touch(1, lp + Vector2(80, 0), false)
	_check("right side drag turns camera", absf(player.yaw - y0) > 0.1)
	# both thumbs at once: walk with the left, look with the right, many small
	# drags interleaved like a phone sends them; the camera turns smoothly
	# (no jumps) and he keeps walking
	await _wait(0.2)
	var p1: Vector3 = player.global_position
	var y1: float = player.yaw
	_touch(0, jh, true)
	_touch(1, lp, true)
	var biggest := 0.0
	var last_yaw: float = player.yaw
	for k in 30:
		_drag(0, jh + Vector2(0, -60), Vector2(0, -2))
		_drag(1, lp + Vector2(4 * (k + 1), 0), Vector2(4, 0))
		await get_tree().process_frame
		biggest = maxf(biggest, absf(wrapf(player.yaw - last_yaw, -PI, PI)))
		last_yaw = player.yaw
	_check("walk + look together: moves", player.global_position.distance_to(p1) > 0.3)
	_check("walk + look together: turns", absf(player.yaw - y1) > 0.1)
	_check("walk + look together: no camera jumps (max %.3f rad/frame)" % biggest, biggest < 0.12)
	# a bogus giant jump from the browser is ignored
	var y2: float = player.yaw
	_drag(1, lp + Vector2(900, 0), Vector2(780, 0))
	await get_tree().process_frame
	await get_tree().process_frame
	_check("huge glitch drag ignored", absf(wrapf(player.yaw - y2, -PI, PI)) < 0.1)
	_touch(0, jh, false)
	_touch(1, lp + Vector2(900, 0), false)
	await _wait(0.1)
	# jump
	await _wait(0.3)
	_touch(2, touch.jump_pos(), true)
	await _wait(0.05)
	_touch(2, touch.jump_pos(), false)
	_check("JUMP button jumps", player.velocity.y > 1.0)
	await _wait(0.8)
	# fire
	_check("Guppy loaded at start", player.guppy_ready)
	_touch(3, touch.fire_pos(), true)
	await _wait(0.05)
	_touch(3, touch.fire_pos(), false)
	_check("FIRE launches Guppy", not player.guppy_ready)
	var shots := get_children().filter(func(n): return n is GrubShot).size()
	_check("Grub shot spawned", shots > 0)
	await _wait(0.7)
	_check("Guppy returns", player.guppy_ready)
	# power unavailable
	_touch(4, touch.power_pos(), true)
	await _wait(0.05)
	_touch(4, touch.power_pos(), false)
	_check("POWER does nothing when empty", player.power == 0.0 and player.guppy_ready)
	# damage
	player.take_damage(30)
	_check("damage lowers health", is_equal_approx(hud.health, 0.7))
	# power charge + use
	player.add_power(60)
	_check("power fills", hud.power >= 1.0)
	await _wait(0.1)
	_touch(5, touch.power_pos(), true)
	await _wait(0.05)
	_touch(5, touch.power_pos(), false)
	_check("POWER fires Obsidian Burst", player.power == 0.0 and not player.guppy_ready)
	await _wait(1.3)
	# raider
	raider.take_damage(10)
	await _wait(0.1)
	_check("Raider engages and shows plate", hud._enemy_state in ["intro", "active"])
	raider.take_damage(500)
	await _wait(0.1)
	_check("Raider defeat shows stamp", hud._enemy_state == "defeat" and not raider.alive)
	await _wait(3.2)
	_check("Raider plate clears", hud._enemy_state == "hidden")
	await _hitbox_test()
	_check("all %d sounds loaded" % Sfx.NAMES.size(), sfx._streams.size() == Sfx.NAMES.size())
	print("UITEST DONE, fails=", _fails)
	get_tree().quit()


## Checks the mouse-and-keyboard controls and the pause menu, with pictures.
func _run_pctest(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	raider.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _wait(0.8)
	_check("PC mode on, touch buttons hidden", pc_mode and not touch.visible and player.touch == null)
	await _snap(dir, "pc1_hud")
	# mouse look
	var y0: float = player.yaw
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(120, 0)
	Input.parse_input_event(mm)
	await _wait(0.3)
	_check("mouse turns camera", absf(player.yaw - y0) > 0.1)
	# walk and sprint
	var k := InputEventKey.new()
	k.keycode = KEY_W
	k.physical_keycode = KEY_W
	k.pressed = true
	Input.parse_input_event(k)
	await _wait(0.8)
	var walk_speed := Vector2(player.velocity.x, player.velocity.z).length()
	var sk := InputEventKey.new()
	sk.keycode = KEY_SHIFT
	sk.physical_keycode = KEY_SHIFT
	sk.pressed = true
	Input.parse_input_event(sk)
	await _wait(0.8)
	var run_speed := Vector2(player.velocity.x, player.velocity.z).length()
	print("   walk ", walk_speed, " sprint ", run_speed)
	_check("W walks", walk_speed > 3.0)
	_check("Shift sprints faster", run_speed > walk_speed * 1.2)
	sk.pressed = false
	Input.parse_input_event(sk)
	k.pressed = false
	Input.parse_input_event(k)
	await _wait(0.5)
	# left click fires
	_check("Guppy loaded", player.guppy_ready)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = true
	Input.parse_input_event(mb)
	await _wait(0.25)
	_check("left click fires Guppy", not player.guppy_ready)
	mb.pressed = false
	Input.parse_input_event(mb)
	await _wait(1.2)
	# right click power
	player.add_power(60)
	await _wait(0.2)
	var rb := InputEventMouseButton.new()
	rb.button_index = MOUSE_BUTTON_RIGHT
	rb.pressed = true
	Input.parse_input_event(rb)
	await _wait(0.25)
	await _wait(0.75)   # the Burst winds up first
	_check("right click fires Obsidian Burst", player.power == 0.0 and not player.guppy_ready)
	rb.pressed = false
	Input.parse_input_event(rb)
	await _wait(1.5)
	# Esc menu
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await _wait(0.3)
	_check("Esc opens menu and pauses", pause_menu.is_open() and get_tree().paused)
	await _snap(dir, "pc2_menu")
	GameSettings.quality = 0
	GameSettings.apply(get_tree())
	_check("Low quality turns shadows off", not _any_sun_shadow())
	GameSettings.quality = 1
	GameSettings.apply(get_tree())
	_check("Medium quality turns shadows on", _any_sun_shadow())
	esc.pressed = false
	Input.parse_input_event(esc)
	await _wait(0.1)
	esc.pressed = true
	Input.parse_input_event(esc)
	await _wait(0.3)
	_check("Esc closes menu and resumes", not pause_menu.is_open() and not get_tree().paused)
	print("PCTEST DONE, fails=", _fails)
	get_tree().quit()


func _any_sun_shadow() -> bool:
	for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		if (n as DirectionalLight3D).shadow_enabled:
			return true
	return false


## Drives the whole story with auto-advanced dialogue and saves screenshots.
func _run_storytest(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	story.done = false
	story.grubs = GrubData.fresh()
	story.arsenal_unlocked = false
	story.seen = {}
	story.pen_guests = []
	story.ui.auto_advance = true
	var n := 0
	# Frames during the opening, one every 2.2s
	while story.ui._obj_text.text == "":
		await _wait(2.2)
		await _snap(dir, "a%02d_intro" % n)
		n += 1
		if n > 140:
			print("TEST FAIL intro never ended")
			get_tree().quit(1)
			return
	print("intro done after ", n, " frames")
	await _until_obj("Find Ryder")
	await _snap(dir, "b01_wake")
	_check("Guppy on the shoulder, no blaster yet", player.holster_locked and not player.drawn)
	player.global_position += Vector3(2, 0, 0)
	await _wait(0.6)
	await _snap(dir, "b02_home")
	# optional: the wardrobe
	story.interacted.emit("wardrobe")
	await _wait(0.8)
	await _snap(dir, "b03_wardrobe")
	story.wardrobe._step(1)
	await _wait(0.4)
	await _snap(dir, "b04_wardrobe2")
	story.wardrobe.close()
	await _wait(0.6)
	# optional: curiosity
	var bond0: float = story.grubs.guppy.bond
	story.interacted.emit("marks")
	await _wait(3.0)
	_check("curiosity grows the bond", story.grubs.guppy.bond > bond0)
	_place(Story.HOME_OFF + Vector3(3.6, 0.1, 3.2), -20, 0)
	await _wait(0.4)
	await _snap(dir, "b05_ryder")
	story.interacted.emit("ryder")
	await _wait(5.0)
	await _snap(dir, "b05b_handoff")
	# out back at the range
	var t := 0.0
	while story._range_targets.size() < 3 or player.frozen:
		await _wait(0.3)
		t += 0.3
		if t > 90.0:
			print("TEST FAIL never reached the range")
			get_tree().quit(1)
			return
	await _wait(1.0)
	await _snap(dir, "c00_range")
	await _wait(0.9)
	await _snap(dir, "c00a_demo")
	await _wait(0.4)
	await _snap(dir, "c00a_demo2")
	await _until_obj("Knock down")
	await _wait(0.5)
	await _snap(dir, "c00b_practice")
	for tg in story._range_targets.duplicate():
		tg.take_damage(10.0)
		await _wait(0.3)
	await _wait(3.8)
	await _snap(dir, "c00c_holster_tip")
	player.set_drawn(false)
	await _wait(3.6)
	await _snap(dir, "c00d_shoulder")
	player.set_drawn(true)
	await _until_obj("pop-up")
	await _wait(1.0)
	await _snap(dir, "c00e_popups")
	for tg in story._range_targets.duplicate():
		if tg.up:
			tg.take_damage(10.0)
			await _wait(0.3)
	t = 0.0
	while not story.missions.is_story():
		await _wait(0.3)
		t += 0.3
		if t > 30.0:
			print("TEST FAIL the story encounter never started")
			get_tree().quit(1)
			return
	await _wait(2.0)
	await _snap(dir, "c00f_raider_call")
	_check("first Raider is a story encounter, not a computer job", story.missions.is_story())
	# the trail and the trap
	_place(world.ground_point(-0.8, -22.5) + Vector3(0, 0.1, 0), 10, -8)
	await _wait(1.2)
	await _snap(dir, "c01_trail")
	_place(world.ground_point(-2.2, -28.5) + Vector3(0, 0.1, 0), 20, -10)
	await _wait(1.2)
	await _snap(dir, "c01a_trap")
	_place(world.ground_point(-3.0, -31.0) + Vector3(0, 0.1, 0), 5, 0)
	await _wait(1.5)
	await _snap(dir, "c01b_light")
	_check("Raider waits, scripted", raider.scripted and raider.state == "idle")
	# the reveal
	_place(world.ground_point(-4.0, -33.5) + Vector3(0, 0.1, 0), 5, 0)
	await _wait(1.4)
	await _snap(dir, "c01c_reveal1")
	await _wait(1.6)
	await _snap(dir, "c01d_reveal2")
	t = 0.0
	while story.missions._stage != "fight":
		await _wait(0.2)
		t += 0.2
		if t > 40.0:
			print("TEST FAIL reveal never handed over to the fight")
			get_tree().quit(1)
			return
	await _wait(0.6)
	await _snap(dir, "c01e_fight")
	_check("Raider engaged after reveal", raider.state == "fight" and not raider.scripted and raider.tutorial)
	# let him wind up once (the tell)
	t = 0.0
	while raider._windup <= 0.0 and t < 8.0:
		await _wait(0.05)
		t += 0.05
	await _wait(0.3)
	await _snap(dir, "c01f_windup")
	# die once: you come back at the treeline and he's still there
	player.take_damage(500)
	await _wait(3.4)
	await _snap(dir, "c01g_respawn")
	_check("respawn at the checkpoint", player.global_position.distance_to(world.ground_point(-3.5, -34.0)) < 3.0 and story.missions.is_story())
	_place(world.ground_point(-4.0, -40.0) + Vector3(0, 0.1, 0), 5, 0)
	await _wait(0.5)
	raider.take_damage(500)
	await _wait(0.25)
	await _snap(dir, "c02_ko")
	await _wait(3.0)
	await _snap(dir, "c02a_smoke")
	_check("cage ready after the story raider", story.missions.cage_ready)
	var bp0: int = story.grubs.guppy.bp
	_place(story.missions.cage_pos() + Vector3(0, 0.1, 2.6), 0, -15)
	story.interacted.emit("cage")
	story.interacted.emit("cage")
	await _wait(1.2)
	await _snap(dir, "c02b_freed")
	while not moments.is_showing_results():
		await _wait(0.2)
	await _wait(2.8)
	await _snap(dir, "c02_results")
	moments._close_results()
	await _wait(2.3)
	await _snap(dir, "c03_unlock_charge")
	await _wait(2.4)
	await _snap(dir, "c05_unlock_roar")
	while player.frozen:
		await _wait(0.2)
	await _wait(0.4)
	await _snap(dir, "c06_power_lit")
	_check("burst unlocked at 50%+", player.burst_unlocked and story.grubs.guppy.bond >= 50.0)
	_check("mission reward granted once", story.grubs.guppy.bp > bp0 and story.grubs.guppy.missions == 1)
	await _until_obj("satchel")
	for k in story._loot_nodes.keys():
		story.interacted.emit("loot_" + k)
		await _wait(0.2)
	_place(story._satchel.global_position + Vector3(0, 0.1, 2.0), 0, -25)
	await _wait(0.6)
	await _snap(dir, "c07_satchel")
	story.ui.auto_read = 1.0
	story.interacted.emit("satchel")
	await _wait(1.0)
	await _snap(dir, "c08_job_order")
	story.ui.auto_read = 0.0
	await _wait(3.5)
	await _snap(dir, "d00_aftermath")
	await _wait(3.0)
	await _snap(dir, "d00b_aftermath")
	t = 0.0
	while not story.done:
		await _wait(0.3)
		t += 0.3
		if t > 60.0:
			print("TEST FAIL aftermath never finished")
			get_tree().quit(1)
			return
	await _wait(1.5)
	await _snap(dir, "d00c_home")
	_check("freed Grub joins the pen exactly once", story.pen_guests.size() == 1)
	_check("encounter cleaned up", story._enc_nodes.is_empty() and not raider.visible and story.checkpoint == Vector2.ZERO)
	story.interacted.emit("cabin_door")
	await _wait(1.5)
	story.interacted.emit("chest")
	await _wait(3.0)
	story.interacted.emit("hatch")
	await _wait(1.6)
	await _snap(dir, "d01_lab")
	story.interacted.emit("computer")
	await _wait(1.0)
	var pc: LabComputer = story.computer
	pc._switch("arsenal")
	await _wait(0.6)
	await _snap(dir, "d02_arsenal")
	pc._switch("stash")
	await _wait(0.6)
	_check("PACK tab opens the pack on materials", story.pack_ui.is_open() and story.pack_ui._cat == "materials")
	await _snap(dir, "d02b_pack")
	story.pack_ui.close_ui()
	await _wait(0.3)
	_check("pack closes back to the terminal", not story.pack_ui.is_open() and pc.is_open())
	story.grubs.guppy.bp = 75
	pc._grub_id = "guppy"
	for sub in ["stats", "skills", "moves", "custom"]:
		pc._sub = sub
		pc._rebuild()
		await _wait(0.7)
		await _snap(dir, "d03_grub_" + sub)
	pc._switch("training")
	await _wait(0.6)
	await _snap(dir, "d04_training_after")
	pc.close_ui()
	while not story.done:
		await _wait(0.3)
	await _wait(0.5)
	# Play a target course from the hub
	var ti := -1
	for i in story.missions.list.size():
		if story.missions.list[i].type == "targets":
			ti = i
	if ti >= 0:
		story.missions.start(ti)
		story._to_woods()
		await _wait(0.5)
		var sp: Vector3 = story.missions._spot
		_place(sp + Vector3(0, 0.1, 10), 0, -6)
		await _wait(1.2)
		await _snap(dir, "e01_targets")
		for d in story.missions._discs.duplicate():
			d.take_damage(12.0)
			await _wait(0.15)
		while not moments.is_showing_results():
			await _wait(0.2)
		await _wait(2.8)
		await _snap(dir, "e02_target_results")
		moments._close_results()
		await _wait(0.5)
	# And a rescue
	var ri := -1
	for i in story.missions.list.size():
		if story.missions.list[i].type == "rescue" and not story.missions.list[i].done:
			ri = i
	if ri >= 0:
		story.missions.start(ri)
		var sp2: Vector3 = story.missions._spot
		_place(sp2 + Vector3(0, 0.1, 6), 0, -10)
		await _wait(1.2)
		await _snap(dir, "e03_rescue")
		raider.take_damage(500)
		await _wait(1.0)
		_check("cage ready after raider", story.missions.cage_ready)
		story.interacted.emit("cage")
		await _wait(1.0)
		await _snap(dir, "e04_freed")
		while not moments.is_showing_results():
			await _wait(0.2)
		moments._close_results()
		await _wait(0.5)
	await _packtest(dir)
	print("bond=", story.grubs.guppy.bond, " bp=", story.grubs.guppy.bp, " missions left=", story.missions.list)
	print("STORY OK stash=", story.stash, " outfit=", story.outfit)
	get_tree().quit()


func _until_obj(sub: String) -> void:
	var t := 0.0
	while not story.ui._obj_text.text.contains(sub):
		await _wait(0.2)
		t += 0.2
		if t > 60.0:
			print("TEST FAIL waiting for objective: ", sub)
			get_tree().quit(1)
			return


## Still shots of the woods for checking the look. Run with --nostory.
func _run_looktest(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	raider.set_physics_process(false)
	player.set_physics_process(false)
	hud.visible = false
	var shots := [
		["w1_spawn", Vector3(0, 0, -7), 175.0, -2.0],
		["w2_yard", Vector3(2, 0, -8.5), 175.0, -4.0],
		["w3_trail", Vector3(-1, 0, -18), 0.0, 2.0],
		["w4_mushroom", Vector3(8, 0, -12), 230.0, 12.0],
		["w5_arch", Vector3(-2, 0, -24), 0.0, 6.0],
		["w6_forest", Vector3(-20, 0, -10), 90.0, 4.0],
		["w7_clearing", Vector3(-4, 0, -40), 180.0, 0.0],
		["w8_skyline", Vector3(-12, 0, 4), 120.0, 8.0],
	]
	await _wait(1.5)
	for s in shots:
		var p: Vector3 = s[1]
		_place(world.ground_point(p.x, p.z) + Vector3(0, 0.1, 0), s[2], s[3])
		await _wait(0.6)
		await _snap(dir, s[0])
	get_tree().quit()


## Third-person check: every body state in the real woods, plus first person
## unchanged. Run: --tptest=DIR --nostory
func _run_tptest(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	raider.set_physics_process(false)
	hud.visible = true
	await _wait(1.2)
	var fails := 0
	var p0 := Vector3(-4, 0, -40)
	_place(world.ground_point(p0.x, p0.z) + Vector3(0, 0.3, 0), 180.0, -8.0)
	await _wait(0.8)
	await _snap(dir, "t00_first_person")
	player.set_third_person(true)
	await _wait(0.6)
	await _snap(dir, "t01_tp_aim_idle")
	var ok := player.cam.position.length() > 1.0 and player.body.visible
	print("TP camera pulled back: ", ok)
	fails += 0 if ok else 1
	var key := func(k: Key, on: bool):
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = on
		Input.parse_input_event(ev)
	key.call(KEY_W, true)
	await _wait(0.7)
	await _snap(dir, "t02_tp_run_drawn")
	print("anim while running: ", player._body_anim)
	key.call(KEY_SHIFT, true)
	await _wait(0.6)
	await _snap(dir, "t03_tp_sprint")
	print("anim while sprinting: ", player._body_anim)
	key.call(KEY_SHIFT, false)
	key.call(KEY_W, false)
	await _wait(0.6)
	player.pitch = 0.55
	await _wait(0.4)
	await _snap(dir, "t03b_tp_aim_up")
	player.pitch = -0.5
	await _wait(0.4)
	await _snap(dir, "t03c_tp_aim_down")
	player.pitch = -0.1
	await _wait(0.3)
	player.try_fire()
	await _wait(0.05)
	await _snap(dir, "t04_tp_shoot")
	await _wait(1.6)
	key.call(KEY_SPACE, true)
	await _wait(0.25)
	key.call(KEY_SPACE, false)
	await _snap(dir, "t05_tp_jump")
	await _wait(1.2)
	key.call(KEY_C, true)
	await _wait(0.6)
	await _snap(dir, "t06_tp_crouch")
	print("crouch eye height: ", snappedf(player.head.position.y, 0.01), " anim ", player._body_anim)
	fails += 0 if player.head.position.y < 1.4 else 1
	key.call(KEY_C, false)
	await _wait(0.5)
	player.set_drawn(false)
	await _wait(0.8)
	await _snap(dir, "t07_tp_holstered_guppy")
	key.call(KEY_W, true)
	await _wait(0.6)
	await _snap(dir, "t08_tp_walk_holstered")
	key.call(KEY_W, false)
	await _wait(0.4)
	key.call(KEY_E, true)
	await _wait(0.25)
	key.call(KEY_E, false)
	await _snap(dir, "t09_tp_interact")
	await _wait(0.8)
	var fwd := -player.cam.global_basis.z
	fwd.y = 0
	raider.activate(player.global_position + fwd.normalized() * 9.0)
	await _wait(0.8)
	await _snap(dir, "t10_tp_raider_alert")
	player.set_drawn(true)
	await _wait(0.6)
	await _snap(dir, "t11_tp_combat_ready")
	player.set_third_person(false)
	await _wait(0.6)
	await _snap(dir, "t12_back_to_first_person")
	ok = player.cam.position.length() < 0.2 and player.viewmodel.visible
	print("FP restored: ", ok)
	fails += 0 if ok else 1
	# Ryder's home, third person, both holstered and drawn
	raider.park()
	var home := Home.new()
	home.position = Story.HOME_OFF
	add_child(home)
	home.build()
	player.set_third_person(true)
	_place(Story.HOME_OFF + Vector3(3.0, 0.1, 4.2), -20.0, -10.0)
	await _wait(1.0)
	await _snap(dir, "t13_home_tp_drawn")
	player.set_drawn(false)
	await _wait(0.8)
	await _snap(dir, "t14_home_tp_holstered")
	player.set_look({"color": "ember", "hair": "night", "pants": "sand", "boots": "coal", "armor": "plate", "gear": "bandolier"})
	await _wait(0.5)
	await _snap(dir, "t15_home_tp_new_look")
	print("TPTEST DONE, fails=", fails)
	get_tree().quit()


## Dev: a Guppy design file under the game's real lighting (woods, home, lab).
## Run: --guppylook=DIR --nostory --gfile=PATH
func _run_guppylook(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var gfile := "/tmp/gconcept/guppy2.glb"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gfile="):
			gfile = a.trim_prefix("--gfile=")
	var GP = load("res://dev/guppy_preview.gd")
	var home := Home.new()
	home.position = Story.HOME_OFF
	add_child(home)
	home.build()
	var lab := Lab.new()
	lab.position = Story.LAB_OFF
	add_child(lab)
	lab.build()
	raider.set_physics_process(false)
	player.set_physics_process(false)
	hud.visible = false
	player.set_drawn(false)
	for n in [player.chamber_guppy, player.shoulder_guppy]:
		if n:
			n.visible = false
	await _wait(1.5)
	var stage := Node3D.new()
	add_child(stage)
	# [name, eye position (null y = woods ground), yaw, both forms on the floor?]
	var shots := [
		["l1_woods_yard", Vector3(2, -1, -8.5), 175.0],
		["l2_woods_trail", Vector3(-1, -1, -18), 0.0],
		["l3_home", Story.HOME_OFF + Vector3(3.6, 0.1, 3.2), -20.0],
		["l4_lab", Story.LAB_OFF + Vector3(-5.6, 0.1, -4.2), 0.0],
	]
	for sp in shots:
		for c in stage.get_children():
			c.free()
		var p: Vector3 = sp[1]
		var woods := p.y < 0.0
		var eye := world.ground_point(p.x, p.z) + Vector3(0, 0.1, 0) if woods else p
		_place(eye, sp[2], -28.0)
		await _wait(0.3)
		var cam: Camera3D = get_viewport().get_camera_3d()
		var fwd := -cam.global_basis.z
		fwd.y = 0
		fwd = fwd.normalized()
		var right := fwd.cross(Vector3.UP)
		for k in 2:
			var at := eye + fwd * 0.95 + right * (-0.16 if k == 0 else 0.16)
			var g: Node3D = GP.spawn(stage, gfile, k == 1, 0.3)
			g.global_position = world.ground_point(at.x, at.z) if woods else Vector3(at.x, eye.y - 0.1, at.z)
			g.look_at(Vector3(cam.global_position.x, g.global_position.y, cam.global_position.z), Vector3.UP)
			g.rotate_y(deg_to_rad(-40.0 if k == 0 else 40.0))
		await _wait(0.5)
		await _snap(dir, sp[0])
		var mid_g := Vector3.ZERO
		for g in stage.get_children():
			mid_g += (g as Node3D).global_position / 2.0
		var dc := Camera3D.new()
		dc.fov = 34.0
		dc.near = 0.02
		add_child(dc)
		Look.add_outline(dc)
		dc.global_position = mid_g - fwd * 0.85 + Vector3(0, 0.3, 0)
		dc.look_at(mid_g + Vector3(0, 0.08, 0), Vector3.UP)
		dc.make_current()
		await _wait(0.3)
		await _snap(dir, sp[0] + "_close")
		cam.make_current()
		dc.queue_free()
	# Ryder and the player in the home, Guppy riding the player's shoulder
	for c in stage.get_children():
		c.free()
	var e2 := Story.HOME_OFF + Vector3(3.6, 0.1, 3.2)
	_place(e2, -20.0, -4.0)
	await _wait(0.3)
	var cam2: Camera3D = get_viewport().get_camera_3d()
	var f2 := -cam2.global_basis.z
	f2.y = 0
	f2 = f2.normalized()
	var r2 := f2.cross(Vector3.UP)
	var mid := e2 + f2 * 3.2
	mid.y = e2.y - 0.1
	var face_cam := Vector3(cam2.global_position.x, mid.y, cam2.global_position.z)
	var ry := RyderArt.build(stage)
	ry.global_position = mid + r2 * 0.7
	ry.look_at(face_cam, Vector3.UP)
	var pl := PlayerArt.build(stage)
	pl.global_position = mid - r2 * 0.7
	pl.look_at(face_cam, Vector3.UP)
	var sh: Node3D = GP.spawn(pl, gfile, false, 0.24)
	sh.position = Vector3(0.22, 1.46, 0.0)
	await _wait(0.5)
	await _snap(dir, "l5_shoulder")
	var fov0 := cam2.fov
	cam2.fov = 20.0
	cam2.look_at(pl.global_position + Vector3(0.1, 1.45, 0), Vector3.UP)
	await _wait(0.3)
	await _snap(dir, "l6_shoulder_close")
	cam2.fov = fov0
	# First person with the blaster holstered: Guppy on the shoulder, standing,
	# walking and sprinting, then with a Raider close by
	for c in stage.get_children():
		c.free()
	player.chamber_guppy.visible = true
	player.shoulder_guppy.visible = true
	player.set_drawn(false)
	player.set_physics_process(true)
	var p3 := Vector3(-4, 0, -40)
	_place(world.ground_point(p3.x, p3.z) + Vector3(0, 0.3, 0), 180.0, -6.0)
	await _wait(1.2)
	await _snap(dir, "s1_shoulder_still")
	var k := InputEventKey.new()
	k.keycode = KEY_W
	k.physical_keycode = KEY_W
	k.pressed = true
	Input.parse_input_event(k)
	await _wait(0.5)
	await _snap(dir, "s2_shoulder_walk")
	var sk := InputEventKey.new()
	sk.keycode = KEY_SHIFT
	sk.physical_keycode = KEY_SHIFT
	sk.pressed = true
	Input.parse_input_event(sk)
	await _wait(0.4)
	await _snap(dir, "s3_shoulder_sprint")
	sk.pressed = false
	Input.parse_input_event(sk)
	k.pressed = false
	Input.parse_input_event(k)
	await _wait(0.6)
	var fwd3 := -player.cam.global_basis.z
	fwd3.y = 0
	raider.activate(player.global_position + fwd3.normalized() * 9.0)
	raider.set_physics_process(false)
	await _wait(1.0)
	await _snap(dir, "s4_shoulder_alert")
	player.set_drawn(true)
	await _wait(1.0)
	await _snap(dir, "s5_blaster_anticipate")
	get_tree().quit()


## Walks through the menus and full-screen moments and saves screenshots.
func _run_titletest(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await _snap(dir, "u01_loading")
	while title == null or not title.is_open():
		await get_tree().process_frame
	await _wait(1.2)
	await _snap(dir, "u02_title")
	title.show_page("settings")
	await _wait(0.6)
	await _snap(dir, "u03_settings")
	title.back()
	title.show_page("controls")
	await _wait(0.6)
	await _snap(dir, "u04_controls")
	title.back()
	title.show_page("credits")
	await _wait(0.6)
	await _snap(dir, "u05_credits")
	title.back()
	await _wait(0.3)
	title._start(true)
	story.ui.auto_advance = false
	await _wait(9.0)
	await _snap(dir, "u06_dialogue")
	story.ui.skip_all = true
	story.ui.skipping = true
	story.ui.auto_advance = true
	while story.ui._obj_text.text == "":
		await _wait(0.3)
	await _wait(1.0)
	player.global_position += Vector3(-2.2, 0, 2.0)
	await _wait(0.6)
	await _snap(dir, "u07_objective_prompt")
	story.capsules = 3
	hud.visible = true
	player.armed = true
	player.set_drawn(true)
	hud.power = 1.0
	player.power = 100.0
	await _wait(0.8)
	await _snap(dir, "u08_hud_full")
	player.set_drawn(false)
	await _wait(0.3)
	await _snap(dir, "u09_hud_holstered")
	moments.knocked_out(2.4)
	await _wait(1.0)
	await _snap(dir, "u10_ko")
	await _wait(2.0)
	moments.results("TUTORIAL COMPLETE", "Home is yours. The woods are waiting.", [["TIME", "4:12"], ["RAIDER", "DEFEATED"], ["LOOT STASHED", "3 / 3"], ["GUPPY ACCURACY", "68%"], ["KNOCKOUTS", "1"]])
	await _wait(1.6)
	await _snap(dir, "u11_results")
	moments._close_results()
	pause_menu.open()
	await _wait(0.6)
	await _snap(dir, "u12_pause")
	print("TITLETEST DONE")
	get_tree().quit()


## Guppy and the Obsidian Burst, frame by frame. Run with --nostory.
func _run_guppytest(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	raider.set_physics_process(false)
	raider.reset_to(world.ground_point(-4, -30) + Vector3(0, 0.2, 0))
	_place(world.ground_point(-4, -20) + Vector3(0, 0.1, 0), 0, -4)
	hud.set_hint("")
	await _wait(1.5)
	if "--fxonly" in OS.get_cmdline_user_args():
		var gp := world.ground_point(2, -30)
		FX.obsidian_burst(self, gp + Vector3(0, 1.0, 0), gp.y)
		for t in [0.1, 0.3, 0.6, 1.0, 1.6]:
			await _wait(0.1 if t == 0.1 else 0.3 if t < 0.7 else 0.4 if t == 1.0 else 0.6)
			await _snap(dir, "fx_%.1f" % t)
		get_tree().quit()
		return
	await _snap(dir, "g01_idle")
	player.power = 100.0
	player.add_power(0)
	await _wait(0.6)
	await _snap(dir, "g02_burst_ready")
	player.try_power()
	await _wait(0.2)
	await _snap(dir, "g03_charging")
	await _wait(0.25)
	await _snap(dir, "g04_charged")
	await _wait(0.12)
	await _snap(dir, "g05_launch")
	var hp0 := raider.health
	await _wait(0.2)
	await _snap(dir, "g06_impact")
	await _wait(0.25)
	await _snap(dir, "g07_spikes")
	await _wait(0.8)
	await _snap(dir, "g08_after")
	print("burst dmg ", hp0 - raider.health)
	# near miss: still catches him in the shockwave
	raider.reset_to(world.ground_point(-4, -30) + Vector3(0, 0.2, 0))
	await _wait(1.5)
	player.power = 100.0
	player.yaw = deg_to_rad(14)
	player.rotation.y = player.yaw
	player.try_power()
	await _wait(1.2)
	print("near miss dmg ", raider.max_health - raider.health)
	await _wait(1.0)
	player.yaw = 0
	player.rotation.y = 0
	player.try_fire()
	await _wait(0.03)
	await _snap(dir, "g09_muzzle")
	await _wait(0.08)
	await _snap(dir, "g10_flight")
	get_tree().quit()



## Dev: a Ryder design (--rfile=GLB) inside his home under the game's lighting,
## next to the player with Guppy on his shoulder.
func _run_ryderlook(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var rfile := "/tmp/rd/ryder_d4.glb"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rfile="):
			rfile = a.trim_prefix("--rfile=")
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var home := Home.new()
	home.position = Story.HOME_OFF
	add_child(home)
	home.build()
	home.ryder.visible = false
	raider.set_physics_process(false)
	player.set_physics_process(false)
	hud.visible = false
	player.set_drawn(false)
	for n in [player.chamber_guppy, player.shoulder_guppy]:
		if n:
			n.visible = false
	await _wait(1.5)
	var stage := Node3D.new()
	add_child(stage)
	var ry := ModelLoader._fit(ModelLoader._load_path(rfile), 1.74)
	stage.add_child(ry)
	RyderModel.finish(ry)
	var at := Story.HOME_OFF + home.ryder_pos
	ry.global_position = at
	var dc := Camera3D.new()
	dc.fov = 40.0
	dc.near = 0.02
	add_child(dc)
	Look.add_outline(dc)
	dc.make_current()
	# shots: [name, camera offset from Ryder, look-at height, yaw Ryder faces]
	var shots := [["h1_home_wide", Vector3(-1.6, 1.55, -3.6), 1.0, 0.0],
			["h2_home_three", Vector3(-1.2, 1.45, -2.0), 1.05, 0.0],
			["h3_home_close", Vector3(-0.35, 1.5, -0.95), 1.38, 0.0]]
	for sp in shots:
		dc.global_position = at + sp[1]
		dc.look_at(at + Vector3(0, sp[2], 0), Vector3.UP)
		ry.look_at(Vector3(dc.global_position.x, ry.global_position.y, dc.global_position.z), Vector3.UP)
		ry.rotate_y(deg_to_rad(-18.0))
		await _wait(0.4)
		await _snap(dir, sp[0])
	# with the player (Guppy on his shoulder) for scale, in the home
	var pl := PlayerModel.build(stage, "default", true, "idle")
	pl.global_position = at + Vector3(-1.0, 0, 0.1)
	dc.global_position = at + Vector3(-0.5, 1.4, -3.3)
	dc.look_at(at + Vector3(-0.5, 0.95, 0), Vector3.UP)
	ry.look_at(Vector3(dc.global_position.x, ry.global_position.y, dc.global_position.z), Vector3.UP)
	pl.look_at(Vector3(dc.global_position.x, pl.global_position.y, dc.global_position.z), Vector3.UP)
	ry.rotate_y(deg_to_rad(-25.0))
	pl.rotate_y(deg_to_rad(25.0))
	await _wait(0.5)
	await _snap(dir, "h4_home_with_player")
	get_tree().quit()



## Dev: Ryder's home and the lab under the game's lighting, with Ryder, the
## player and Guppy, from a few angles (for lighting passes).
func _run_roomlook(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var home := Home.new()
	home.position = Story.HOME_OFF
	add_child(home)
	home.build()
	var lab := Lab.new()
	lab.position = Story.LAB_OFF
	add_child(lab)
	lab.build()
	raider.set_physics_process(false)
	player.set_physics_process(false)
	hud.visible = false
	player.set_drawn(false)
	for n in [player.chamber_guppy, player.shoulder_guppy]:
		if n:
			n.visible = false
	var dc := Camera3D.new()
	dc.fov = 62.0
	dc.near = 0.05
	add_child(dc)
	Look.add_outline(dc)
	dc.make_current()
	var stage := Node3D.new()
	add_child(stage)
	var pl := PlayerModel.build(stage, "default", true, "idle")
	for room in [["home", Story.HOME_OFF, home.ryder_pos, home.ryder], ["lab", Story.LAB_OFF, lab.ryder_pos, lab.ryder]]:
		var at: Vector3 = room[1] + room[2]
		var ry: Node3D = room[3]
		if ry:
			ry.global_position = at
		pl.global_position = at + Vector3(-1.1, 0, 0.2)
		var shots := [["wide", Vector3(-2.6, 1.7, -4.4), Vector3(0, 1.0, 0)],
				["chars", Vector3(-0.6, 1.45, -2.8), Vector3(-0.55, 1.0, 0)],
				["face", Vector3(-0.3, 1.55, -1.1), Vector3(0, 1.42, 0)],
				["room", Vector3(2.5, 1.65, 2.5), Vector3(-1.5, 1.0, -1.5)]]
		for sp in shots:
			dc.global_position = at + sp[1]
			dc.look_at(at + sp[2], Vector3.UP)
			for who in [ry, pl]:
				if who:
					who.visible = true
					who.look_at(Vector3(dc.global_position.x, who.global_position.y, dc.global_position.z), Vector3.UP)
			if ry:
				ry.rotate_y(deg_to_rad(-20.0))
			await _wait(0.6)
			await _snap(dir, "%s_%s" % [room[0], sp[0]])
	# set pieces in the home: [name, camera, look-at] (home coordinates)
	pl.visible = false
	for sp in [["home_bed", Vector3(-2.9, 1.7, 1.2), Vector3(-5.6, 0.8, 3.2)],
			["home_shelves", Vector3(-4.8, 1.7, 2.4), Vector3(-7.3, 1.9, 3.9)],
			["home_door", Vector3(2.4, 1.6, -1.6), Vector3(2.6, 1.3, -5.5)],
			["home_sketches", Vector3(-4.3, 1.7, -2.6), Vector3(-4.55, 1.9, -5.3)],
			["home_wake", Vector3(-5.0, 1.3, 3.0), Vector3(-7.0, 1.6, 0.6)]]:
		dc.global_position = Story.HOME_OFF + sp[1]
		dc.look_at(Story.HOME_OFF + sp[2], Vector3.UP)
		await _wait(0.4)
		await _snap(dir, sp[0])
	get_tree().quit()



## Dev: the kid at each age, the hunter and the locket, in the home's light.
func _run_kidlook(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var home := Home.new()
	home.position = Story.HOME_OFF
	add_child(home)
	home.build()
	home.ryder.visible = false
	raider.set_physics_process(false)
	player.set_physics_process(false)
	hud.visible = false
	player.set_drawn(false)
	for n in [player.chamber_guppy, player.shoulder_guppy]:
		if n:
			n.visible = false
	var dc := Camera3D.new()
	dc.fov = 45.0
	dc.near = 0.02
	add_child(dc)
	Look.add_outline(dc)
	dc.make_current()
	var at := Story.HOME_OFF + home.ryder_pos
	var stage := Node3D.new()
	add_child(stage)
	var x := -1.8
	for age in [8, 11, 14, 17]:
		var k := PlayerModel.build_kid(stage, age, "idle")
		k.global_position = at + Vector3(x, 0, 0)
		x += 0.75
	var adult := PlayerModel.build(stage, "default", true, "idle")
	adult.global_position = at + Vector3(x, 0, 0)
	var hunter := ParentModel.make(stage, "hunter", 1.92)
	hunter.global_position = at + Vector3(x + 0.9, 0, 0)
	hunter.pose = "search"
	var dad := ParentModel.make(stage, "dad", 1.84)
	dad.global_position = at + Vector3(x + 1.8, 0, 0)
	dad.pose = "raise"
	for c in stage.get_children():
		(c as Node3D).rotation.y = PI if c is ParentModel else 0.0
	dc.global_position = at + Vector3(0.1, 1.2, -4.2)
	dc.look_at(at + Vector3(0.1, 0.9, 0), Vector3.UP)
	await _wait(1.6)
	await _snap(dir, "k1_lineup")
	dc.global_position = at + Vector3(-1.8, 0.85, -1.3)
	dc.look_at(at + Vector3(-1.8, 0.75, 0), Vector3.UP)
	await _wait(0.3)
	await _snap(dir, "k2_kid8")
	dc.global_position = at + Vector3(-1.8, 0.78, -0.45)
	dc.look_at(at + Vector3(-1.8, 0.74, 0), Vector3.UP)
	await _wait(0.3)
	await _snap(dir, "k3_locket")
	dc.global_position = at + Vector3(x, 1.5, -0.9)
	dc.look_at(at + Vector3(x, 1.4, 0), Vector3.UP)
	await _wait(0.3)
	await _snap(dir, "k4_adult_locket")
	dc.global_position = at + Vector3(x + 0.9, 1.7, -1.4)
	dc.look_at(at + Vector3(x + 0.9, 1.6, 0), Vector3.UP)
	await _wait(0.3)
	await _snap(dir, "k5_hunter")
	dc.global_position = at + Vector3(-1.8 + 1.5, 1.35, -1.6)
	dc.look_at(at + Vector3(-1.8 + 1.5, 1.2, 0), Vector3.UP)
	await _wait(0.3)
	await _snap(dir, "k6_kid14")
	get_tree().quit()



## Dev: just the opening, a frame every 1.2 s, then quit.
func _run_introtest(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	story.done = false
	story.ui.auto_advance = true
	var n := 0
	var t0 := Time.get_ticks_msec()
	while story.ui._obj_text.text == "" and n < 260:
		await _wait(1.2)
		await _snap(dir, "i%03d" % n)
		n += 1
	print("INTRO TEST done frames=", n, " secs=", (Time.get_ticks_msec() - t0) / 1000.0)
	get_tree().quit()



## Dev: play the opening the way a player sees it (lines held long enough to
## read) and quit at the wake-up. Run with --write-movie to get a video.
func _run_intromovie() -> void:
	story.done = false
	story.ui.auto_advance = true
	story.ui.auto_read = 1.2
	var t := 0.0
	while story.ui._obj_text.text == "" and t < 400.0:
		await _wait(0.5)
		t += 0.5
	await _wait(2.5)
	get_tree().quit()


## Dev: the hunters' lamps in the opening set.
func _run_beamlook(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	world.set_mood("night")
	raider.set_physics_process(false)
	player.set_physics_process(false)
	hud.visible = false
	var o := Story.INTRO_OFF
	var s := IntroSet.new()
	s.position = o
	add_child(s)
	s.build()
	s.set_beams(1.0)
	var dc := Camera3D.new()
	dc.fov = 62.0
	add_child(dc)
	Look.add_outline(dc)
	dc.make_current()
	for i in s.hunters.size():
		s.hunters[i].position = Vector3(-6.0 - i * 2.0, 0, -2.0 + i * 2.2)
		s.hunters[i].rotation.y = PI * 0.5
	dc.global_position = o + Vector3(0.4, 1.0, 3.3)
	dc.look_at(o + Vector3(-8.0, 1.2, 0.0))
	await _wait(1.5)
	await _snap(dir, "b1_near")
	for i in s.hunters.size():
		s.hunters[i].position = Vector3(-14.0 - i * 2.2, 0, -8.0 + i * 0.8)
		s.hunters[i].rotation.y = 1.31
	dc.fov = 36.0
	dc.global_position = o + Vector3(-0.7, 1.0, 3.3)
	dc.look_at(o + Vector3(-15.0, 1.5, -7.5))
	await _wait(0.6)
	await _snap(dir, "b2_far")
	s.set_beams(0.0)
	create_tween().tween_method(s.set_beams, 0.0, 1.0, 2.0)
	await _wait(1.0)
	await _snap(dir, "b3_fading")
	await _wait(2.0)
	await _snap(dir, "b4_after")
	get_tree().quit()



# ------------------------------------------------------------------ save test

## A save from well into the game: everything New Game must wipe.
const _SAVETEST_PROGRESS := {"done": true, "arsenal": true,
	"grubs": {"guppy": {"name": "Guppy", "nickname": "Glassy", "bond": 88.0, "bp": 140,
		"skills": {"damage": 2, "speed": 1, "return": 1, "charge": 2},
		"variant": "nightglass", "missions": 7, "stars": 15}},
	"missions": [{"type": "targets", "title": "TARGET RUN", "spot": 1, "done": true, "stars": 3},
		{"type": "raider", "title": "GRABBER SWEEP", "spot": 2, "done": true, "stars": 2},
		{"type": "rescue", "title": "CAGE BREAK", "spot": 0, "done": false, "stars": 0}],
	"outfit": "default", "look": {"hair": "frost"}, "stash": {"scrap": 3, "shard": 1},
	"seen": {"chest": true, "first_grub": true, "lab_hello": true}, "pen": [1, 1]}
var _savetest_backup := ""


func _read_save_text() -> String:
	if not FileAccess.file_exists(Story.SAVE_PATH):
		return ""
	var f := FileAccess.open(Story.SAVE_PATH, FileAccess.READ)
	return f.get_as_text() if f else ""


func _write_save_text(text: String) -> void:
	var f := FileAccess.open(Story.SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()


func _fresh_checks(tag: String, keep_look: bool) -> void:
	var g: Dictionary = story.grubs.guppy
	var f: Dictionary = GrubData.fresh().guppy
	_check(tag + ": story not done", not story.done)
	_check(tag + ": arsenal locked", not story.arsenal_unlocked)
	_check(tag + ": Guppy bond fresh", float(g.bond) == float(f.bond))
	_check(tag + ": Guppy BP fresh", int(g.bp) == 0)
	_check(tag + ": Guppy skills fresh", JSON.stringify(g.skills) == JSON.stringify(f.skills))
	_check(tag + ": Guppy nickname/missions/stars fresh", str(g.nickname) == "" and int(g.missions) == 0 and int(g.stars) == 0)
	_check(tag + ": player uses fresh Guppy", player.grub == g and not player.burst_unlocked)
	_check(tag + ": stash empty", story.stash.is_empty())
	_check(tag + ": pack empty", story.inventory.counts.is_empty() and story.inventory.weapons.is_empty() and story.inventory.equipped_mods().is_empty() and str(story.inventory.equipped.quick) == "")
	_check(tag + ": seen empty", story.seen.is_empty())
	_check(tag + ": pen empty", story.pen_guests.is_empty() and story.lab._guests.is_empty())
	_check(tag + ": lab residents kept", story.lab._grubs.size() > 0)
	_check(tag + ": Ryder hidden in lab", not story.lab.ryder.visible)
	_check(tag + ": no checkpoint", story.checkpoint == Vector2.ZERO)
	var ml: Array = story.missions.list
	var fresh_board := ml.size() == 3 and str(ml[0].type) == "raider" and str(ml[0].title) == "RAIDER PATROL"
	for m: Dictionary in ml:
		fresh_board = fresh_board and not bool(m.done) and int(m.stars) == 0
	_check(tag + ": mission board fresh", fresh_board)
	_check(tag + ": no mission running", not story.missions.is_active())
	if keep_look:
		_check(tag + ": look kept", str(story.look.hair) == "frost")
	else:
		_check(tag + ": look reset", JSON.stringify(story.look) == JSON.stringify(PlayerLook.defaults()) and story.outfit == "default")


## Loads a well-progressed save, picks New Game, and checks nothing carries
## over; then checks Continue on a mid-opening save and a broken save file.
## Puts the real save file back afterwards. Prints SAVETEST DONE, fails=N.
func _run_savetest() -> void:
	await get_tree().process_frame
	# 1. A finished-story save loads and offers Continue
	_check("progressed save offers Continue", story.has_resumable_save())
	_check("progressed save loaded: done", story.done)
	_check("progressed save loaded: bond", float(story.grubs.guppy.bond) == 88.0)
	_check("progressed save loaded: pen guests built", story.lab._guests.size() == 2)
	_check("progressed save loaded: mission board", bool(story.missions.list[0].done))
	_check("old stash save migrates into the pack", story.inventory.count("scrap") == 3 and story.inventory.count("shard") == 1)
	_check("finished save owns and holds the blaster", story.inventory.weapons.has("grub_blaster") and story.inventory.weapon_ready())
	# Continue keeps everything
	apply_title_choice(false)
	_check("Continue keeps a finished save", story.done and int(story.grubs.guppy.bp) == 140 and story.stash.size() == 2)
	# 2. New Game wipes file and memory
	apply_title_choice(true)
	_check("New Game erases the save file", not FileAccess.file_exists(Story.SAVE_PATH))
	_check("New Game: no Continue afterwards", not story.has_resumable_save())
	_fresh_checks("New Game", false)
	# a save right after New Game holds only fresh progress
	story.save()
	var d: Variant = JSON.parse_string(_read_save_text())
	_check("save after New Game is fresh", d is Dictionary and not bool(d.done) and float(d.grubs.guppy.bond) == float(GrubData.fresh().guppy.bond) and (d.stash as Dictionary).is_empty() and (d.pen as Array).is_empty())
	# 3. A save from partway through the opening: Continue is offered, the
	# opening replays with fresh progress, only the look is kept
	var mid: Dictionary = _SAVETEST_PROGRESS.duplicate(true)
	mid.done = false
	mid.pen = []
	_write_save_text(JSON.stringify(mid))
	story.load_save()
	_check("mid-opening save offers Continue", story.has_resumable_save() and not story.done)
	apply_title_choice(false)
	_fresh_checks("Continue mid-opening", true)
	# 4. A broken file is not a save
	_write_save_text("{not json")
	story.reset_progress()
	story.load_save()
	_check("broken save: no Continue", not story.has_resumable_save())
	_check("broken save: nothing loaded", not story.done and float(story.grubs.guppy.bond) == float(GrubData.fresh().guppy.bond))
	# 5. A mission list that isn't one is ignored
	var bad: Dictionary = _SAVETEST_PROGRESS.duplicate(true)
	bad.missions = [1, 2, 3]
	_write_save_text(JSON.stringify(bad))
	story.reset_progress()
	story.load_save()
	_check("bad mission list ignored", story.mission_list_saved.is_empty())
	# 6b. The pack: add, remove, limits, crafting, equipping, using, saving
	_write_save_text(JSON.stringify(_SAVETEST_PROGRESS))
	story.reset_progress()
	story.load_save()
	apply_title_choice(false)
	player.apply_grub(story.grubs.guppy)   # story.run() does this in the game
	await _invtest_checks()
	await _settingstest_checks()
	# 6. Restart Story's erase
	Story.erase_save_file()
	_check("erase removes the file", not FileAccess.file_exists(Story.SAVE_PATH))
	# put the real save back
	if _savetest_backup != "":
		_write_save_text(_savetest_backup)
	print("SAVETEST DONE, fails=", _fails)
	get_tree().quit()



## Every screen in the game, one shot each, for UI review. Run from the hub
## (--hub) with a display. Restores the real save. Prints UISHOTS DONE.
func _run_uishots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	story.reset_progress()
	story.done = true
	story.arsenal_unlocked = true
	story.inventory.grant_weapon("grub_blaster")
	story.inventory.add("fiber", 4, false)
	story.inventory.add("bandage", 2, false)
	story.inventory.add("scrap", 3, false)
	story.inventory.add("capsule", 6, false)
	_apply_settings_for_shots()
	await _wait(6.0)
	var ui: StoryUI = story.ui
	ui.auto_advance = true
	ui.auto_read = 3.0
	# --- loading screen
	var ls := LoadingScreen.new()
	add_child(ls)
	ls.step(0.46, "Growing the grass")
	await _wait(0.6)
	await _snap(dir, "u00_loading")
	ls.queue_free()
	await _wait(0.2)
	# --- title
	await _title_shots(dir)
	# --- HUD at home with a prompt in front
	await _wait(0.5)
	await _snap(dir, "u02_hud_home")
	# --- the woods: HUD, objective, interaction prompt
	story._to_woods()
	await _wait(1.6)
	ui.set_objective("Knock down the targets  (1/3)")
	await _wait(0.6)
	await _snap(dir, "u03_hud_woods")
	# combat state: enemy bar, low health, full meter
	hud.enemy_engage()
	hud.enemy = 0.55
	player.health = 24.0
	hud.health = 0.24
	player.power = 100.0
	hud.power = 1.0
	await _wait(0.8)
	await _snap(dir, "u04_hud_combat")
	player.health = 100.0
	hud.health = 1.0
	hud.enemy_reset()
	ui.set_objective("")
	# notifications: banner + item toasts
	hud.banner("LOOT STASHED", "3 items in the chest", "loot", 3.0)
	story.inventory.add("shard", 1)
	story.inventory.add("lock", 2)
	await _wait(0.7)
	await _snap(dir, "u05_notify")
	await _wait(2.5)
	# dialogue + bark
	ui.say("RYDER", "Easy, kid. Guppy knows the woods better than you do. Follow his lead.")
	await _wait(1.6)
	await _snap(dir, "u06_dialogue")
	await _wait(4.0)
	ui.bark("YOU", "Tough stuff. Three of these twist into a bandage.", 3.0)
	await _wait(0.6)
	await _snap(dir, "u07_bark")
	await _wait(3.0)
	# results + KO
	moments.results("JOB DONE", "Treeline targets cleared", [["TIME", "1:12"], ["TARGETS", "3 / 3"], ["ACCURACY", "75%"]], {"stars": 3, "bond": 4, "bp": 20})
	await _wait(1.6)
	await _snap(dir, "u08_results")
	moments._close_results()
	await _wait(0.6)
	moments.knocked_out(2.5)
	await _wait(0.9)
	await _snap(dir, "u09_ko")
	await _wait(2.4)
	# pause, settings, controls
	pause_menu.open()
	await _wait(0.5)
	await _snap(dir, "u10_pause")
	pause_menu.show_page("settings")
	await _wait(0.5)
	await _snap(dir, "u11_settings")
	for ti in [1, 2, 3]:
		pause_menu._tab_cycle.call(1)
		await _wait(0.4)
		await _snap(dir, "u11%s_settings" % ["", "b", "c", "d"][ti])
	pause_menu._tab_cycle.call(1)
	await _wait(0.2)
	pause_menu.show_page("controls")
	await _wait(0.5)
	await _snap(dir, "u12_controls")
	pause_menu.close()
	await _wait(0.4)
	# lab terminal
	story._to_lab(story.lab.arrive_pos, -PI * 0.5)
	await _wait(1.2)
	await _snap(dir, "u13_lab_hud")
	story.computer.open("training")
	await _wait(0.6)
	await _snap(dir, "u14_lab_training")
	story.computer._switch("arsenal")
	await _wait(0.4)
	await _snap(dir, "u15_lab_arsenal")
	story.computer._grub_id = "guppy"
	story.computer._sub = "skills"
	story.computer._rebuild()
	await _wait(0.8)
	await _snap(dir, "u16_lab_grub")
	story.computer.close_ui()
	await _wait(0.3)
	# pack
	story.pack_ui.open("items", "consumables")
	await _wait(0.6)
	await _snap(dir, "u17_pack_items")
	story.pack_ui.switch_tab("equip")
	await _wait(0.6)
	await _snap(dir, "u18_pack_equip")
	story.pack_ui.switch_tab("grubs")
	await _wait(0.8)
	await _snap(dir, "u19_pack_character")
	story.pack_ui.switch_tab("profile")
	await _wait(1.0)
	await _snap(dir, "u19b_pack_profile")
	story.pack_ui.close_ui()
	await _wait(0.3)
	# a note (the job order style)
	ui.show_note("GRUB RECOVERY  ·  JOB ORDER", "Recover one Obsidian Grit Grub from the Tanner place. Live capture only.", "CREW FOUR")
	await _wait(1.2)
	await _snap(dir, "u20_note")
	if _savetest_backup != "":
		_write_save_text(_savetest_backup)
	else:
		Story.erase_save_file()
	print("UISHOTS DONE")
	get_tree().quit()


func _apply_settings_for_shots() -> void:
	GameSettings.show_fps = false


func _title_shots(dir: String) -> void:
	hud.visible = false
	var t := TitleScreen.new()
	t.main = self
	t.has_save = true
	t.save_done = true
	t.save_info = _save_info()
	add_child(t)
	t.begin()
	await _wait(1.0)
	await _snap(dir, "u01_title")
	t.show_page("settings")
	await _wait(0.5)
	await _snap(dir, "u01b_title_settings")
	t.close_menu()
	t.cam.queue_free()
	t.queue_free()
	player.cam.make_current()
	hud.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Just the pack test, from the hub with a finished story (quick to rerun).
## Restores the real save afterwards. Prints PACKTEST DONE, fails=N.
func _run_packtest(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	story.reset_progress()
	story.done = true
	story.arsenal_unlocked = true
	story.inventory.grant_weapon("grub_blaster")
	await _wait(6.0)
	await _packtest(dir)
	if _savetest_backup != "":
		_write_save_text(_savetest_backup)
	else:
		Story.erase_save_file()
	print("PACKTEST DONE, fails=", _fails)
	get_tree().quit()


## Ryder's pack driven through its own screen: the buttons, slots, drag and
## drop and keys a player uses. Screenshots of every tab.
func _packtest(dir: String) -> void:
	var inv: Inventory = story.inventory
	var pk: InventoryScreen = story.pack_ui
	inv.add("fiber", 6)
	inv.add("scrap", 4)
	inv.add("lock", 3)
	inv.add("shard", 2)
	await _wait(0.4)
	_check("pack: pickup toasts on the HUD", hud._toasts.size() > 0)
	await _snap(dir, "f00_toasts")
	# open it the way a player does
	if pc_mode:
		var ki := InputEventKey.new()
		ki.keycode = KEY_I
		ki.pressed = true
		Input.parse_input_event(ki)
	else:
		_touch(0, hud.pack_rect.get_center(), true)
		await get_tree().process_frame
		_touch(0, hud.pack_rect.get_center(), false)
	await _wait(0.5)
	_check("pack opens from " + ("I key" if pc_mode else "the pack button"), pk.is_open() and get_tree().paused)
	pk.select_cat("materials")
	await _wait(0.6)
	var cards := pk.find_all(InventoryScreen.ItemCard)
	_check("materials page shows every stack", cards.size() == inv.stacks().filter(func(x: Dictionary) -> bool: return str(Items.def(x.id).cat) == "materials").size())
	await _snap(dir, "f01_pack_items")
	# crafting a bandage with the CRAFT button
	pk.switch_tab("craft")
	await _wait(0.4)
	var rcs := pk.find_all(InventoryScreen.RecipeCard)
	_check("crafting lists every recipe", rcs.size() == Items.RECIPES.size())
	await _snap(dir, "f02_craft_field")
	(rcs[0].get_child(0) as PlateButton).pressed.emit()
	_check("CRAFT button makes a bandage", inv.count("bandage") == 1 and inv.count("fiber") == 3)
	rcs = pk.find_all(InventoryScreen.RecipeCard)
	(rcs[1].get_child(0) as PlateButton).pressed.emit()
	_check("mod recipe refused away from the bench", inv.count("mod_barrel") == 0 and pk._toast == "NEEDS THE UPGRADE BENCH")
	# at the bench every recipe works
	pk.close_ui()
	await _wait(0.2)
	pk.open("craft", "", true)
	await _wait(0.4)
	rcs = pk.find_all(InventoryScreen.RecipeCard)
	(rcs[1].get_child(0) as PlateButton).pressed.emit()
	rcs = pk.find_all(InventoryScreen.RecipeCard)
	(rcs[3].get_child(0) as PlateButton).pressed.emit()
	_check("bench crafts mods", inv.count("mod_barrel") == 1 and inv.count("mod_focus") == 1)
	await _wait(0.3)
	await _snap(dir, "f03_craft_bench")
	# equipment: drag and drop, slot presses, comparison
	pk.switch_tab("equip")
	await _wait(0.5)
	var slots := {}
	for sb in pk.find_all(InventoryScreen.SlotBox):
		slots[(sb as InventoryScreen.SlotBox).slot] = sb
	_check("equipment shows every slot", slots.size() == Items.SLOTS.size())
	var bs: InventoryScreen.SlotBox = slots.mod_barrel
	_check("barrel slot accepts the barrel mod", bs._can_drop_data(Vector2.ZERO, {"pack_item": "mod_barrel", "from": ""}))
	_check("barrel slot refuses a bandage", not bs._can_drop_data(Vector2.ZERO, {"pack_item": "bandage", "from": ""}))
	bs._drop_data(Vector2.ZERO, {"pack_item": "mod_barrel", "from": ""})
	_check("drop equips the mod and the blaster uses it", str(inv.equipped.mod_barrel) == "mod_barrel" and player.mods.has("mod_barrel"))
	await _wait(0.2)
	var drop: Control = pk.find_all(InventoryScreen.PackDrop)[0]
	drop.call("_drop_data", Vector2.ZERO, {"pack_item": "mod_barrel", "from": "mod_barrel"})
	_check("drag back to the pack unequips", str(inv.equipped.mod_barrel) == "" and inv.count("mod_barrel") == 1)
	await _wait(0.2)
	pk.slot_pressed("mod_barrel")
	pk.slot_pressed("mod_core")
	_check("slot press equips the matching mod", str(inv.equipped.mod_barrel) == "mod_barrel" and str(inv.equipped.mod_core) == "mod_focus")
	if story.can_put_blaster_away():
		pk.slot_pressed("primary")
		_check("primary slot puts the blaster away", not inv.weapon_ready() and not player.weapon_equipped)
		pk.slot_pressed("primary")
		_check("primary slot equips it again", inv.weapon_ready() and player.weapon_equipped)
	else:
		pk.slot_pressed("primary")
		_check("blaster stays equipped while a job needs it", inv.weapon_ready() and player.weapon_equipped and pk._toast == "YOU NEED THE BLASTER RIGHT NOW")
	_check("crafted bandage went to quick use", str(inv.equipped.quick) == "bandage")
	pk.slot_pressed("quick")
	_check("quick slot press cycles to empty", str(inv.equipped.quick) == "")
	pk.slot_pressed("quick")
	_check("quick slot press assigns the bandage", str(inv.equipped.quick) == "bandage")
	pk.slot_pressed("secondary")
	_check("secondary slot is locked", pk._toast == "NO SIDEARM YET")
	await _wait(0.4)
	await _snap(dir, "f04_equip")
	inv.unequip("mod_core")
	pk.rebuild(false)
	pk._cmp = "mod_focus"
	await _wait(0.3)
	await _snap(dir, "f05_equip_compare")
	pk._cmp = ""
	inv.equip("mod_core", "mod_focus")
	# grubs
	pk.switch_tab("grubs")
	await _wait(0.8)
	_check("grubs tab shows Guppy in 3D", pk._model != null and is_instance_valid(pk._model))
	await _snap(dir, "f06_grubs")
	# items: equipment page with the equipped tags, then the selected detail
	pk.switch_tab("items")
	pk.select_cat("equipment")
	await _wait(0.6)
	await _snap(dir, "f07_items_equipment")
	pk.select_cat("consumables")
	await _wait(0.4)
	var bcard: InventoryScreen.ItemCard = pk.find_all(InventoryScreen.ItemCard)[0]
	pk.select_entry(bcard.e)
	player.health = 40.0
	(pk._acts.get_child(0) as PlateButton).pressed.emit()
	_check("USE button heals with a real bandage", player.health == 75.0 and inv.count("bandage") == 0)
	player.health = 100.0
	pk.select_cat("discoveries")
	await _wait(0.5)
	await _snap(dir, "f08_discoveries")
	# keys: ] cycles tabs, Esc closes and unpauses
	var kb := InputEventKey.new()
	kb.keycode = KEY_BRACKETRIGHT
	kb.pressed = true
	Input.parse_input_event(kb)
	await _wait(0.2)
	_check("] goes to the next tab", pk._tab == "equip")
	var ke := InputEventKey.new()
	ke.keycode = KEY_ESCAPE
	ke.pressed = true
	Input.parse_input_event(ke)
	await _wait(0.3)
	_check("Esc closes the pack and unpauses", not pk.is_open() and not get_tree().paused and not pause_menu.is_open())
	_check("pack saved on close", (JSON.parse_string(_read_save_text()) as Dictionary).inv.equipped.mod_core == "mod_focus")
	await _wait(0.5)
	# the controls page lists the pack keys and still fits
	pause_menu.open()
	pause_menu.show_page("controls")
	await _wait(0.5)
	await _snap(dir, "f09_controls")
	pause_menu.close()
	await _wait(0.3)


## Every pack rule against the real story, player and save file.
## Every option on the settings page reaches the system it names. Restores the
## player's own settings file afterwards.
func _settingstest_checks() -> void:
	var cf := ConfigFile.new()
	var had := cf.load(GameSettings.PATH) == OK
	var tree := get_tree()
	GameSettings.fov = 92.0
	GameSettings.apply(tree)
	await _wait(0.1)
	_check("FOV setting moves the camera", is_equal_approx(player.cam.fov, 92.0))
	GameSettings.sens = 2.0
	GameSettings.apply(tree)
	_check("look speed reaches the player", is_equal_approx(player.sens_mult, 2.0))
	GameSettings.music_vol = 0.5
	GameSettings.sfx_vol = 0.25
	GameSettings.apply(tree)
	_check("music volume sets the Music bus", absf(AudioServer.get_bus_volume_db(GameSettings.bus("Music")) - linear_to_db(0.5)) < 0.01)
	_check("effects volume sets the SFX bus", absf(AudioServer.get_bus_volume_db(GameSettings.bus("SFX")) - linear_to_db(0.25)) < 0.01)
	GameSettings.sfx_vol = 0.0
	GameSettings.apply(tree)
	_check("effects at 0 mutes the SFX bus", AudioServer.is_bus_mute(GameSettings.bus("SFX")))
	var sp: AudioStreamPlayer = null
	for c in sfx.get_children():
		if c is AudioStreamPlayer:
			sp = c
			break
	_check("sound effects play on the SFX bus", sp == null or sp.bus == "SFX")
	GameSettings.render_scale = 0.6
	GameSettings.quality = 2
	GameSettings.apply(tree)
	_check("render scale sets the 3D resolution", is_equal_approx(tree.root.scaling_3d_scale, 0.6))
	GameSettings.quality = 0
	GameSettings.render_scale = 1.0
	GameSettings.apply(tree)
	_check("Low quality caps render scale at 75%", is_equal_approx(tree.root.scaling_3d_scale, 0.75))
	GameSettings.max_fps = 60
	GameSettings.apply(tree)
	_check("frame cap sets the engine limit", Engine.max_fps == 60)
	GameSettings.text_size = 2
	story.ui._apply_text_settings()
	_check("large subtitles grow the dialogue text", story.ui._text.get_theme_font_size("font_size") == GameSettings.text_px(32 if story.ui.touch_mode else 24) and GameSettings.text_px(24) == 30)
	GameSettings.shake = 0
	_check("shake off zeroes the shake multiplier", GameSettings.shake_mult() == 0.0)
	GameSettings.flashes = false
	_check("soft flashes dim full-screen flashes", GameSettings.flash_mult() < 0.5)
	GameSettings.crosshair = 2
	_check("large crosshair scales up", GameSettings.crosshair_scale() > 1.0)
	GameSettings.invert_y = true
	_check("invert look is stored", GameSettings.invert_y)
	# put everything back the way the player had it
	if had:
		cf.save(GameSettings.PATH)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.PATH))
	GameSettings.fov = 78.0
	GameSettings.render_scale = 1.0
	GameSettings.quality = 1
	GameSettings.max_fps = 0
	GameSettings.music_vol = 0.8
	GameSettings.sfx_vol = 1.0
	GameSettings.sens = 1.0
	GameSettings.text_size = 1
	GameSettings.shake = 2
	GameSettings.flashes = true
	GameSettings.crosshair = 1
	GameSettings.invert_y = false
	GameSettings.load_settings()
	GameSettings.apply(tree)


func _invtest_checks() -> void:
	var inv: Inventory = story.inventory
	var p: Player = player
	var g: Dictionary = story.grubs.guppy
	# adding and stacking
	_check("pack: add fiber", inv.add("fiber", 7) == 7 and inv.count("fiber") == 7)
	_check("pack: unknown items refused", inv.add("nope", 3) == 0 and not inv.counts.has("nope"))
	_check("pack: remove too many fails", not inv.remove("fiber", 99) and inv.count("fiber") == 7)
	_check("pack: remove", inv.remove("fiber", 1) and inv.count("fiber") == 6)
	# crafting
	_check("craft: bandage anywhere", inv.craft("bandage", false) == "" and inv.craft("bandage", false) == "")
	_check("craft: fiber spent, bandages made", inv.count("fiber") == 0 and inv.count("bandage") == 2)
	_check("craft: first bandage fills quick use", str(inv.equipped.quick) == "bandage")
	_check("craft: not enough fiber refused", inv.craft("bandage", false).begins_with("NEED"))
	_check("craft: mods need the bench", inv.craft("mod_barrel", false) == "NEEDS THE UPGRADE BENCH")
	inv.add("scrap", 2)
	inv.add("lock", 1)
	_check("craft: barrel mod at the bench", inv.craft("mod_barrel", true) == "" and inv.count("mod_barrel") == 1 and inv.count("scrap") == 3 and inv.count("lock") == 0)
	# equipping changes the real shot
	var base_dmg: float = Items.blaster_stats(g, []).damage
	_check("equip: barrel mod", inv.equip("mod_barrel", "mod_barrel") == "" and inv.count("mod_barrel") == 0 and str(inv.equipped.mod_barrel) == "mod_barrel")
	_check("equip: player fires with the mod", p.mods.has("mod_barrel") and absf(float(p.stats().damage) - base_dmg * 1.15) < 0.001)
	_check("equip: wrong slot refused", inv.equip("mod_core", "bandage") != "")
	_check("equip: secondary is locked", inv.equip("secondary", "grub_blaster") != "")
	_check("unequip: mod back to the bag", inv.unequip("mod_barrel") == "" and inv.count("mod_barrel") == 1 and p.mods.is_empty())
	_check("re-equip mod", inv.equip("mod_barrel", "mod_barrel") == "")
	# the blaster itself
	_check("blaster can be put away at home", story.can_put_blaster_away() and inv.unequip("primary") == "")
	_check("unequipped blaster leaves your hands", not p.weapon_equipped and not p.viewmodel.visible)
	story.ensure_armed_for_fight()
	_check("a fight puts the blaster back", inv.weapon_ready() and p.weapon_equipped)
	# using a bandage heals for real
	p.health = 50.0
	_check("use: bandage heals", story.use_item("bandage") == "" and p.health == 85.0 and inv.count("bandage") == 1)
	p.health = 100.0
	_check("use: refused at full health", story.use_item("bandage") == "ALREADY AT FULL HEALTH" and inv.count("bandage") == 1)
	p.health = 90.0
	story.quick_use()
	_check("quick use key uses the quick slot", p.health == 100.0 and inv.count("bandage") == 0)
	p.health = 60.0
	story.quick_use()
	_check("quick use with none left does nothing", p.health == 60.0)
	p.health = 100.0
	# caps and capacity
	inv.set_count("capsule", 50)
	_check("capsules capped at the belt size", inv.count("capsule") == 9 and story.capsules == 9)
	_check("capsules over the cap refused", inv.add("capsule", 1) == 0)
	var refused := [0]
	var on_ref := func(_id: String, _why: String) -> void: refused[0] += 1
	inv.refused.connect(on_ref)
	var put := inv.add("scrap", 1000)
	_check("bag fills to its slot count", inv.slots_used() == Items.BAG_SLOTS and put > 0 and put < 1000)
	_check("full bag refuses more", inv.add("lock", 5) == 0 and refused[0] >= 1)
	_check("full bag: mod can't come off", inv.unequip("mod_barrel") == "BAG FULL" and str(inv.equipped.mod_barrel) == "mod_barrel")
	inv.refused.disconnect(on_ref)
	inv.remove("scrap", inv.count("scrap") - 4)
	# saving and restoring
	var before := JSON.stringify(inv.to_dict())
	story.save()
	story.reset_progress()
	_check("reset empties the pack", inv.counts.is_empty() and inv.weapons.is_empty())
	story.load_save()
	_check("load restores the pack exactly", JSON.stringify(story.inventory.to_dict()) == before)
	_check("load restores the mod on the blaster", player.mods.has("mod_barrel"))
	var d: Variant = JSON.parse_string(_read_save_text())
	_check("save file holds the pack", d is Dictionary and d.has("inv") and int(d.inv.counts.capsule) == 9)
	# a hand-edited / broken pack can't load into a bad state
	var bad: Dictionary = (d as Dictionary).duplicate(true)
	bad.inv = {"counts": {"bogus": 5, "scrap": -3, "capsule": 99, "fiber": "7"},
		"weapons": ["grub_blaster", "nope"], "equipped": {"mod_core": "mod_barrel", "quick": "scrap", "primary": "grub_blaster", "mod_spring": 4}}
	_write_save_text(JSON.stringify(bad))
	story.reset_progress()
	story.load_save()
	var inv2: Inventory = story.inventory
	_check("bad pack: unknown and negative dropped", not inv2.counts.has("bogus") and not inv2.counts.has("scrap"))
	_check("bad pack: capsule cap enforced", inv2.count("capsule") == 9)
	_check("bad pack: wrong slots emptied", str(inv2.equipped.mod_core) == "" and str(inv2.equipped.quick) == "" and str(inv2.equipped.mod_spring) == "")
	_check("bad pack: real weapon kept, fake dropped", inv2.weapons == ["grub_blaster"] and inv2.weapon_ready())
	# pulling grass in the world gives fiber
	var w: Node = world
	var tuft: Vector3 = Vector3.INF
	for key: Variant in w._grass_chunks:
		var ch: Dictionary = w._grass_chunks[key]
		if (ch.xs as Array).size() > 0:
			tuft = (ch.xs[0] as Transform3D).origin
			break
	if tuft != Vector3.INF:
		var from := tuft + Vector3(0, 1.6, 1.2)
		var f0 := inv2.count("fiber")
		_check("grass: tuft in reach", w.pull_grass_near(from, Vector3(0, -0.5, -1)))
		inv2.add("fiber", 1)
		_check("grass: pulled tuft is gone until it regrows", not w._pulled.is_empty() and inv2.count("fiber") == f0 + 1)
	else:
		_check("grass: world has grass", false)
	await get_tree().process_frame


# ------------------------------------------------------------------ gait movie

## Dev: everyone walking and running, for checking the animation pass.
## On a flat, open stage away from the woods with close tracking cameras.
## godot -- --gaitmovie --nostory --write-movie /tmp/gait.avi --fixed-fps 30
func _run_gaitmovie() -> void:
	world.set_mood("day")
	hud.visible = false
	var O := Vector3(4000, 0, 0)
	# the stage: a big flat floor with a grid so movement over it reads
	var stage := StaticBody3D.new()
	add_child(stage)
	stage.global_position = O
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(200, 1, 200)
	cs.shape = bs
	cs.position = Vector3(0, -0.5, 0)
	stage.add_child(cs)
	for ix in range(-12, 13):
		for iz in range(-12, 13):
			var tile := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(4, 4)
			tile.mesh = pm
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.36, 0.62, 0.42) if (ix + iz) % 2 == 0 else Color(0.32, 0.56, 0.38)
			tile.material_override = m
			tile.position = Vector3(ix * 4, 0, iz * 4)
			stage.add_child(tile)
	var key := func(k: Key, on: bool):
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = on
		Input.parse_input_event(ev)
	# 1. the player in third person: run, strafe both ways, backpedal, sprint
	raider.set_physics_process(false)
	raider.park()
	_place(O + Vector3(0, 0.3, 0), 0.0, -8.0)
	player.armed = true
	player.set_drawn(true)
	player.set_third_person(true)
	await _wait(0.8)
	for step: Array in [[KEY_W, false], [KEY_D, false], [KEY_S, false], [KEY_A, false], [KEY_W, true]]:
		if step[1]:
			key.call(KEY_SHIFT, true)
		key.call(step[0], true)
		await _wait(1.8)
		print("GAIT player ", OS.get_keycode_string(step[0]), " -> ", player._body_anim, " x", snappedf(player._body_ap.speed_scale, 0.01))
		key.call(step[0], false)
		key.call(KEY_SHIFT, false)
		await _wait(0.5)
	player.set_third_person(false)
	var cam := Camera3D.new()
	cam.fov = 42.0
	add_child(cam)
	Look.add_outline(cam)
	cam.make_current()
	# a camera beside `n`, keeping pace with it
	var follow := func(n: Node3D, side: Vector3, secs: float) -> void:
		var t := 0.0
		var at := n.global_position + Vector3(0, 0.95, 0)
		cam.global_position = at + side
		while t < secs:
			at = at.lerp(n.global_position + Vector3(0, 0.95, 0), 0.15)
			cam.global_position = at + side
			cam.look_at(at)
			await get_tree().process_frame
			t += get_process_delta_time()
	# 2. the Raider in a fight: strafing, closing in, backing off, blaster on you
	_place(O + Vector3(0, 0.3, 30), 180.0, 0.0)
	player.frozen = true
	player.health = 100000.0
	raider.reset_to(O + Vector3(0, 0.3, 18))
	raider.visible = true
	raider.set_physics_process(true)
	raider._engage()
	await follow.call(raider, Vector3(5.5, 0.6, 0), 8.0)
	print("GAIT raider -> ", raider._anim.current_animation)
	raider.set_physics_process(false)
	raider.park()
	# 3. Ryder, Dad and the kid: walk, then run
	var cast := Node3D.new()
	add_child(cast)
	var who: Array = []
	var ry := RyderModel.make(cast)
	if ry:
		who.append(ry)
	var dad := ParentModel.make(cast, "dad", 1.82)
	if dad:
		who.append(dad)
	var kid_holder := Node3D.new()
	cast.add_child(kid_holder)
	var kid := PlayerModel.build_kid(kid_holder, 8, "walk")
	who.append(kid_holder)
	for w: Node3D in who:
		w.visible = false
	for w: Node3D in who:
		w.visible = true
		var a := O + Vector3(-14, 0, -10)
		var mid := a + Vector3(3.6, 0, 0)
		var b := mid + Vector3(12.0, 0, 0)
		w.global_position = a
		# ParentModel faces +Z, the others -Z: point them all along +X
		w.rotation.y = PI * 0.5 if w is ParentModel else -PI * 0.5
		var kap: AnimationPlayer = PlayerModel.anim_player(kid) if w == kid_holder else null
		var t_walk := 3.6 / 1.3
		var t_run := 12.0 / 4.6
		var tw := create_tween()
		tw.tween_property(w, "global_position", mid, t_walk)
		tw.tween_property(w, "global_position", b, t_run)
		if kap:
			kap.play("walk")
			get_tree().create_timer(t_walk).timeout.connect(func(): kap.play("run", 0.25))
		await follow.call(w, Vector3(0, 0.5, 5.0), t_walk + t_run + 0.3)
		var what: String = kap.current_animation if kap else (w.ap.current_animation if "ap" in w else "")
		print("GAIT ", w.name, " -> ", what)
		w.visible = false
	print("GAIT done")
	await _wait(0.3)
	get_tree().quit()
