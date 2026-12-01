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
	player.died.connect(_on_player_died)

	raider = Raider.new()
	raider.main = self
	raider.player = player
	add_child(raider)
	raider.defeated.connect(_on_raider_defeated)

	respawn_player()
	raider.reset_to(world.ground_point(RAIDER_SPAWN.x, RAIDER_SPAWN.y) + Vector3(0, 0.2, 0))

	hud.show_msg("RYDER'S WOODS", 3.0, Color(0.6, 0.85, 1.0))
	hud.set_hint("Left side: move   Right side: look   FIRE: launch Guppy")
	get_tree().create_timer(6.0).timeout.connect(func():
		if raider.state == "idle":
			hud.set_hint("Something's moving out in the woods. Go see."))

	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_run_shots(a.trim_prefix("--shots="))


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
	hud.set_hint("")
	hud.show_msg("GRUB GRABBER!", 2.0, Color(1.0, 0.6, 0.25))


func _on_raider_defeated() -> void:
	_won = true
	hud.enemy = -1.0
	hud.show_msg("RAIDER DOWN", 3.0, Color(0.6, 1.0, 0.8))
	get_tree().create_timer(3.2).timeout.connect(func():
		hud.show_msg("Guppy's first win.", 3.0, Color(0.9, 0.7, 1.0)))


func _on_player_died() -> void:
	hud.show_msg("Get back up.", 2.5, Color(1.0, 0.5, 0.45))
	get_tree().create_timer(2.6).timeout.connect(func():
		respawn_player()
		raider.reset_to(world.ground_point(RAIDER_SPAWN.x, RAIDER_SPAWN.y) + Vector3(0, 0.2, 0))
		hud.enemy = -1.0)


# ------------------------------------------------------------ screenshot mode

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


func _run_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _wait(1.5)
	await _snap(dir, "01_spawn")
	_place(world.ground_point(-7, -11) + Vector3(0, 0.1, 0), 200, 6)
	await _wait(0.5)
	await _snap(dir, "02_cabin")
	_place(world.ground_point(0, -18) + Vector3(0, 0.1, 0), 0, 3)
	await _wait(0.5)
	await _snap(dir, "03_woods")
	# Fight
	_place(world.ground_point(-4, -33) + Vector3(0, 0.1, 0), 0, -2)
	raider.reset_to(world.ground_point(-4, -46) + Vector3(0, 0.2, 0))
	await _wait(0.4)
	player.try_fire()
	await _wait(0.12)
	await _snap(dir, "04_guppy_hatch")
	await _wait(0.16)
	await _snap(dir, "05_impact")
	player.power = 100.0
	hud.power = 1.0
	await _wait(0.8)
	await _snap(dir, "06_power_ready")
	player.try_power()
	await _wait(0.12)
	await _snap(dir, "07_power_shot")
	await _wait(0.2)
	await _snap(dir, "08_power_hit")
	await _wait(1.6)
	await _snap(dir, "09_after")
	get_tree().quit()
