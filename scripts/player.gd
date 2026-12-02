class_name Player
extends CharacterBody3D
## First-person player with Guppy loaded in his blaster.

signal died

const SPEED := 5.5
const JUMP := 5.4
const GRAVITY := 16.0
const LOOK_SENS := 0.0042
const MOUSE_SCALE := 0.55
const SPRINT := 1.45
const GUPPY_RETURN := 0.6

var main: Node
var touch: TouchControls
var health := 100.0
var power := 0.0
var alive := true
var yaw := 0.0
var pitch := 0.0
var pc_mode := false
var frozen := false   # cutscenes, menus and dialogue
var armed := true     # false until Ryder hands over the blaster
var sens_mult := 1.0

var head: Node3D
var cam: Camera3D
var viewmodel: Node3D
var muzzle: Node3D
var chamber_guppy: Node3D
var shoulder_guppy: Node3D
var drawn := true     # blaster out (H toggles)
var carried: Prop
var _throw_cd := 0.0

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
var _kick := 0.0
var _landed := false
var _landed_power := false
var _gup_react := ""
var _gup_react_t := 9.0
var _mouse := Vector2.ZERO
var _mouse_fire := false
var _mouse_power := false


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
	Look.add_outline(cam)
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

	# When the blaster is put away, Guppy rides on your shoulder
	shoulder_guppy = GrubModel.build(cam, GrubModel.OBSIDIAN, GrubModel.GUPPY_PURPLE, false, 1.6)
	shoulder_guppy.scale = Vector3.ONE * 0.3
	shoulder_guppy.position = Vector3(0.5, -0.31, -0.62)
	shoulder_guppy.rotation = Vector3(0.15, 0.7, 0.0)
	shoulder_guppy.visible = false


func _physics_process(dt: float) -> void:
	_t += dt
	if not alive:
		return
	if frozen:
		_mouse = Vector2.ZERO
		_mouse_fire = false
		_mouse_power = false
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= GRAVITY * dt
		move_and_slide()
		return
	var look := Vector2.ZERO
	if touch:
		look = touch.consume_look()
	if pc_mode:
		look += _mouse * MOUSE_SCALE * sens_mult
		_mouse = Vector2.ZERO
	# Aim help: the crosshair gets a little "sticky" over the Raider and,
	# while you're actively aiming, drifts gently onto him.
	var assist := _assist_info()
	var sens := LOOK_SENS * (0.6 if assist.near else 1.0)
	yaw -= look.x * sens
	pitch = clampf(pitch - look.y * sens, -1.35, 1.35)
	var aiming := look.length() > 0.5 or (touch and touch.move_vector.length() > 0.2)
	if assist.near and aiming:
		var pull := minf(dt * 4.0, 1.0)
		yaw = lerp_angle(yaw, assist.yaw, pull * 0.35)
		pitch = lerpf(pitch, assist.pitch, pull * 0.25)
	rotation.y = yaw
	head.rotation.x = pitch + _kick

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
	var spd := SPEED * (SPRINT if pc_mode and Input.is_key_pressed(KEY_SHIFT) else 1.0)
	velocity.x = lerpf(velocity.x, dir.x * spd, minf(12.0 * dt, 1.0))
	velocity.z = lerpf(velocity.z, dir.z * spd, minf(12.0 * dt, 1.0))
	if not is_on_floor():
		velocity.y -= GRAVITY * dt
	var want_jump := Input.is_key_pressed(KEY_SPACE)
	if touch and touch.consume_jump():
		want_jump = true
	if want_jump and is_on_floor():
		velocity.y = JUMP
	move_and_slide()

	if (touch and touch.fire_held) or Input.is_key_pressed(KEY_F) or _mouse_fire:
		try_fire()
	if touch:
		if touch.consume_holster() and armed and carried == null:
			set_drawn(not drawn)
		if touch.consume_drop() and carried:
			_drop_carried(false)
	var want_power := _mouse_power
	_mouse_power = false
	if (touch and touch.consume_power()) or Input.is_key_pressed(KEY_Q) or want_power:
		try_power()

	_throw_cd = maxf(_throw_cd - dt, 0.0)
	_cooldown -= dt
	if not _guppy_ready and _cooldown <= 0.0:
		_guppy_return()
	if touch:
		touch.power_ratio = power / 100.0
		touch.guppy_loaded = _guppy_ready
	if global_position.y < -20.0:
		main.respawn_player()


