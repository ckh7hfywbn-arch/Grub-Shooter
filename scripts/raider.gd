class_name Raider
extends CharacterBody3D
## A beginner Grub Grabber Raider. Strafes, keeps his distance and fires his
## rock Grub at you.

signal defeated

const GRAVITY := 16.0
const MOVE_SPEED := 3.2

var main: Node
var player: Player
var health := 100.0
var max_health := 100.0
var alive := true
var state := "idle"

var _shoot_t := 1.6
var _strafe := 1.0
var _strafe_t := 1.5
var _walk := 0.0
var _model: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm: Node3D
var _hand: Node3D
var _mats: Array[StandardMaterial3D] = []
var _flash := 0.0
var _knock := Vector3.ZERO
var _stagger := 0.0
# Rigged model (models/raider.glb), when present
var _real: Node3D
var _anim: AnimationPlayer
var _char_mats := {}
var _one_shot := ""      # "shoot" / "hit" playing over the base loop
var _moving := false
var _gait_last := Vector3.INF    # where he was last frame (his real ground speed drives the legs)
var _gait_vel := Vector3.ZERO
var _gait_rate := 1.0
var mask := ""
## Story control: he doesn't notice you on his own; the story says when.
var scripted := false
## While scripted: lean (bent over his work) and a clip to hold.
var pose_lean := 0.0
var force_anim := ""
## Gentler numbers for the very first fight.
var tutorial := false
## Where he's working from; he won't wander further than `leash` from it.
var home := Vector3.ZERO
var leash := 0.0
signal winding_up
signal fired
var _windup := 0.0
var _glow: MeshInstance3D
var _glow_light: OmniLight3D
var _los_t := 0.0
var _blocked := 0.0
var _stuck_t := 0.0
var _stuck_from := Vector3.ZERO
var _unstick := Vector3.ZERO
var _unstick_t := 0.0


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.95
	cs.shape = cap
	cs.position.y = 0.98
	add_child(cs)
	_build_hurtbox()
	_build_model()
	_try_real_model()
	# the tell: his rock Grub glows hot in his hand before every shot
	_glow = MeshInstance3D.new()
	_glow.mesh = Mat.sphere(0.16, 10, 6)
	_glow.material_override = Mat.glow(Color(1.0, 0.45, 0.1), Color(1.0, 0.5, 0.1), 4.0)
	_glow.visible = false
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	_glow.top_level = true
	_glow_light = OmniLight3D.new()
	_glow_light.light_color = Color(1.0, 0.5, 0.15)
	_glow_light.omni_range = 4.0
	_glow_light.light_energy = 0.0
	_glow.add_child(_glow_light)


## Hitbox for Grub shots. Bigger than the movement capsule so it covers his
## shoulders, the sack on his back and the blaster arm, like he looks.
func _build_hurtbox() -> void:
	var hb := StaticBody3D.new()
	hb.collision_layer = 8
	hb.collision_mask = 0
	hb.set_meta("target", self)
	add_child(hb)
	var body := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.62
	cap.height = 2.35
	body.shape = cap
	body.position.y = 1.12
	hb.add_child(body)
	var arm := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 0.45, 1.1)
	arm.shape = box
	arm.position = Vector3(0.3, 1.55, -0.6)
	hb.add_child(arm)


## If raider.glb is in the models folder, it replaces the built-in stand-in body.
func _try_real_model() -> void:
	var glb := ModelLoader.load_model("raider", 2.05)
	if glb == null:
		return
	for c in _model.get_children():
		if c is Node3D and not (c is Light3D):
			(c as Node3D).visible = false
	_model.add_child(glb)
	_real = glb
	_char_mats = CharMat.apply(glb)
	mask = CharMat.pick_variant(glb, "Mask_")
	_anim = ModelLoader.find_player(glb)
	if _anim:
		CharMat.set_loops(_anim, ["idle", "aim_idle"] + Gait.loop_names())
		_anim.animation_finished.connect(func(_n): _one_shot = "")
		_anim.play("idle")


