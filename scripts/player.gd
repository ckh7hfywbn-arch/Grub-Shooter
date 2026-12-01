class_name Player
extends CharacterBody3D
## First-person player with Guppy loaded in his blaster.

signal died

const SPEED := 5.5
const JUMP := 5.4
const GRAVITY := 16.0
const LOOK_SENS := 0.0042
const GUPPY_RETURN := 0.6

var main: Node
var touch: TouchControls
var health := 100.0
var power := 0.0
var alive := true
var yaw := 0.0
var pitch := 0.0

var head: Node3D
var cam: Camera3D
var viewmodel: Node3D
var muzzle: Node3D
var chamber_guppy: Node3D

var _cooldown := 0.0
var _guppy_ready := true
var _return_total := GUPPY_RETURN
var guppy_ready: bool:
	get:
		return _guppy_ready
var _shake := 0.0
var _bob := 0.0
var _vm_base := Vector3(0.3, -0.29, -0.6)
var _recoil := 0.0
var _t := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	head = Node3D.new()
	head.position.y = 1.62
	add_child(head)
	cam = Camera3D.new()
	cam.fov = 78.0
	cam.near = 0.03
	cam.far = 400.0
	head.add_child(cam)
	cam.current = true
	# A soft lamp so the blaster and the ground at your feet read in the dark
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.7, 0.8, 1.0)
	lamp.light_energy = 0.6
	lamp.omni_range = 3.0
	lamp.position = Vector3(0.3, 0.2, -0.2)
	cam.add_child(lamp)
	_build_viewmodel()


func _build_viewmodel() -> void:
	viewmodel = Node3D.new()
	viewmodel.position = _vm_base
	viewmodel.scale = Vector3.ONE * 0.8
	cam.add_child(viewmodel)
	var metal := Mat.std(Color(0.22, 0.32, 0.35), 0.35, 0.75)
	var dark := Mat.std(Color(0.07, 0.08, 0.11), 0.5, 0.5)
	var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
	var rust := Mat.std(Color(0.5, 0.24, 0.12), 0.7, 0.4)
	var teal := Mat.glow(Color(0.1, 0.8, 0.9), Color(0.1, 0.9, 1.0), 3.0)

	Mat.mesh(viewmodel, Mat.box(Vector3(0.13, 0.15, 0.46)), metal)
	Mat.mesh(viewmodel, Mat.box(Vector3(0.1, 0.06, 0.3)), dark, Vector3(0, -0.09, -0.06))
	Mat.mesh(viewmodel, Mat.box(Vector3(0.14, 0.065, 0.13)), rust, Vector3(0, 0.035, 0.13))
	Mat.mesh(viewmodel, Mat.cyl(0.042, 0.048, 0.32, 12), dark, Vector3(0, 0.01, -0.38), Vector3(90, 0, 0))
	for z: float in [-0.3, -0.44]:
		Mat.mesh(viewmodel, Mat.cyl(0.054, 0.054, 0.025, 12), brass, Vector3(0, 0.01, z), Vector3(90, 0, 0))
	Mat.mesh(viewmodel, Mat.torus(0.04, 0.066, 16), teal, Vector3(0, 0.01, -0.54), Vector3(90, 0, 0))
	muzzle = Node3D.new()
	muzzle.position = Vector3(0, 0.01, -0.6)
	viewmodel.add_child(muzzle)
	Mat.mesh(viewmodel, Mat.box(Vector3(0.075, 0.18, 0.09)), dark, Vector3(0, -0.15, 0.13), Vector3(-18, 0, 0))
	Mat.mesh(viewmodel, Mat.cyl(0.036, 0.036, 0.2, 10), brass, Vector3(0.085, -0.02, 0.04), Vector3(90, 0, 0))
	Mat.mesh(viewmodel, Mat.sphere(0.016, 8, 4), teal, Vector3(-0.068, 0.05, 0.1))

	# Guppy rides on top of the blaster in an open brass cradle
	var holder := Node3D.new()
	holder.position = Vector3(0, 0.12, -0.04)
	viewmodel.add_child(holder)
	for x: float in [-0.055, 0.055]:
		Mat.mesh(holder, Mat.box(Vector3(0.022, 0.03, 0.3)), brass, Vector3(x, -0.035, 0.0))
	for z: float in [-0.12, 0.12]:
		Mat.mesh(holder, Mat.box(Vector3(0.13, 0.03, 0.022)), brass, Vector3(0, -0.035, z))
	chamber_guppy = GrubModel.build(holder, GrubModel.OBSIDIAN, GrubModel.GUPPY_PURPLE, false, 1.6)
	chamber_guppy.scale = Vector3.ONE * 0.45
	chamber_guppy.position = Vector3(0, 0.035, -0.02)


