class_name Prop
extends RigidBody3D
## Small things you can pick up, carry, drop and throw. Lives on physics layer 16.

var held := false


## kind: box, ball, can, jar, book
static func make(parent: Node3D, kind: String, pos: Vector3, col: Color, glow: bool = false) -> Prop:
	var p := Prop.new()
	p.collision_layer = 16
	p.collision_mask = 1 | 16
	p.add_to_group("prop")
	p.position = pos
	var shape := CollisionShape3D.new()
	var mesh: Mesh
	var mat: StandardMaterial3D = Mat.glow(col * 0.5, col, 1.6) if glow else Mat.std(col, 0.7)
	match kind:
		"ball":
			var s := SphereShape3D.new()
			s.radius = 0.18
			shape.shape = s
			mesh = Mat.sphere(0.18, 14, 8)
			p.mass = 0.6
		"can":
			var s := CylinderShape3D.new()
			s.radius = 0.12
			s.height = 0.34
			shape.shape = s
			mesh = Mat.cyl(0.12, 0.12, 0.34, 12)
			p.mass = 0.5
		"jar":
			var s := CylinderShape3D.new()
			s.radius = 0.09
			s.height = 0.24
			shape.shape = s
			mesh = Mat.cyl(0.09, 0.09, 0.24, 12)
			p.mass = 0.3
		"book":
			var s := BoxShape3D.new()
			s.size = Vector3(0.24, 0.05, 0.32)
			shape.shape = s
			mesh = Mat.box(Vector3(0.24, 0.05, 0.32))
			p.mass = 0.3
		_:
			var s := BoxShape3D.new()
			s.size = Vector3(0.4, 0.4, 0.4)
			shape.shape = s
			mesh = Mat.box(Vector3(0.4, 0.4, 0.4))
			p.mass = 1.2
	p.add_child(shape)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	p.add_child(mi)
	parent.add_child(p)
	return p


func pick() -> void:
	held = true
	freeze = true
	collision_layer = 0


func drop(vel: Vector3) -> void:
	held = false
	freeze = false
	collision_layer = 16
	linear_velocity = vel
	angular_velocity = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))