func _m(c: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var m := Mat.std(c, rough, metal)
	_mats.append(m)
	return m


func _build_model() -> void:
	_model = Node3D.new()
	add_child(_model)
	var pants := _m(Color(0.16, 0.15, 0.2))
	var boots := _m(Color(0.1, 0.07, 0.06))
	var leather := _m(Color(0.36, 0.22, 0.12), 0.7)
	var mustard := _m(Color(0.88, 0.62, 0.16), 0.6)
	var rust := _m(Color(0.62, 0.28, 0.12), 0.6, 0.4)
	var skin := _m(Color(0.62, 0.44, 0.34), 0.7)
	var red := _m(Color(0.75, 0.12, 0.1), 0.8)
	var dark := _m(Color(0.08, 0.08, 0.1), 0.5, 0.5)
	var lens := Mat.glow(Color(1.0, 0.5, 0.1), Color(1.0, 0.45, 0.1), 3.0)

	# Legs on hip pivots so they can swing
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.16, 0.95, 0)
	_leg_r = Node3D.new()
	_leg_r.position = Vector3(0.16, 0.95, 0)
	for leg in [_leg_l, _leg_r]:
		_model.add_child(leg)
		var cm := CapsuleMesh.new()
		cm.radius = 0.12
		cm.height = 0.95
		Mat.mesh(leg, cm, pants, Vector3(0, -0.45, 0))
		Mat.mesh(leg, Mat.box(Vector3(0.2, 0.16, 0.32)), boots, Vector3(0, -0.88, -0.05))

	# Torso
	Mat.mesh(_model, Mat.box(Vector3(0.58, 0.66, 0.34)), leather, Vector3(0, 1.28, 0))
	Mat.mesh(_model, Mat.box(Vector3(0.62, 0.12, 0.38)), dark, Vector3(0, 0.98, 0))
	Mat.mesh(_model, Mat.box(Vector3(0.12, 0.85, 0.36)), mustard, Vector3(0, 1.3, 0), Vector3(0, 0, 38))
	# Grub Grabbers patch
	Mat.mesh(_model, Mat.box(Vector3(0.18, 0.18, 0.02)), Mat.glow(Color(1, 0.5, 0.1), Color(1, 0.45, 0.1), 1.5),
			Vector3(-0.16, 1.42, -0.18))
	# Scrap shoulder pad
	Mat.mesh(_model, Mat.box(Vector3(0.3, 0.12, 0.38)), rust, Vector3(-0.38, 1.62, 0), Vector3(0, 0, 22))
	Mat.mesh(_model, Mat.cyl(0.0, 0.05, 0.16, 5), dark, Vector3(-0.44, 1.72, 0.05), Vector3(0, 0, 30))

	# Head
	Mat.mesh(_model, Mat.sphere(0.2, 14, 8), skin, Vector3(0, 1.82, 0))
	Mat.mesh(_model, Mat.box(Vector3(0.36, 0.14, 0.3)), red, Vector3(0, 1.74, -0.06))
	Mat.mesh(_model, Mat.box(Vector3(0.06, 0.14, 0.34)), mustard, Vector3(0, 2.02, 0.02))
	for s: float in [-1.0, 1.0]:
		Mat.mesh(_model, Mat.cyl(0.06, 0.06, 0.08, 10), dark, Vector3(0.08 * s, 1.87, -0.17), Vector3(90, 0, 0))
		Mat.mesh(_model, Mat.cyl(0.045, 0.045, 0.02, 10), lens, Vector3(0.08 * s, 1.87, -0.215), Vector3(90, 0, 0))
	Mat.mesh(_model, Mat.box(Vector3(0.42, 0.04, 0.04)), dark, Vector3(0, 1.88, -0.1))

	# Left arm hangs, right arm holds the blaster forward
	var cm2 := CapsuleMesh.new()
	cm2.radius = 0.09
	cm2.height = 0.7
	Mat.mesh(_model, cm2, leather, Vector3(-0.38, 1.25, 0), Vector3(0, 0, 8))
	_arm = Node3D.new()
	_arm.position = Vector3(0.36, 1.55, 0)
	_model.add_child(_arm)
	Mat.mesh(_arm, cm2, leather, Vector3(0, 0, -0.3), Vector3(90, 0, 0))
	Mat.mesh(_arm, Mat.box(Vector3(0.12, 0.16, 0.5)), rust, Vector3(-0.02, 0.05, -0.65))
	Mat.mesh(_arm, Mat.cyl(0.05, 0.05, 0.3, 10), dark, Vector3(-0.02, 0.06, -0.98), Vector3(90, 0, 0))
	Mat.mesh(_arm, Mat.torus(0.045, 0.07, 12), Mat.glow(Color(1, 0.5, 0.1), Color(1, 0.5, 0.1), 2.5),
			Vector3(-0.02, 0.06, -1.13), Vector3(90, 0, 0))
	var belt_lamp := OmniLight3D.new()
	belt_lamp.light_color = Color(1.0, 0.6, 0.25)
	belt_lamp.light_energy = 1.8
	belt_lamp.omni_range = 3.5
	belt_lamp.position = Vector3(0, 1.3, -0.6)
	_model.add_child(belt_lamp)
	_hand = Node3D.new()
	_hand.position = Vector3(-0.02, 0.06, -1.2)
	_arm.add_child(_hand)

	# Sack of stolen Grubs on his back, a couple peeking out
	Mat.mesh(_model, Mat.sphere(0.32, 12, 8), _m(Color(0.42, 0.33, 0.2), 0.95),
			Vector3(0, 1.3, 0.34), Vector3.ZERO, Vector3(1, 1.15, 0.8))
	for k in 2:
		var g := GrubModel.build(_model, GrubModel.ROCK_BODY if k == 0 else Color(0.2, 0.45, 0.3),
				GrubModel.ROCK_TRIM if k == 0 else Color(0.4, 1.0, 0.5), false, 1.2)
		g.scale = Vector3.ONE * 0.6
		g.position = Vector3(-0.12 + k * 0.24, 1.66, 0.36)
		g.rotation_degrees = Vector3(-60, 180 + (k * 2 - 1) * 20, 0)


