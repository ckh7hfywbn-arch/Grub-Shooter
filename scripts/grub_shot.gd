class_name GrubShot
extends Node3D
## A Grub in flight. Leaves the blaster small, hits speed and hatches into
## its battle form mid-air, then bursts into shards on impact.

signal hit(target: Node, damage: float)

const HATCH_TIME := 0.08

var velocity := Vector3.ZERO
var damage := 12.0
var power := false
var from_player := true
var shooter: CollisionObject3D
var body_col := GrubModel.OBSIDIAN
var trim_col := GrubModel.GUPPY_PURPLE

var _t := 0.0
var _hatched := false
var _model: Node3D
var _mask := 1
var _streak: MeshInstance3D


func setup(pos: Vector3, dir: Vector3, speed: float, is_player: bool, dmg: float,
		is_power: bool, who: CollisionObject3D) -> void:
	position = pos
	velocity = dir.normalized() * speed
	from_player = is_player
	damage = dmg
	power = is_power
	shooter = who
	if not is_player:
		body_col = GrubModel.ROCK_BODY
		trim_col = GrubModel.ROCK_TRIM
	# world = 1, player = 2, enemy body = 4, enemy hitbox = 8, props = 16
	_mask = 1 | 16 | (8 if is_player else 2)


func _ready() -> void:
	if from_player:
		# Guppy himself, streamlined for flight
		var g := GuppyRig.make(self, 0.77, "fly")
		g.set_variant(trim_col, not trim_col.is_equal_approx(GrubModel.GUPPY_PURPLE))
		_model = g
	else:
		_model = GrubModel.build(self, body_col, trim_col, false, 1.0)
	_model.scale = Vector3.ONE * (1.6 if power else 0.8)
	_face()


func _face() -> void:
	if velocity.length() > 0.01:
		look_at(global_position + velocity, Vector3.UP)


func _hatch() -> void:
	_hatched = true
	var main := get_parent()
	if from_player and main.get("sfx"):
		main.sfx.play_at("hatch", global_position, -4.0 if not power else 1.0)
	if power and main.has_method("slowmo"):
		# Guppy bursting into his full form gets a beat of slow motion
		main.slowmo(0.22, 0.3)
	if _model is GuppyRig:
		# Guppy stays Guppy; the Burst shot hatches into his Obsidian form
		var g := _model as GuppyRig
		g.flash(0.8)
		create_tween().tween_method(g.flash, 0.8, 0.0, 0.2)
		if power:
			g.set_powered(true)
			g.play("charge", 0.05)
	else:
		_model.queue_free()
		_model = GrubModel.build(self, body_col, trim_col, true, 4.0)
	if power:
		# Grows into full Obsidian form as it flies away from you
		var full := _model.scale * 2.2
		create_tween().tween_property(_model, "scale", full, 0.25).set_ease(Tween.EASE_IN)
	# Hatch flash
	var flash := Mat.mesh(self, Mat.sphere(0.14 if not power else 0.24, 12, 6), Mat.additive(trim_col))
	var tw := create_tween().set_parallel(true)
	tw.tween_property(flash, "scale", Vector3.ONE * 2.2, 0.1)
	tw.tween_property(flash, "material_override:albedo_color:a", 0.0, 0.1)
	tw.chain().tween_callback(flash.queue_free)
	_add_trail()
	# Speed streak behind him (he flies facing -Z)
	var cap := CapsuleMesh.new()
	cap.radius = 0.05 if not power else 0.11
	cap.height = 1.2 if not power else 2.0
	_streak = Mat.mesh(self, cap, Mat.additive(Color(trim_col, 0.28)), Vector3(0, 0, cap.height * 0.5 + 0.2), Vector3(90, 0, 0))
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streak.visible = false


func _add_trail() -> void:
	var p := CPUParticles3D.new()
	p.local_coords = false
	p.amount = 60 if power else 30
	p.lifetime = 0.4
	var m := Mat.sphere(0.07 if not power else 0.16, 6, 4)
	m.material = Mat.glow(trim_col, trim_col, 3.5)
	p.mesh = m
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15 if not power else 0.5
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 1.0
	p.spread = 180.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	add_child(p)
	p.emitting = true


