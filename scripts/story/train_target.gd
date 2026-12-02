class_name TrainTarget
extends Node3D
## Training ring targets. "disc" targets pop up out of the floor and drop
## when Guppy hits them. The "boulder" only breaks to an Obsidian Burst.

signal hit_once(t: TrainTarget)
signal broken(t: TrainTarget)

var kind := "disc"
var up := false
var _body: StaticBody3D
var _face: Node3D
var _flash_mats: Array[StandardMaterial3D] = []
var _hits := 0


static func make(parent: Node3D, k: String, pos: Vector3) -> TrainTarget:
	var t := TrainTarget.new()
	t.kind = k
	t.position = pos
	parent.add_child(t)
	t._build()
	return t


func _build() -> void:
	add_to_group("training")
	_face = Node3D.new()
	add_child(_face)
	_body = StaticBody3D.new()
	_body.collision_layer = 0
	_body.collision_mask = 0
	_body.set_meta("target", self)
	_face.add_child(_body)
	var cs := CollisionShape3D.new()
	if kind == "disc":
		var wood := Mat.wood_free(Color(0.3, 0.2, 0.14))
		Mat.mesh(_face, Mat.cyl(0.06, 0.08, 1.3, 8), wood, Vector3(0, 0.65, 0))
		var rings := [[0.5, Color(0.92, 0.9, 0.82)], [0.36, Color(0.9, 0.22, 0.16)], [0.22, Color(0.95, 0.9, 0.8)], [0.1, Color(0.9, 0.22, 0.16)]]
		for i in rings.size():
			var m := Mat.std(rings[i][1], 0.7)
			m.emission_enabled = true
			m.emission = Color.WHITE
			m.emission_energy_multiplier = 0.0
			_flash_mats.append(m)
			Mat.mesh(_face, Mat.cyl(rings[i][0], rings[i][0], 0.06 + i * 0.01, 24), m, Vector3(0, 1.45, 0), Vector3(90, 0, 0))
		var sh := CylinderShape3D.new()
		sh.radius = 0.55
		sh.height = 0.3
		cs.shape = sh
		cs.position = Vector3(0, 1.45, 0)
		cs.rotation_degrees = Vector3(90, 0, 0)
		_face.position.y = -1.8
	else:
		# A chunk of grey practice rock with brass bands, glowing cracks
		var rock := Mat.std(Color(0.3, 0.3, 0.36), 0.85)
		rock.emission_enabled = true
		rock.emission = Color.WHITE
		rock.emission_energy_multiplier = 0.0
		_flash_mats.append(rock)
		Mat.mesh(_face, Mat.sphere(1.0, 12, 8), rock, Vector3(0, 0.9, 0), Vector3(10, 20, 0), Vector3(1.1, 0.95, 1.0))
		Mat.mesh(_face, Mat.sphere(0.6, 10, 6), rock, Vector3(0.6, 0.5, 0.4), Vector3(0, 40, 10))
		var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
		Mat.mesh(_face, Mat.torus(1.0, 1.12, 24), brass, Vector3(0, 0.9, 0), Vector3(0, 0, 90), Vector3(1.1, 1.0, 1.0))
		var crack := Mat.glow(Color(0.4, 0.2, 0.6), Color(0.7, 0.35, 1.0), 2.0)
		for i in 5:
			Mat.mesh(_face, Mat.box(Vector3(0.05, 0.5, 0.05)), crack, Vector3(-0.4 + i * 0.2, 1.0 + (i % 2) * 0.2, -0.95), Vector3(0, 0, -30 + i * 15))
		var sh := SphereShape3D.new()
		sh.radius = 1.15
		cs.shape = sh
		cs.position = Vector3(0, 0.9, 0)
		add_to_group("enemy")   # so the Burst's shockwave can reach it
	_body.add_child(cs)


func pop_up() -> void:
	up = true
	_body.collision_layer = 8
	var tw := create_tween()
	tw.tween_property(_face, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func drop() -> void:
	up = false
	_body.collision_layer = 0
	var tw := create_tween()
	tw.tween_property(_face, "rotation:x", -PI * 0.5, 0.25).set_ease(Tween.EASE_IN)
	tw.tween_property(_face, "position:y", -1.8, 0.3)
	tw.tween_callback(func(): _face.rotation.x = 0.0)


func _flash() -> void:
	for m in _flash_mats:
		m.emission_energy_multiplier = 2.5
		create_tween().tween_property(m, "emission_energy_multiplier", 0.0, 0.25)


## Called by Guppy's shots.
func take_damage(d: float) -> void:
	if not up:
		return
	_flash()
	if kind == "disc":
		hit_once.emit(self)
		drop()
	elif d >= 30.0:
		_break()
	else:
		_hits += 1
		# A normal shot just chips it
		var tw := create_tween()
		tw.tween_property(_face, "rotation:z", 0.06, 0.05)
		tw.tween_property(_face, "rotation:z", 0.0, 0.15)
		hit_once.emit(self)


## Caught in a Burst shockwave.
func blast(_from: Vector3, _dmg: float) -> void:
	if up and kind == "boulder":
		_break()


func _break() -> void:
	if not up:
		return
	up = false
	_body.collision_layer = 0
	var root := get_parent()
	FX.burst(root, global_position + Vector3(0, 1.0, 0), Color(0.3, 0.3, 0.36), Color(0.7, 0.35, 1.0), 40, 1.6, false)
	var tw := create_tween()
	tw.tween_property(_face, "scale", Vector3(1.3, 0.05, 1.3), 0.18).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _face.visible = false)
	broken.emit(self)