func _physics_process(dt: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * dt
	if not alive or player == null:
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		return
	if global_position.y < -30.0 and home != Vector3.ZERO:
		reset_to(home)
	var to := player.global_position - global_position
	to.y = 0
	var d := to.length()
	if state == "idle" and d < 30.0 and not scripted:
		_engage()
	var moving := false
	if state == "fight" and player.alive:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), minf(8.0 * dt, 1.0))
		var fwd := to.normalized()
		var side := Vector3(-fwd.z, 0, fwd.x)
		var want := Vector3.ZERO
		# can he see you? behind a tree or a rock you're safe, and he moves to flank
		_los_t -= dt
		if _los_t <= 0.0:
			_los_t = 0.2
			_blocked = 0.0 if _can_see() else _blocked + 0.2
		var hidden := _blocked > 0.0
		if d > 15.0 or _blocked > 2.5:
			want += fwd
		elif d < 8.0:
			want -= fwd
		_strafe_t -= dt
		if _strafe_t <= 0.0:
			_strafe *= -1.0
			_strafe_t = randf_range(1.2, 2.6)
		want += side * _strafe * (1.2 if hidden else 0.8)
		# never drift off from his post
		if leash > 0.0:
			var back := home - global_position
			back.y = 0.0
			if back.length() > leash:
				want += back.normalized() * 1.5
		# stuck on a tree? slide off sideways for a moment
		if _unstick_t > 0.0:
			_unstick_t -= dt
			want = _unstick
		_stuck_t += dt
		if _stuck_t > 1.0:
			if want.length() > 0.3 and global_position.distance_to(_stuck_from) < 0.35:
				_strafe *= -1.0
				_unstick = (side * _strafe + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))).normalized()
				_unstick_t = 0.8
			_stuck_t = 0.0
			_stuck_from = global_position
		# he plants his feet while winding up: that's your cue
		if _windup > 0.0:
			want *= 0.15
		var spd := MOVE_SPEED * (0.25 if _stagger > 0.0 else 1.0)
		velocity.x = want.x * spd + _knock.x
		velocity.z = want.z * spd + _knock.z
		moving = want.length() > 0.1
		if _windup > 0.0:
			_windup -= dt
			if _stagger > 0.0:
				_cancel_windup()
				_shoot_t = 0.8
			elif _windup <= 0.0:
				_glow.visible = false
				_glow_light.light_energy = 0.0
				if _can_see():
					_shoot()
				_shoot_t = randf_range(2.6, 3.4) if tutorial else randf_range(1.8, 2.6)
		else:
			_shoot_t -= dt * (0.0 if _stagger > 0.0 else 1.0)
			if _shoot_t <= 0.0:
				if hidden:
					_shoot_t = 0.4
				else:
					_start_windup()
	else:
		velocity.x = _knock.x
		velocity.z = _knock.z
	_knock = _knock.move_toward(Vector3.ZERO, dt * 14.0)
	_stagger = maxf(_stagger - dt, 0.0)
	move_and_slide()
	_moving = moving
	if moving:
		_walk += dt * 9.0
	_leg_l.rotation.x = sin(_walk) * 0.5 if moving else 0.0
	_leg_r.rotation.x = -sin(_walk) * 0.5 if moving else 0.0