func _unhandled_input(e: InputEvent) -> void:
	if not pc_mode:
		return
	if e is InputEventKey and e.pressed and not e.echo and not frozen and alive:
		if e.keycode == KEY_H and armed and carried == null:
			set_drawn(not drawn)
		elif e.keycode == KEY_E:
			_use_or_drop()
		elif e.keycode == KEY_G and carried:
			_drop_carried(false)
	if e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_mouse += (e as InputEventMouseMotion).relative
	elif e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			# First click back in the window grabs the mouse again
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_fire = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_mouse_power = true


func set_drawn(on: bool) -> void:
	drawn = on
	viewmodel.visible = on and armed
	shoulder_guppy.visible = armed and not on


func _use_or_drop() -> void:
	if carried:
		_drop_carried(false)
		return
	# Look for something to pick up
	var space := get_world_3d().direct_space_state
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 2.6
	var q := PhysicsRayQueryParameters3D.create(from, to, 16)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var pr := hit.collider as Prop
	if pr and not pr.held:
		carried = pr
		pr.pick()


func _drop_carried(throw: bool) -> void:
	if not carried:
		return
	var fwd := -cam.global_transform.basis.z
	carried.drop(fwd * (11.0 if throw else 1.2) + Vector3(0, 1.5 if throw else 0.0, 0))
	carried = null


## Clears held mouse buttons, used when a menu opens.
func release_inputs() -> void:
	_mouse_fire = false
	_mouse_power = false
	_mouse = Vector2.ZERO


func _process(dt: float) -> void:
	if carried:
		var target := cam.global_position - cam.global_transform.basis.z * 1.1 + Vector3(0.0, -0.32, 0.0)
		carried.global_position = carried.global_position.lerp(target, minf(dt * 18.0, 1.0))
		carried.rotation.y += dt * 0.6
	var hs := Vector2(velocity.x, velocity.z).length()
	_bob += dt * hs * 1.7
	var amt := minf(hs / SPEED, 1.0)
	_recoil = maxf(_recoil - dt * 5.0, 0.0)
	viewmodel.position = _vm_base + Vector3(sin(_bob) * 0.012, absf(cos(_bob)) * 0.012, 0) * amt \
			+ Vector3(0, 0, 0.07) * _recoil
	viewmodel.rotation.x = 0.25 * _recoil
	_kick = lerpf(_kick, 0.0, minf(dt * 9.0, 1.0))
	if chamber_guppy:
		_gup_react_t += dt
		var ry := sin(_t * 2.0) * 0.25
		var rz := sin(_t * 3.1) * 0.08
		var py := 0.035
		var rt := _gup_react_t
		match _gup_react:
			"happy", "cheer":
				# little hops and a spin
				var hops := 3.0 if _gup_react == "cheer" else 2.0
				var dur := 0.9 if _gup_react == "cheer" else 0.55
				if rt < dur:
					py += absf(sin(rt / dur * PI * hops)) * 0.05
					ry += rt / dur * TAU
			"hurt":
				if rt < 0.5:
					rz += sin(rt * 70.0) * 0.18 * (1.0 - rt / 0.5)
					py -= 0.012 * (1.0 - rt / 0.5)
		chamber_guppy.rotation.y = ry
		chamber_guppy.rotation.z = rz
		chamber_guppy.position.y = py
	_shake = maxf(_shake - dt * 2.5, 0.0)
	cam.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.06


func _aim_dir() -> Vector3:
	var fwd := -cam.global_basis.z
	var origin := cam.global_position
	var target := origin + fwd * 80.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, target, 1 | 8)
	q.exclude = [get_rid()]
	var r := space.intersect_ray(q)
	if not r.is_empty():
		target = r.position
	# Aim assist: if the crosshair is close to the Raider, send Guppy at his
	# chest, leading him if he's strafing.
	var raider: Node3D = main.raider
	if raider and raider.alive:
		var chest: Vector3 = raider.global_position + Vector3(0, 1.25, 0)
		var to := chest - origin
		var d := to.length()
		var cone := deg_to_rad(lerpf(14.0, 7.0, clampf(d / 40.0, 0.0, 1.0)))
		if d < 45.0 and fwd.angle_to(to) < cone:
			var flat_v: Vector3 = raider.velocity * Vector3(1, 0, 1)
			target = chest + flat_v * (d / 44.0)
	return (target - muzzle.global_position).normalized()


