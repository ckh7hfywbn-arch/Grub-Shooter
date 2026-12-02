class_name FX
extends RefCounted
## One-shot effects: shard bursts, flashes.


static var _shards := {}


static func burst(parent: Node, pos: Vector3, dark: Color, glow_col: Color,
		amount: int = 26, size: float = 1.0, flash: bool = true) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos

	for k in 2:
		var p := CPUParticles3D.new()
		# Shard meshes are reused for the same colors and size
		var key := "%s|%s|%.2f|%d" % [dark.to_html(), glow_col.to_html(), size, k]
		if not _shards.has(key):
			var pm := PrismMesh.new()
			pm.size = Vector3(0.08, 0.24, 0.08) * size
			pm.material = Mat.std(dark, 0.05, 0.5) if k == 0 else Mat.glow(glow_col, glow_col, 4.0)
			_shards[key] = pm
		p.mesh = _shards[key]
		p.amount = amount
		p.one_shot = true
		p.explosiveness = 0.95
		p.lifetime = 1.1
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 4.0 * size
		p.initial_velocity_max = 11.0 * size
		p.gravity = Vector3(0, -14, 0)
		p.damping_min = 1.0
		p.damping_max = 3.0
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -540.0
		p.angular_velocity_max = 540.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.5
		var curve := Curve.new()
		curve.add_point(Vector2(0, 1))
		curve.add_point(Vector2(0.7, 0.9))
		curve.add_point(Vector2(1, 0))
		p.scale_amount_curve = curve
		root.add_child(p)
		p.emitting = true

	var light := OmniLight3D.new()
	light.light_color = glow_col
	light.light_energy = 7.0 if flash else 1.2
	light.omni_range = 7.0 * size
	root.add_child(light)

	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(light, "light_energy", 0.0, 0.45)
	if flash:
		var ball := Mat.mesh(root, Mat.sphere(0.35 * size, 12, 6), Mat.additive(glow_col))
		tw.tween_property(ball, "scale", Vector3.ONE * 3.5, 0.25)
		tw.tween_property(ball, "material_override:albedo_color:a", 0.0, 0.25)
	root.get_tree().create_timer(1.7).timeout.connect(root.queue_free)


static func ring(parent: Node, pos: Vector3, col: Color, size: float = 1.0) -> void:
	## Expanding shockwave ring for power moves.
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var r := Mat.mesh(root, Mat.torus(0.9, 1.0, 32), Mat.additive(col))
	r.scale = Vector3.ONE * 0.3
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(r, "scale", Vector3(8, 1, 8) * size, 0.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "material_override:albedo_color:a", 0.0, 0.5)
	root.get_tree().create_timer(0.6).timeout.connect(root.queue_free)



## Quick flash + spark cone out of the blaster barrel.
static func muzzle(parent: Node, pos: Vector3, dir: Vector3, col: Color, big: bool = false) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	if dir.length() > 0.01:
		root.look_at(pos + dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT)
	var k := 1.8 if big else 1.0
	var ring := Mat.mesh(root, Mat.torus(0.035 * k, 0.06 * k, 16), Mat.additive(Color(col, 0.6)), Vector3(0, 0, -0.05), Vector3(90, 0, 0))
	var core := Mat.mesh(root, Mat.sphere(0.035 * k, 8, 5), Mat.additive(Color(1, 1, 1, 0.7)), Vector3(0, 0, -0.04))
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 14 if not big else 30
	p.lifetime = 0.22
	p.direction = Vector3(0, 0, -1)
	p.spread = 24.0
	p.initial_velocity_min = 4.0 * k
	p.initial_velocity_max = 9.0 * k
	p.gravity = Vector3.ZERO
	var m := Mat.sphere(0.018 * k, 4, 3)
	m.material = Mat.glow(col, col, 4.0)
	p.mesh = m
	root.add_child(p)
	p.emitting = true
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.6 * k
	l.omni_range = 3.0 * k
	root.add_child(l)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE * 1.8, 0.09)
	tw.tween_property(ring, "material_override:albedo_color:a", 0.0, 0.09)
	tw.tween_property(core, "material_override:albedo_color:a", 0.0, 0.07)
	tw.tween_property(l, "light_energy", 0.0, 0.12)
	root.get_tree().create_timer(0.4).timeout.connect(root.queue_free)


## The Obsidian Burst explosion: black glass shards, violet glow shards,
## crystal spikes punching out of the ground, two shockwaves and a flash.
static func obsidian_burst(parent: Node, pos: Vector3, ground_y: float) -> void:
	var black := GrubModel.OBSIDIAN
	var vio := GrubModel.GUPPY_PURPLE
	burst(parent, pos, black, vio, 60, 2.2, false)
	burst(parent, pos + Vector3(0, 0.6, 0), black, Color(1.0, 0.55, 1.0), 26, 1.4, false)
	ring(parent, pos, vio, 0.9)
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = Vector3(pos.x, ground_y, pos.z)
	# second, lower ring that hugs the ground
	parent.get_tree().create_timer(0.08).timeout.connect(func():
		if is_instance_valid(root):
			ring(parent, Vector3(pos.x, ground_y + 0.15, pos.z), Color(1.0, 0.45, 0.95), 1.1))
	# spikes
	var spike_mat := Mat.glow(black, vio, 1.8, 0.05)
	spike_mat.metallic = 0.5
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 11:
		var a := TAU * float(i) / 11.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(0.6, 2.4)
		var h := rng.randf_range(1.0, 2.6) * (1.3 - r / 3.0)
		var sp := Mat.mesh(root, Mat.cyl(0.0, rng.randf_range(0.14, 0.28), h, 5), spike_mat,
				Vector3(cos(a) * r, 0, sin(a) * r), Vector3(rng.randf_range(-25, 25), rng.randf() * 90, rng.randf_range(-25, 25)))
		sp.scale = Vector3(1, 0.01, 1)
		var tw := sp.create_tween()
		tw.tween_interval(i * 0.012)
		tw.tween_property(sp, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.55 + rng.randf() * 0.25)
		tw.tween_property(sp, "scale", Vector3(0.4, 0.01, 0.4), 0.25).set_ease(Tween.EASE_IN)
	var l := OmniLight3D.new()
	l.light_color = Color(0.8, 0.4, 1.0)
	l.light_energy = 5.0
	l.omni_range = 11.0
	# A short, controlled core flash instead of a giant glow ball
	var core := Mat.mesh(root, Mat.sphere(0.6, 12, 6), Mat.additive(Color(0.85, 0.5, 1.0, 0.7)), Vector3(0, pos.y - ground_y, 0))
	var ctw := root.create_tween().set_parallel(true)
	ctw.tween_property(core, "scale", Vector3.ONE * 2.6, 0.18).set_ease(Tween.EASE_OUT)
	ctw.tween_property(core, "material_override:albedo_color:a", 0.0, 0.18)
	l.position = Vector3(0, 1.0, 0)
	root.add_child(l)
	root.create_tween().tween_property(l, "light_energy", 0.0, 0.7)
	root.get_tree().create_timer(1.8).timeout.connect(root.queue_free)
