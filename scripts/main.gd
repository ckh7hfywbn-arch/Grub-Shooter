extends Node3D
## Grub Shooter prototype: Ryder's woods and the first Raider fight.

const SPAWN := Vector2(0, -7)
const RAIDER_SPAWN := Vector2(-4, -46)

var world: World
var player: Player
var raider: Raider
var hud: Hud
var touch: TouchControls
var _won := false


func _ready() -> void:
	world = World.new()
	add_child(world)
	world.build()

	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	ui.add_child(hud)
	touch = TouchControls.new()
	ui.add_child(touch)

	player = Player.new()
	player.main = self
	player.touch = touch
	add_child(player)
	hud.main = self
	hud.player = player
	touch.player = player
	player.died.connect(_on_player_died)

	raider = Raider.new()
	raider.main = self
	raider.player = player
	add_child(raider)
	raider.defeated.connect(_on_raider_defeated)

	respawn_player()
	raider.reset_to(world.ground_point(RAIDER_SPAWN.x, RAIDER_SPAWN.y) + Vector3(0, 0.2, 0))

	hud.banner("RYDER'S WOODS", "Home turf", "zone", 3.0)
	hud.set_hint("Left side moves  /  right side looks  /  FIRE launches Guppy")
	get_tree().create_timer(6.0).timeout.connect(func():
		if raider.state == "idle":
			hud.set_hint("Something's moving out in the woods. Go see."))

	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_run_shots(a.trim_prefix("--shots="))
		elif a == "--uitest":
			_run_uitest()


func respawn_player() -> void:
	player.global_position = world.ground_point(SPAWN.x, SPAWN.y) + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.yaw = PI * 0.92
	player.pitch = 0.05
	player.health = 100.0
	player.alive = true
	hud.health = 1.0


func spawn_shot(pos: Vector3, dir: Vector3, speed: float, is_player: bool, dmg: float,
		is_power: bool, who: CollisionObject3D) -> void:
	var s := GrubShot.new()
	s.setup(pos, dir, speed, is_player, dmg, is_power, who)
	add_child(s)
	if is_player:
		s.hit.connect(func(target: Node, d: float):
			if target == raider:
				player.add_power(d))


func on_raider_engaged() -> void:
	hud.enemy = raider.health / raider.max_health
	hud.enemy_engage()
	hud.set_hint("Take down the Raider")
	hud.banner("GRUB GRABBER!", "Raider spotted", "alert", 2.0)


func _on_raider_defeated() -> void:
	_won = true
	hud.enemy_defeated()
	hud.set_hint("")
	hud.banner("RAIDER DOWN", "Guppy's first win", "victory", 3.2)


func _on_player_died() -> void:
	hud.banner("GET BACK UP", "", "alert", 2.4)
	get_tree().create_timer(2.6).timeout.connect(func():
		respawn_player()
		raider.reset_to(world.ground_point(RAIDER_SPAWN.x, RAIDER_SPAWN.y) + Vector3(0, 0.2, 0))
		hud.enemy_reset()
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
	await _wait(0.3)
	await _snap(dir, "05_returning")
	await _wait(0.33)
	await _snap(dir, "06_locked_in")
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
	print("UITEST DONE, fails=", _fails)
	get_tree().quit()