func _process(dt: float) -> void:
	_flash = maxf(_flash - dt * 4.0, 0.0)
	if _glow.visible:
		var total := 0.85 if tutorial else 0.6
		var k := 1.0 - clampf(_windup / total, 0.0, 1.0)
		_glow.global_position = _hand.global_position
		_glow.scale = Vector3.ONE * (0.5 + k * 1.1 + sin(Time.get_ticks_msec() * 0.04) * 0.08)
		_glow_light.light_energy = 1.0 + k * 5.0
	if _real:
		CharMat.set_flash(_char_mats, _flash * 0.7)
		_drive_anim()
	for m in _mats:
		m.emission_enabled = _flash > 0.0
		m.emission = Color(1, 0.2, 0.2)
		m.emission_energy_multiplier = _flash * 2.0
	_arm.rotation.x = lerpf(_arm.rotation.x, 0.0, minf(dt * 6.0, 1.0))
	if alive:
		# recoil back from a hit, then straighten up
		_model.rotation.x = lerpf(_model.rotation.x, pose_lean, minf(dt * 5.0, 1.0))
		_model.rotation.z = lerpf(_model.rotation.z, 0.0, minf(dt * 7.0, 1.0))


## Picks the looping clip for what he's doing; one-shots (shoot, hit,
## death) play over it and hand back when they finish.
## Walks and runs follow how fast he really moves (physics or a cutscene
## tween); in a fight he keeps the blaster on you and strafes, advances or
## backs off with matching footwork.
func _drive_anim() -> void:
	var dt := get_process_delta_time()
	var gp := global_position
	if _gait_last != Vector3.INF and dt > 0.0:
		var v := (gp - _gait_last) / dt
		v.y = 0.0
		if v.length() < 20.0:          # faster than that is a teleport, not a step
			_gait_vel = _gait_vel.lerp(v, minf(dt * 10.0, 1.0))
	_gait_last = gp
	if _anim == null or not alive or _one_shot != "":
		return
	var hs := _gait_vel.length()
	var going := hs > 0.35 or (_moving and hs > 0.15)
	var want := "idle"
	if force_anim != "" and state != "fight":
		want = force_anim
	elif state == "fight":
		if going:
			var local := Vector2(_gait_vel.dot(global_basis.x), _gait_vel.dot(-global_basis.z))
			want = Gait.directional(_anim, "aim_run" if hs > 2.4 else "aim_walk", local, _anim.current_animation)
		else:
			want = "aim_idle"
	elif going:
		want = "run" if hs > 2.4 else "walk"
	var rate := 1.0
	if want in Gait.loop_names():
		rate = Gait.rate("raider", want, hs, _real, 0.0, 0.55, 2.0)
	if _anim.current_animation != want:
		_anim.play(want, 0.25)
	_gait_rate = lerpf(_gait_rate, rate, minf(dt * 8.0, 1.0))
	_anim.speed_scale = _gait_rate


