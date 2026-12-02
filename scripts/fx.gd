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
		tw.tween_property(ball, "transparency", 1.0, 0.25)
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
	tw.tween_property(r, "transparency", 1.0, 0.5)
	root.get_tree().create_timer(0.6).timeout.connect(root.queue_free)
