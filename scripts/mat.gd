class_name Mat
extends RefCounted
## Small helpers for building materials and meshes in code.


static func std(c: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func glow(c: Color, e: Color, energy: float = 1.0, rough: float = 0.6) -> StandardMaterial3D:
	var m := std(c, rough)
	m.emission_enabled = true
	m.emission = e
	m.emission_energy_multiplier = energy
	return m


static func additive(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func mesh(parent: Node3D, m: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO,
		rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func sphere(r: float, segs: int = 16, rings: int = 10) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segs
	s.rings = rings
	return s


static func cyl(top: float, bottom: float, h: float, segs: int = 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return c


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func torus(inner: float, outer: float, segs: int = 16) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = segs
	t.ring_segments = 8
	return t


static var _grain: NoiseTexture2D


## Wood or stone with a noise grain, so flat boxes get a little texture.
static func wood_free(c: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := std(c, rough)
	if _grain == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.03
		n.fractal_octaves = 3
		_grain = NoiseTexture2D.new()
		_grain.noise = n
		_grain.width = 256
		_grain.height = 256
		_grain.seamless = true
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.55, 0.55, 0.55))
		ramp.set_color(1, Color(1.2, 1.15, 1.15))
		_grain.color_ramp = ramp
	m.albedo_texture = _grain
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.3, 0.3, 0.3)
	return m


static func cone_like(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 8
	return m