func _assist_info() -> Dictionary:
	var out := {"near": false, "yaw": yaw, "pitch": pitch}
	var raider: Node3D = main.raider if main else null
	if raider == null or not raider.alive or cam == null:
		return out
	var chest: Vector3 = raider.global_position + Vector3(0, 1.25, 0)
	var to := chest - cam.global_position
	var d := to.length()
	if d > 40.0 or d < 1.0:
		return out
	var fwd := -cam.global_basis.z
	if fwd.angle_to(to) > deg_to_rad(lerpf(10.0, 5.0, d / 40.0)):
		return out
	out.near = true
	out.yaw = atan2(-to.x, -to.z)
	out.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	return out


func try_fire() -> void:
	if _throw_cd > 0.0:
		return
	if carried:
		_drop_carried(true)
		_throw_cd = 0.4
		_mouse_fire = false
		return
	if not _guppy_ready or not alive or not armed or frozen or not drawn:
		return
	_guppy_ready = false
	_cooldown = GUPPY_RETURN
	_return_total = GUPPY_RETURN
	chamber_guppy.visible = false
	_landed = false
	main.spawn_shot(muzzle.global_position, _aim_dir(), 44.0, true, 12.0, false, self)
	_recoil = 1.0
	_kick = 0.03
	_shake = maxf(_shake, 0.2)


func try_power() -> void:
	if power < 100.0 or not _guppy_ready or not alive or not armed or frozen or not drawn or carried:
		return
	power = 0.0
	_guppy_ready = false
	_cooldown = 1.1
	_return_total = 1.1
	chamber_guppy.visible = false
	_landed = false
	main.spawn_shot(muzzle.global_position, _aim_dir(), 38.0, true, 45.0, true, self)
	_recoil = 1.6
	_kick = 0.09
	_shake = 1.0
	var tw := create_tween()
	tw.tween_property(cam, "fov", 90.0, 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_property(cam, "fov", 78.0, 0.45).set_trans(Tween.TRANS_SINE)
	main.hud.power = 0.0
	main.hud.power_burst()


func _guppy_return() -> void:
	_guppy_ready = true
	chamber_guppy.visible = true
	chamber_guppy.scale = Vector3.ONE * 0.1
	create_tween().tween_property(chamber_guppy, "scale", Vector3.ONE * 0.45, 0.18) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.sfx.play("lockin", -8.0)
	if _landed:
		# He's proud of himself
		guppy_react("happy")
		main.sfx.guppy("happy")
	elif randf() < 0.3:
		main.sfx.guppy("lockin", false, -6.0)


## Called when the shot Guppy was just fired as hits the Raider.
func on_shot_landed(was_power: bool) -> void:
	_landed = true
	_landed_power = was_power


func guppy_react(kind: String) -> void:
	_gup_react = kind
	_gup_react_t = 0.0


func guppy_return_progress() -> float:
	if _guppy_ready:
		return 1.0
	return clampf(1.0 - _cooldown / maxf(_return_total, 0.01), 0.0, 1.0)


func add_power(dmg: float) -> void:
	var was := power
	power = minf(100.0, power + dmg * 1.9)
	if was < 100.0 and power >= 100.0:
		main.sfx.play("power_ready", -3.0, 0.0)
		Sfx.buzz(60)
	main.hud.power = power / 100.0


func take_damage(d: float) -> void:
	if not alive:
		return
	health = maxf(health - d, 0.0)
	_shake = maxf(_shake, 0.5)
	_kick = -0.04
	main.sfx.play("player_hurt", -2.0)
	Sfx.buzz(70)
	if _guppy_ready:
		guppy_react("hurt")
		main.sfx.guppy("hurt", false, -4.0)
	main.hud.health = health / 100.0
	main.hud.hurt()
	if health <= 0.0:
		alive = false
		died.emit()