func _play_once(n: String, blend: float = 0.08) -> void:
	if _anim and _anim.has_animation(n):
		_one_shot = n
		_anim.speed_scale = 1.0
		_gait_rate = 1.0
		_anim.play(n, blend)
		if n != "death":
			_anim.queue("aim_idle")


func _engage() -> void:
	if state == "fight":
		return
	state = "fight"
	pose_lean = 0.0
	force_anim = ""
	main.on_raider_engaged()


func _can_see() -> bool:
	if player == null:
		return false
	var from := global_position + Vector3(0, 1.5, 0)
	var q := PhysicsRayQueryParameters3D.create(from, player.global_position + Vector3(0, 1.4, 0), 1)
	q.exclude = [get_rid(), player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _start_windup() -> void:
	_windup = 0.85 if tutorial else 0.6
	_glow.visible = true
	_glow.global_position = _hand.global_position
	if main and main.sfx:
		main.sfx.play_at("windup", global_position + Vector3(0, 1.4, 0), 2.0 if tutorial else -2.0, 0.03)
	winding_up.emit()


func _cancel_windup() -> void:
	_windup = 0.0
	_glow.visible = false
	_glow_light.light_energy = 0.0


func _shoot() -> void:
	var from := _hand.global_position
	var spread := 0.5 if tutorial else 0.9
	var target := player.global_position + Vector3(0, 1.3, 0) + Vector3(
			randf_range(-1, 1), randf_range(-0.4, 0.8), randf_range(-1, 1)) * spread
	main.spawn_shot(from, (target - from).normalized(), 15.0 if tutorial else 24.0, false, 6.0 if tutorial else 8.0, false, self)
	fired.emit()
	_arm.rotation.x = 0.45
	_play_once("shoot")


func take_damage(d: float) -> void:
	if not alive:
		return
	health = maxf(health - d, 0.0)
	_flash = 1.0
	_engage()
	# Stagger: knocked back away from the player, rocked on his heels
	var big := d >= 30.0
	if player:
		var away := global_position - player.global_position
		away.y = 0
		_knock = away.normalized() * (9.0 if big else 3.5)
	_stagger = 0.5 if big else 0.18
	_model.rotation.x = (0.35 if big else 0.16) * (0.4 if _real else 1.0)
	if _real and health > 0.0 and (big or _one_shot == ""):
		_play_once("hit")
	_model.rotation.z = randf_range(-0.12, 0.12)
	if main and main.sfx:
		main.sfx.play_at("raider_hit", global_position + Vector3(0, 1.3, 0), 0.0)
	main.hud.enemy = health / max_health
	if health <= 0.0:
		_die()


## Caught in an Obsidian Burst: damage, then thrown away from the blast
## and dazed for a moment.
func blast(from: Vector3, dmg: float) -> void:
	if not alive:
		return
	take_damage(dmg)
	if main and main.has_method("on_blast_hit"):
		main.on_blast_hit(self, dmg)
	var away := global_position - from
	away.y = 0
	_knock = away.normalized() * 13.0
	velocity.y = 5.0
	_stagger = 1.1
	_model.rotation.x = 0.5


func _die() -> void:
	alive = false
	_cancel_windup()
	if _real:
		_play_once("death", 0.05)
		defeated.emit()
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_model, "rotation_degrees:x", 85.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_model, "position:y", 0.25, 0.6)
	defeated.emit()


## Out of play: hidden far away until a mission needs him.
func park() -> void:
	reset_to(Vector3(0, -400, 0))
	scripted = false
	tutorial = false
	pose_lean = 0.0
	force_anim = ""
	home = Vector3.ZERO
	alive = false
	visible = false
	set_physics_process(false)


## Back in play at a mission spot.
func activate(pos: Vector3) -> void:
	visible = true
	set_physics_process(true)
	reset_to(pos)
	home = pos
	leash = 16.0


func reset_to(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	health = max_health
	alive = true
	state = "idle"
	_cancel_windup()
	_blocked = 0.0
	_unstick_t = 0.0
	_one_shot = ""
	_gait_last = Vector3.INF
	_gait_vel = Vector3.ZERO
	if _anim:
		_anim.play("idle")
	_model.rotation_degrees = Vector3.ZERO
	_model.position = Vector3.ZERO