func _physics_process(dt: float) -> void:
	_t += dt
	if not _hatched and _t > HATCH_TIME:
		_hatch()
	var step := velocity * dt
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step, _mask)
	if shooter:
		q.exclude = [shooter.get_rid()]
	var r := space.intersect_ray(q)
	# Grubs are chunky: sweep a ball, not a thin line, so near-misses on a
	# target still connect. Walls and ground use the plain ray above.
	var hit_t := 2.0
	var hit_pos := Vector3.ZERO
	var hit_col: Object = null
	if not r.is_empty():
		hit_t = global_position.distance_to(r.position) / maxf(step.length(), 0.0001)
		hit_pos = r.position
		hit_col = r.collider
	var sq := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = (0.75 if power else 0.32) if from_player else 0.2
	sq.shape = ball
	sq.transform = Transform3D(Basis(), global_position)
	sq.motion = step
	sq.collision_mask = _mask & ~1
	if shooter:
		sq.exclude = [shooter.get_rid()]
	var cm := space.cast_motion(sq)
	if cm.size() == 2 and cm[1] < 1.0 and cm[1] < hit_t:
		sq.transform.origin = global_position + step * cm[1]
		var info := space.get_rest_info(sq)
		if not info.is_empty():
			hit_pos = global_position + step * cm[1]
			hit_col = instance_from_id(info.collider_id)
			hit_t = cm[1]
	if hit_t <= 1.0:
		_impact(hit_pos, hit_col)
		return
	global_position += step
	# Streak only once he's clear of the camera, so it never smears the screen
	if _streak and not _streak.visible and _t > 0.12:
		_streak.visible = true
	velocity.y -= 3.0 * dt
	_face()
	if _model and _hatched and not (_model is GuppyRig):
		_model.rotate_object_local(Vector3.FORWARD, dt * 10.0)
	if _t > 3.0:
		queue_free()


func _impact(pos: Vector3, collider: Object) -> void:
	var scene_root := get_parent()
	var s: Sfx = scene_root.get("sfx")
	if s:
		if not from_player:
			s.play_at("rock_impact", pos, -2.0)
		elif power:
			s.play_at("shatter_big", pos, 3.0)
			s.play("burst", 0.0, 0.0)
		else:
			s.play_at("shatter", pos, -1.0)
	var size := 2.2 if power else 1.0
	# A rock Grub smacking you in the face shouldn't blind you: small burst,
	# pushed a little away from the camera, no flash ball.
	var on_player := collider is Player
	if on_player:
		FX.burst(scene_root, pos - velocity.normalized() * 0.6, body_col, trim_col, 10, 0.45, false)
	else:
		FX.burst(scene_root, pos, body_col, trim_col, 40 if power else 24, size)
	if power:
		var gy := pos.y - 1.0
		var dq := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 0.5, 0), pos - Vector3(0, 8, 0), 1)
		var dr := get_world_3d().direct_space_state.intersect_ray(dq)
		if not dr.is_empty():
			gy = dr.position.y
		FX.obsidian_burst(scene_root, pos, gy)
		if s:
			s.play_at("obsidian", pos, 4.0)
		# Shockwave: everything nearby gets hit and pushed out
		var direct: Object = collider.get_meta("target") if collider and collider.has_meta("target") else collider
		for e in get_tree().get_nodes_in_group("enemy"):
			if e == direct or not e.has_method("blast"):
				continue
			var d := (e as Node3D).global_position.distance_to(pos)
			if d < 5.5:
				e.blast(pos, lerpf(26.0, 8.0, d / 5.5))
		for pr in get_tree().get_nodes_in_group("prop"):
			var rb := pr as RigidBody3D
			var dd := rb.global_position - pos
			if dd.length() < 6.0 and not rb.freeze:
				rb.apply_central_impulse(dd.normalized() * (7.0 - dd.length()) * 1.6 + Vector3(0, 3, 0))
		var pl: Node = scene_root.get("player")
		if pl and (pl as Node3D).global_position.distance_to(pos) < 14.0:
			pl.shake(0.9 - (pl as Node3D).global_position.distance_to(pos) / 20.0)
	if collider is RigidBody3D:
		(collider as RigidBody3D).apply_central_impulse(velocity.normalized() * (9.0 if power else 4.0) + Vector3(0, 2.0, 0))
	var target: Object = collider
	if target and target.has_meta("target"):
		target = target.get_meta("target")
	if target and target.has_method("take_damage"):
		target.take_damage(damage)
		hit.emit(target, damage)
	queue_free()