func _physics_process(dt: float) -> void:
	_t += dt
	if not alive:
		return
	var look := Vector2.ZERO
	if touch:
		look = touch.consume_look()
	yaw -= look.x * LOOK_SENS
	pitch = clampf(pitch - look.y * LOOK_SENS, -1.35, 1.35)
	rotation.y = yaw
	head.rotation.x = pitch

	var input := Vector2.ZERO
	if touch:
		input = touch.move_vector
	if Input.is_key_pressed(KEY_W): input.y -= 1
	if Input.is_key_pressed(KEY_S): input.y += 1
	if Input.is_key_pressed(KEY_A): input.x -= 1
	if Input.is_key_pressed(KEY_D): input.x += 1
	if input.length() > 1.0:
		input = input.normalized()
	var dir := transform.basis * Vector3(input.x, 0, input.y)
	velocity.x = lerpf(velocity.x, dir.x * SPEED, minf(12.0 * dt, 1.0))
	velocity.z = lerpf(velocity.z, dir.z * SPEED, minf(12.0 * dt, 1.0))
	if not is_on_floor():
		velocity.y -= GRAVITY * dt
	var want_jump := Input.is_key_pressed(KEY_SPACE)
	if touch and touch.consume_jump():
		want_jump = true
	if want_jump and is_on_floor():
		velocity.y = JUMP
	move_and_slide()

	if (touch and touch.fire_held) or Input.is_key_pressed(KEY_F):
		try_fire()
	if (touch and touch.consume_power()) or Input.is_key_pressed(KEY_Q):
		try_power()

	_cooldown -= dt
	if not _guppy_ready and _cooldown <= 0.0:
		_guppy_return()
	if touch:
		touch.power_ratio = power / 100.0
		touch.guppy_loaded = _guppy_ready
	if global_position.y < -20.0:
		main.respawn_player()


func _process(dt: float) -> void:
	var hs := Vector2(velocity.x, velocity.z).length()
	_bob += dt * hs * 1.7
	var amt := minf(hs / SPEED, 1.0)
	_recoil = maxf(_recoil - dt * 5.0, 0.0)
	viewmodel.position = _vm_base + Vector3(sin(_bob) * 0.012, absf(cos(_bob)) * 0.012, 0) * amt \
			+ Vector3(0, 0, 0.07) * _recoil
	viewmodel.rotation.x = 0.25 * _recoil
	if chamber_guppy:
		chamber_guppy.rotation.y = sin(_t * 2.0) * 0.25
		chamber_guppy.rotation.z = sin(_t * 3.1) * 0.08
	_shake = maxf(_shake - dt * 2.5, 0.0)
	cam.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.06


func _aim_dir() -> Vector3:
	var fwd := -cam.global_basis.z
	var origin := cam.global_position
	var target := origin + fwd * 80.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, target, 1 | 4)
	q.exclude = [get_rid()]
	var r := space.intersect_ray(q)
	if not r.is_empty():
		target = r.position
	# Light aim assist toward the Raider
	var raider: Node3D = main.raider
	if raider and raider.alive:
		var chest: Vector3 = raider.global_position + Vector3(0, 1.3, 0)
		var to := chest - origin
		if to.length() < 45.0 and fwd.angle_to(to) < deg_to_rad(7.0):
			target = chest
	return (target - muzzle.global_position).normalized()


func try_fire() -> void:
	if not _guppy_ready or not alive:
		return
	_guppy_ready = false
	_cooldown = GUPPY_RETURN
	_return_total = GUPPY_RETURN
	chamber_guppy.visible = false
	main.spawn_shot(muzzle.global_position, _aim_dir(), 44.0, true, 12.0, false, self)
	_recoil = 1.0
	_shake = maxf(_shake, 0.2)


func try_power() -> void:
	if power < 100.0 or not _guppy_ready or not alive:
		return
	power = 0.0
	_guppy_ready = false
	_cooldown = 1.1
	_return_total = 1.1
	chamber_guppy.visible = false
	main.spawn_shot(muzzle.global_position, _aim_dir(), 38.0, true, 45.0, true, self)
	_recoil = 1.6
	_shake = 1.0
	main.hud.power = 0.0
	main.hud.power_burst()


func _guppy_return() -> void:
	_guppy_ready = true
	chamber_guppy.visible = true
	chamber_guppy.scale = Vector3.ONE * 0.1
	create_tween().tween_property(chamber_guppy, "scale", Vector3.ONE * 0.45, 0.18) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func guppy_return_progress() -> float:
	if _guppy_ready:
		return 1.0
	return clampf(1.0 - _cooldown / maxf(_return_total, 0.01), 0.0, 1.0)


func add_power(dmg: float) -> void:
	power = minf(100.0, power + dmg * 1.9)
	main.hud.power = power / 100.0


func take_damage(d: float) -> void:
	if not alive:
		return
	health = maxf(health - d, 0.0)
	_shake = maxf(_shake, 0.5)
	main.hud.health = health / 100.0
	main.hud.hurt()
	if health <= 0.0:
		alive = false
		died.emit()
