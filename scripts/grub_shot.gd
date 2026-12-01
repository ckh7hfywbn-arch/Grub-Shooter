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
	# world = 1, player = 2, enemy = 4
	_mask = 1 | (4 if is_player else 2)


func _ready() -> void:
	_model = GrubModel.build(self, body_col, trim_col, false, 1.0)
	_model.scale = Vector3.ONE * (1.6 if power else 0.8)
	_face()


func _face() -> void:
	if velocity.length() > 0.01:
		look_at(global_position + velocity, Vector3.UP)


func _hatch() -> void:
	_hatched = true
	_model.queue_free()
	_model = GrubModel.build(self, body_col, trim_col, true, 4.0)
	if power:
		_model.scale *= 2.2
	# Hatch flash
	var flash := Mat.mesh(self, Mat.sphere(0.18 if not power else 0.5, 12, 6), Mat.additive(trim_col))
	var tw := create_tween().set_parallel(true)
	tw.tween_property(flash, "scale", Vector3.ONE * 2.2, 0.1)
	tw.tween_property(flash, "transparency", 1.0, 0.1)
	tw.chain().tween_callback(flash.queue_free)
	_add_trail()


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
	if not r.is_empty():
		_impact(r.position, r.collider)
		return
	global_position += step
	velocity.y -= 3.0 * dt
	_face()
	if _model and _hatched:
		_model.rotate_object_local(Vector3.FORWARD, dt * 10.0)
	if _t > 3.0:
		queue_free()


func _impact(pos: Vector3, collider: Object) -> void:
	var scene_root := get_parent()
	var size := 2.2 if power else 1.0
	FX.burst(scene_root, pos, body_col, trim_col, 40 if power else 24, size)
	if power:
		FX.ring(scene_root, pos, trim_col, 1.2)
		FX.burst(scene_root, pos + Vector3(1.5, 0.5, 0), body_col, trim_col, 20, 1.3)
		FX.burst(scene_root, pos + Vector3(-1.5, 0.5, 0.5), body_col, trim_col, 20, 1.3)
	if collider and collider.has_method("take_damage"):
		collider.take_damage(damage)
		hit.emit(collider, damage)
	queue_free()
