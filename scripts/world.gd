class_name World
extends Node3D
## Ryder's woods: the first biome. Dark blue glowing trees, the scrap-and-log
## cabin built into a giant mushroom and a rock, crystals, fireflies, and the
## cave ceiling far overhead.

const SIZE := 160
const CABIN_CLEARING := Vector2(2, 2)
const FIGHT_CLEARING := Vector2(-4, -46)

var noise := FastNoiseLite.new()
var tree_spots: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _static: StaticBody3D


func build() -> void:
	noise.seed = 4242
	noise.frequency = 0.035
	_rng.seed = 7
	for st in build_steps():
		st[1].call()


## The build split into named steps so the loading screen can show progress.
func build_steps() -> Array:
	return [
		["Lighting the caves", _begin],
		["Shaping the ground", _ground],
		["Hanging the crystal sky", _cave_ceiling],
		["Growing the trees", _trees],
		["Growing mushrooms", _mushrooms],
		["Placing crystals and rocks", func(): _crystals(); _fireflies(); _rocks()],
		["Planting glow plants", _plants],
		["Growing the grass", _grass],
		["Raising landmarks", func(): _landmarks(); _light_shafts()],
		["Building Ryder's cabin", func(): _cabin(); _cabin_decor()],
	]


func _begin() -> void:
	_static = StaticBody3D.new()
	_static.collision_layer = 1
	add_child(_static)
	_environment()


func height_at(x: float, z: float) -> float:
	var h := noise.get_noise_2d(x, z) * 1.6 + noise.get_noise_2d(x * 0.35 + 300.0, z * 0.35) * 4.0
	h = _flatten(h, x, z, CABIN_CLEARING, 17.0, 0.0)
	h = _flatten(h, x, z, FIGHT_CLEARING, 14.0, 0.4)
	var e: float = maxf(absf(x), absf(z)) / (SIZE * 0.5)
	h += pow(maxf(e - 0.7, 0.0) / 0.3, 2.0) * 40.0
	return h


func _flatten(h: float, x: float, z: float, c: Vector2, r: float, target: float) -> float:
	var d := Vector2(x, z).distance_to(c)
	return lerpf(h, target, smoothstep(r, r * 0.5, d))


func ground_point(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)


# ---------------------------------------------------------------- environment

var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var mood := "day"
var interior := false
var _dome: MeshInstance3D
var _dome_day: ShaderMaterial
var _dome_night: Material

## The cave ceiling glows like a bright sky by day. "night" is kept for the
## intro (the drop-off and Ryder's lantern walk).
const _DOME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 top : source_color = vec3(0.34, 0.5, 0.98);
uniform vec3 horizon : source_color = vec3(0.66, 0.74, 1.0);
uniform vec3 glow_col : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 light_dir = vec3(-0.45, 0.8, 0.4);
uniform vec3 vein : source_color = vec3(0.42, 0.4, 0.88);
uniform vec3 center = vec3(0.0, -30.0, 0.0);
varying vec3 wpos;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(wpos - center);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(horizon, top, smoothstep(0.05, 0.75, h));
	// the bright crystal patch the light pours from
	float g = max(dot(d, normalize(light_dir)), 0.0);
	c = mix(c, glow_col, pow(g, 6.0) * 0.85);
	c += glow_col * pow(g, 40.0) * 0.6;
	// soft rock ribs across the ceiling so it still reads as a cave
	vec2 uv = d.xz / max(d.y + 0.3, 0.3) * 3.0;
	float r = vn(uv * 1.3) * 0.6 + vn(uv * 3.1) * 0.4;
	c = mix(c, vein, smoothstep(0.6, 0.72, r) * 0.5 * smoothstep(0.15, 0.6, h));
	ALBEDO = c;
}
"""


func _environment() -> void:
	env = Environment.new()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	fill = DirectionalLight3D.new()
	add_child(fill)
	set_mood(mood)


## "day" (the glowing cave) or "night" (the intro).
func set_mood(m: String) -> void:
	mood = m
	var day := m != "night"
	# Grades live in Moods (scripts/art/moods.gd): ADVENTURE by day, MYSTERY at night.
	Moods.apply(env, Moods.MYSTERY if not day else Moods.ADVENTURE, sun, fill)
	if interior:
		Moods.apply(env, Moods.for_place(mood, room))
	if _dome:
		_dome.material_override = _dome_day if day else _dome_night


# ---------------------------------------------------------------- ground

func _ground() -> void:
	var n := SIZE + 1
	var half := SIZE / 2
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	var verts: Array[Vector3] = []
	var cols: Array[Color] = []
	for zi in n:
		for xi in n:
			var x := float(xi - half)
			var z := float(zi - half)
			var h := height_at(x, z)
			heights[zi * n + xi] = h
			verts.append(Vector3(x, h, z))
			var moss := Color(0.2, 0.42, 0.24).lerp(Color(0.17, 0.4, 0.38), noise.get_noise_2d(x * 3.0, z * 3.0) * 0.5 + 0.5)
			var dirt := Color(0.46, 0.36, 0.27)
			var dc := minf(Vector2(x, z).distance_to(CABIN_CLEARING) / 14.0, 1.0)
			var c := dirt.lerp(moss, smoothstep(0.4, 1.0, dc))
			var rock := clampf((h - 3.0) / 10.0, 0.0, 1.0)
			c = c.lerp(Color(0.46, 0.45, 0.5), rock)
			cols.append(c)
	# Normals from the height grid so neighbouring chunks shade the same at the seams
	var norms: Array[Vector3] = []
	norms.resize(n * n)
	for zi in n:
		for xi in n:
			var hl := heights[zi * n + maxi(xi - 1, 0)]
			var hr := heights[zi * n + mini(xi + 1, n - 1)]
			var hd := heights[maxi(zi - 1, 0) * n + xi]
			var hu := heights[mini(zi + 1, n - 1) * n + xi]
			norms[zi * n + xi] = Vector3(hl - hr, 2.0, hd - hu).normalized()
	var mat := Look.ground()
	# Split into 8 x 8 chunks. Each chunk only gets lit by the lights near it,
	# so lamps and crystals don't pop in and out on one giant mesh.
	var chunk := 20
	for cz in range(0, n - 1, chunk):
		for cx in range(0, n - 1, chunk):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for zi in range(cz, mini(cz + chunk, n - 1)):
				for xi in range(cx, mini(cx + chunk, n - 1)):
					var a := zi * n + xi
					var b := a + 1
					var c2 := a + n
					var d := c2 + 1
					for idx in [a, b, c2, b, d, c2]:
						st.set_color(cols[idx])
						st.set_normal(norms[idx])
						st.add_vertex(verts[idx])
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			add_child(mi)

	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	shape.map_data = heights
	var cs := CollisionShape3D.new()
	cs.shape = shape
	_static.add_child(cs)


func _cave_ceiling() -> void:
	var dome := SphereMesh.new()
	dome.radius = 150.0
	dome.height = 300.0
	dome.flip_faces = true
	dome.radial_segments = 24
	dome.rings = 12
	_dome_night = Mat.std(Color(0.03, 0.035, 0.07), 1.0)
	var sh := Shader.new()
	sh.code = _DOME_SHADER
	_dome_day = ShaderMaterial.new()
	_dome_day.shader = sh
	# the bright patch sits opposite the light's travel direction
	var ld := Basis.from_euler(Vector3(deg_to_rad(-52), deg_to_rad(35), 0)) * Vector3(0, 0, 1)
	_dome_day.set_shader_parameter("light_dir", ld)
	_dome = Mat.mesh(self, dome, _dome_day, Vector3(0, -30, 0))

	# Crystal specks in the ceiling, like a night sky underground
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var speck := Mat.sphere(0.7, 6, 3)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.disable_fog = true
	speck.material = smat
	mm.mesh = speck
	mm.instance_count = 320
	var palette := [Color(0.4, 0.9, 1.0), Color(0.5, 0.7, 1.0), Color(0.7, 0.55, 1.0), Color(0.3, 1.0, 0.9)]
	for i in mm.instance_count:
		var a := _rng.randf() * TAU
		var e := deg_to_rad(_rng.randf_range(22.0, 85.0))
		var p := Vector3(cos(e) * cos(a), sin(e), cos(e) * sin(a)) * 140.0 + Vector3(0, -30, 0)
		var s := _rng.randf_range(0.25, 0.8)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), p))
		var c: Color = palette[_rng.randi() % palette.size()]
		mm.set_instance_color(i, c * _rng.randf_range(0.6, 1.4))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


# ---------------------------------------------------------------- trees

func _clear_of_clearings(x: float, z: float) -> bool:
	if Vector2(x, z).distance_to(CABIN_CLEARING) < 17.0:
		return false
	if Vector2(x, z).distance_to(FIGHT_CLEARING) < 12.0:
		return false
	return true


func _trees() -> void:
	for i in 1400:
		var x := _rng.randf_range(-62, 62)
		var z := _rng.randf_range(-62, 62)
		if not _clear_of_clearings(x, z):
			continue
		var h := height_at(x, z)
		if h > 6.0:
			continue
		var ok := true
		for t in tree_spots:
			if Vector2(t.x, t.z).distance_to(Vector2(x, z)) < 3.4:
				ok = false
				break
		if ok:
			tree_spots.append(Vector3(x, h, z))

	# Three tree families so the woods don't read as one shape repeated:
	#   blob  - round puffy canopy (most common)
	#   spire - tall stacked cones with glowing tips
	#   cap   - giant mushroom trees with a glowing underside
	var trunk_x: Array[Transform3D] = []
	var trunk_c: Array[Color] = []
	var blob_x: Array[Transform3D] = []
	var blob_c: Array[Color] = []
	var cone_x: Array[Transform3D] = []
	var cone_c: Array[Color] = []
	var tip_x: Array[Transform3D] = []
	var cap_x: Array[Transform3D] = []
	var cap_c: Array[Color] = []
	var gill_x: Array[Transform3D] = []
	var gill_c: Array[Color] = []
	for i in tree_spots.size():
		var p := tree_spots[i]
		var roll := _rng.randf()
		var kind := 0 if roll < 0.55 else (1 if roll < 0.8 else 2)
		var th := _rng.randf_range(6.5, 11.0)
		var tw := _rng.randf_range(0.32, 0.45)
		var bark := Color(0.32, 0.21, 0.15).lerp(Color(0.38, 0.25, 0.19), _rng.randf())
		if kind == 0:
			var lean := Basis(Vector3(1, 0, 0), _rng.randf_range(-0.06, 0.06))
			trunk_x.append(Transform3D(lean.scaled(Vector3(tw, th, tw)), p + Vector3(0, th * 0.5, 0)))
			trunk_c.append(bark)
			# lush greens and teals, with the odd violet or blossom-pink tree
			var pal := [Color(0.26, 0.6, 0.24), Color(0.18, 0.56, 0.44), Color(0.36, 0.68, 0.28),
					Color(0.2, 0.5, 0.58), Color(0.3, 0.62, 0.3), Color(0.56, 0.34, 0.74), Color(0.86, 0.42, 0.6)]
			var leaf_col: Color = (pal[_rng.randi() % pal.size()] as Color).lerp(Color(0.22, 0.5, 0.3), _rng.randf() * 0.25)
			var k := _rng.randf_range(0.85, 1.25)
			var blobs := [[0.7, Vector3(2.6, 1.7, 2.6)], [0.92, Vector3(2.0, 1.5, 2.0)], [1.1, Vector3(1.25, 1.1, 1.25)]]
			for b2 in 3:
				var yy: float = blobs[b2][0]
				var sc: Vector3 = blobs[b2][1]
				var off := Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4))
				blob_x.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(sc * k), p + Vector3(0, th * yy, 0) + off))
				blob_c.append(leaf_col.lightened(0.08 * b2))
		elif kind == 1:
			th *= 1.25
			trunk_x.append(Transform3D(Basis().scaled(Vector3(tw * 0.7, th, tw * 0.7)), p + Vector3(0, th * 0.5, 0)))
			trunk_c.append(bark)
			var cc := Color(0.14, 0.44, 0.38).lerp(Color(0.18, 0.5, 0.3), _rng.randf())
			for k2 in 4:
				var f := float(k2) / 4.0
				var r := lerpf(2.4, 0.9, f)
				var y := th * (0.46 + f * 0.15)
				cone_x.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(r, r * 1.3, r)), p + Vector3(0, y, 0)))
				cone_c.append(cc.lightened(0.06 * k2))
			tip_x.append(Transform3D(Basis().scaled(Vector3.ONE * 0.28), p + Vector3(0, th * 0.38 + 0.75 * 0.17 * th + 1.6, 0)))
		else:
			th *= 0.85
			var lean2 := Basis(Vector3(0, 0, 1), _rng.randf_range(-0.12, 0.12)) * Basis(Vector3(1, 0, 0), _rng.randf_range(-0.12, 0.12))
			var stem_c := Color(0.5, 0.52, 0.7).lerp(Color(0.62, 0.5, 0.72), _rng.randf())
			trunk_x.append(Transform3D(lean2.scaled(Vector3(tw * 1.3, th, tw * 1.3)), p + Vector3(0, th * 0.5, 0)))
			trunk_c.append(stem_c * 0.55)
			var top := p + lean2 * Vector3(0, th, 0)
			var cr := _rng.randf_range(2.6, 3.6)
			var hue := [Color(0.68, 0.3, 0.86), Color(0.26, 0.56, 0.95), Color(0.95, 0.42, 0.46)][_rng.randi() % 3] as Color
			cap_x.append(Transform3D(lean2.scaled(Vector3(cr, cr * 0.75, cr)), top - Vector3(0, 0.2, 0)))
			cap_c.append(hue)
			gill_x.append(Transform3D(lean2.scaled(Vector3(cr * 0.92, 0.1, cr * 0.92)), top - Vector3(0, 0.22, 0)))
			gill_c.append(hue.lightened(0.5))
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = tw * 0.9
		cyl.height = th
		cs.shape = cyl
		cs.position = p + Vector3(0, th * 0.5, 0)
		_static.add_child(cs)

	var tmat := Mat.std(Color.WHITE, 0.85)
	tmat.vertex_color_use_as_albedo = true
	var lmat := Mat.glow(Color.WHITE, Color(0.35, 0.35, 0.6), 0.22, 0.8)
	lmat.vertex_color_use_as_albedo = true
	lmat.rim_enabled = true
	lmat.rim = 0.6
	var cone_mat := Mat.glow(Color.WHITE, Color(0.05, 0.35, 0.6), 0.35, 0.8)
	cone_mat.vertex_color_use_as_albedo = true
	var cap_mat := Mat.std(Color.WHITE, 0.6)
	cap_mat.vertex_color_use_as_albedo = true
	cap_mat.rim_enabled = true
	cap_mat.rim = 0.8
	var gill_mat := Mat.glow(Color.WHITE, Color(0.9, 0.5, 1.0), 0.8)
	gill_mat.vertex_color_use_as_albedo = true
	var capm := SphereMesh.new()
	capm.radius = 1.0
	capm.height = 1.0
	capm.is_hemisphere = true
	capm.radial_segments = 14
	capm.rings = 5
	var cone := Mat.cone_like(1.0, 1.0)
	cone.radial_segments = 8
	_mm(Mat.cyl(0.55, 1.0, 1.0, 7), tmat, trunk_x, trunk_c)
	_mm(Mat.sphere(1.0, 10, 7), lmat, blob_x, blob_c)
	_mm(cone, cone_mat, cone_x, cone_c)
	_mm(Mat.sphere(1.0, 8, 5), Mat.glow(Color(0.4, 1.0, 0.9), Color(0.4, 1.0, 0.9), 3.0), tip_x, [])
	_mm(capm, cap_mat, cap_x, cap_c)
	_mm(Mat.cyl(1.0, 1.0, 1.0, 14), gill_mat, gill_x, gill_c)


## One MultiMesh from a list of transforms (and optional colors).
func _mm(mesh: Mesh, mat: Material, xs: Array, cs: Array, shadow: bool = true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = cs.size() > 0
	if mesh is ArrayMesh:
		mesh.surface_set_material(0, mat)
	else:
		mesh.set("material", mat)
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		if cs.size() > 0:
			mm.set_instance_color(i, cs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not shadow:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func _mushrooms() -> void:
	var cap_mm := MultiMesh.new()
	cap_mm.transform_format = MultiMesh.TRANSFORM_3D
	cap_mm.use_colors = true
	var cap := SphereMesh.new()
	cap.radius = 1.0
	cap.height = 1.0
	cap.is_hemisphere = true
	cap.radial_segments = 10
	cap.rings = 4
	var cmat := Mat.glow(Color.WHITE, Color(0.2, 0.9, 1.0), 1.6)
	cmat.vertex_color_use_as_albedo = true
	cap.material = cmat
	cap_mm.mesh = cap
	var stem_mm := MultiMesh.new()
	stem_mm.transform_format = MultiMesh.TRANSFORM_3D
	var stem := Mat.cyl(0.6, 0.8, 1.0, 6)
	stem.material = Mat.std(Color(0.45, 0.5, 0.7), 0.7)
	stem_mm.mesh = stem
	var spots: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i in 420:
		var base: Vector3
		if tree_spots.size() > 0 and _rng.randf() < 0.7:
			base = tree_spots[_rng.randi() % tree_spots.size()]
			base += Vector3(_rng.randf_range(-1.6, 1.6), 0, _rng.randf_range(-1.6, 1.6))
		else:
			base = Vector3(_rng.randf_range(-60, 60), 0, _rng.randf_range(-60, 60))
		if Vector2(base.x, base.z).distance_to(CABIN_CLEARING) < 9.0:
			continue
		base.y = height_at(base.x, base.z)
		var s := _rng.randf_range(0.12, 0.32)
		var sh := s * _rng.randf_range(1.2, 2.4)
		spots.append(Transform3D(Basis().scaled(Vector3(s * 0.35, sh, s * 0.35)), base + Vector3(0, sh * 0.5, 0)))
		caps.append(Transform3D(Basis().scaled(Vector3(s, s * 0.9, s)), base + Vector3(0, sh, 0)))
		colors.append([Color(0.3, 1.0, 1.0), Color(0.5, 0.6, 1.0), Color(1.0, 0.5, 0.95)][_rng.randi() % 3])
	stem_mm.instance_count = spots.size()
	cap_mm.instance_count = caps.size()
	for i in spots.size():
		stem_mm.set_instance_transform(i, spots[i])
		cap_mm.set_instance_transform(i, caps[i])
		cap_mm.set_instance_color(i, colors[i])
	for mm in [stem_mm, cap_mm]:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)


func _crystals() -> void:
	var spots := [Vector2(-14, 10), Vector2(18, -10), Vector2(-16, -14), Vector2(-20, -38),
			Vector2(12, -40), Vector2(-6, -58), Vector2(26, 14), Vector2(-28, 26),
			Vector2(30, -28), Vector2(-36, -6), Vector2(8, 26), Vector2(-10, 34)]
	var cols := [Color(0.25, 0.9, 1.0), Color(1.0, 0.35, 0.85), Color(0.6, 0.45, 1.0)]
	for i in spots.size():
		var sp: Vector2 = spots[i]
		var base := ground_point(sp.x, sp.y)
		var col: Color = cols[i % cols.size()]
		var mat := Mat.glow(col.darkened(0.4), col, 2.6, 0.15)
		var root := Node3D.new()
		root.position = base
		add_child(root)
		for k in _rng.randi_range(3, 5):
			var h := _rng.randf_range(1.0, 2.8)
			var m := Mat.mesh(root, Mat.cyl(0.0, _rng.randf_range(0.2, 0.38), h, 6), mat,
					Vector3(_rng.randf_range(-0.5, 0.5), h * 0.4, _rng.randf_range(-0.5, 0.5)),
					Vector3(_rng.randf_range(-28, 28), _rng.randf() * 360.0, _rng.randf_range(-28, 28)))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 1.6
		l.omni_range = 9.0
		l.position = Vector3(0, 1.5, 0)
		root.add_child(l)


func _fireflies() -> void:
	var p := CPUParticles3D.new()
	p.amount = 140
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(45, 3, 45)
	p.position = Vector3(0, 3.5, -15)
	p.gravity = Vector3.ZERO
	p.direction = Vector3(1, 0.3, 0)
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	var m := Mat.sphere(0.05, 6, 3)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.6, 1.0, 0.8)
	m.material = mat
	p.mesh = m
	add_child(p)


# ---------------------------------------------------------------- cabin

func _box_col(center: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = center
	_static.add_child(cs)


## Collision that matches a stretched sphere (the camera and you can't sink into it).
func _ellipsoid_col(center: Vector3, scale: Vector3, rot_deg: Vector3) -> void:
	var b := Basis.from_euler(rot_deg * PI / 180.0)
	var pts := PackedVector3Array()
	for i in 10:
		var lat := lerpf(-PI / 2, PI / 2, i / 9.0)
		for j in 14:
			var lon := TAU * j / 14.0
			pts.append(b * (Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon)) * scale))
	var shp := ConvexPolygonShape3D.new()
	shp.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = shp
	cs.position = center
	_static.add_child(cs)


func _sphere_col(center: Vector3, r: float) -> void:
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	cs.shape = s
	cs.position = center
	_static.add_child(cs)


func _cabin() -> void:
	var root := Node3D.new()
	add_child(root)

	# --- The rock the cabin is built into
	var rock_mat := RockGen.material()
	var rocks := [[Vector3(10, 2, 9), Vector3(7, 5.5, 6)], [Vector3(14.5, 1, 4.5), Vector3(4.5, 3.6, 4.5)],
			[Vector3(7, 1, 13.5), Vector3(5, 3.6, 4)], [Vector3(15, 4, 11), Vector3(4, 6, 4.5)]]
	for r in rocks:
		var c: Vector3 = r[0]
		var s: Vector3 = r[1]
		Mat.mesh(root, RockGen.mesh(int(c.x * 31 + c.z * 7)), rock_mat, c, Vector3(0, 20, 0), s)
		_ellipsoid_col(c, s * 0.97, Vector3(0, 20, 0))

	# --- Giant mushroom
	var stem_mat := Mat.std(Color(0.42, 0.4, 0.6), 0.8)
	Mat.mesh(root, Mat.cyl(1.5, 2.4, 13.0, 14), stem_mat, Vector3(3, 6.5, 9), Vector3(4, 0, -3))
	var cap_mat := Mat.glow(Color(0.42, 0.14, 0.55), Color(0.25, 0.05, 0.35), 0.6, 0.6)
	cap_mat.rim_enabled = true
	cap_mat.rim = 0.5
	var cap_c := Vector3(3.6, 13.2, 9)
	Mat.mesh(root, Mat.sphere(1.0, 24, 12), cap_mat, cap_c, Vector3.ZERO, Vector3(11, 4, 11))
	var gill_mat := Mat.glow(Color(0.5, 0.25, 0.5), Color(0.95, 0.3, 0.85), 1.3)
	Mat.mesh(root, Mat.cyl(10.6, 1.8, 1.0, 24), gill_mat, cap_c - Vector3(0, 0.6, 0))
	var spot_mat := Mat.glow(Color(1.0, 0.7, 0.3), Color(1.0, 0.6, 0.2), 1.3)
	for i in 22:
		var a := TAU * float(i) / 22.0 + _rng.randf() * 0.2
		var e := deg_to_rad(_rng.randf_range(2, 60))
		var p := cap_c + Vector3(11.0 * cos(e) * cos(a), 4.0 * sin(e), 11.0 * cos(e) * sin(a))
		var spot := Mat.mesh(root, Mat.sphere(1.0, 10, 5), spot_mat, p)
		var rel := p - cap_c
		var nrm := Vector3(rel.x / 121.0, rel.y / 16.0, rel.z / 121.0).normalized()
		spot.basis = Basis(Quaternion(Vector3.UP, nrm)) * Basis.from_scale(
				Vector3(1, 0.3, 1) * _rng.randf_range(0.45, 0.85))
	var stem_cs := CollisionShape3D.new()
	var stem_shape := CylinderShape3D.new()
	stem_shape.radius = 2.1
	stem_shape.height = 13.0
	stem_cs.shape = stem_shape
	stem_cs.position = Vector3(3, 6.5, 9)
	_static.add_child(stem_cs)

	# --- Log cabin (front faces -Z)
	var x0 := -1.5
	var x1 := 5.5
	var z0 := 0.6
	var z1 := 6.6
	var log_a := Mat.std(Color(0.36, 0.25, 0.2), 0.85)
	var log_b := Mat.std(Color(0.42, 0.3, 0.24), 0.85)
	var end_mat := Mat.std(Color(0.72, 0.6, 0.45), 0.9)
	var w := x1 - x0
	var d := z1 - z0
	for i in 9:
		var y := 0.22 + i * 0.41
		var m := log_a if i % 2 == 0 else log_b
		for zz: float in [z0, z1]:
			Mat.mesh(root, Mat.cyl(0.22, 0.22, w + 0.7, 10), m, Vector3((x0 + x1) * 0.5, y, zz), Vector3(0, 0, 90))
			for xx: float in [x0 - 0.35, x1 + 0.35]:
				Mat.mesh(root, Mat.cyl(0.2, 0.2, 0.02, 10), end_mat, Vector3(xx, y, zz), Vector3(0, 0, 90))
		for xx: float in [x0, x1]:
			Mat.mesh(root, Mat.cyl(0.21, 0.21, d + 0.7, 10), m, Vector3(xx, y + 0.2, (z0 + z1) * 0.5), Vector3(90, 0, 0))
	_box_col(Vector3((x0 + x1) * 0.5, 1.9, (z0 + z1) * 0.5), Vector3(w + 0.6, 3.8, d + 0.6))

	# Door + windows
	var plank := Mat.std(Color(0.2, 0.13, 0.1), 0.8)
	Mat.mesh(root, Mat.box(Vector3(1.3, 2.3, 0.14)), plank, Vector3(1.0, 1.15, z0 - 0.24))
	var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
	Mat.mesh(root, Mat.sphere(0.07, 8, 4), brass, Vector3(1.45, 1.15, z0 - 0.33))
	var window_mat := Mat.glow(Color(1.0, 0.7, 0.35), Color(1.0, 0.62, 0.25), 3.0)
	var frame := Mat.std(Color(0.06, 0.05, 0.08), 0.8)
	for wx: float in [3.6, -0.6]:
		Mat.mesh(root, Mat.box(Vector3(1.2, 0.95, 0.12)), frame, Vector3(wx, 1.9, z0 - 0.24))
		Mat.mesh(root, Mat.box(Vector3(1.0, 0.75, 0.14)), window_mat, Vector3(wx, 1.9, z0 - 0.25))
		Mat.mesh(root, Mat.box(Vector3(0.06, 0.8, 0.16)), frame, Vector3(wx, 1.9, z0 - 0.27))

	# Scrap metal roof
	var scraps := [Mat.std(Color(0.45, 0.22, 0.12), 0.6, 0.55), Mat.std(Color(0.25, 0.36, 0.4), 0.45, 0.7),
			Mat.std(Color(0.18, 0.2, 0.26), 0.5, 0.7), Mat.std(Color(0.55, 0.42, 0.2), 0.5, 0.6)]
	var ridge_y := 5.0
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var px := x0 - 0.3 + (w + 0.6) * (float(k) + 0.5) / 3.0
			var pz := (z0 + z1) * 0.5 + side * 1.75
			var py := ridge_y - 0.95 + _rng.randf_range(-0.05, 0.05)
			Mat.mesh(root, Mat.box(Vector3((w + 0.6) / 3.0 + 0.15, 0.08, 3.9)), scraps[(k + int(side > 0)) % 4],
					Vector3(px, py, pz), Vector3(-29.0 * side + _rng.randf_range(-2, 2), _rng.randf_range(-3, 3), _rng.randf_range(-2, 2)))
	# Gable ends (dark boards)
	for xx: float in [x0 - 0.05, x1 + 0.05]:
		var g := Mat.mesh(root, PrismMesh.new(), frame, Vector3(xx, 4.35, (z0 + z1) * 0.5), Vector3(0, 90, 0))
		(g.mesh as PrismMesh).size = Vector3(d + 0.4, 1.3, 0.2)
	# Chimney pipe
	var rust := scraps[0] as StandardMaterial3D
	Mat.mesh(root, Mat.cyl(0.24, 0.26, 2.6, 10), rust, Vector3(4.4, 5.4, 4.8))
	Mat.mesh(root, Mat.cyl(0.36, 0.3, 0.3, 10), scraps[2], Vector3(4.4, 6.75, 4.8))

	# Porch lantern with warm light
	Mat.mesh(root, Mat.cyl(0.03, 0.03, 0.6, 6), frame, Vector3(2.3, 3.2, z0 - 0.45))
	Mat.mesh(root, Mat.sphere(0.18, 10, 6), window_mat, Vector3(2.3, 2.8, z0 - 0.45))
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.65, 0.32)
	warm.light_energy = 2.6
	warm.omni_range = 11.0
	warm.position = Vector3(2.3, 2.6, z0 - 1.0)
	warm.shadow_enabled = true
	root.add_child(warm)

	# Barrels and crates
	var barrel := Mat.std(Color(0.22, 0.32, 0.36), 0.5, 0.6)
	for bp: Vector3 in [Vector3(-2.6, 0.55, 0.0), Vector3(-2.3, 0.55, 1.1), Vector3(6.4, 0.55, -0.2)]:
		Mat.mesh(root, Mat.cyl(0.42, 0.42, 1.1, 12), barrel, bp)
		Mat.mesh(root, Mat.torus(0.4, 0.45, 12), rust, bp + Vector3(0, 0.3, 0))
		_box_col(bp, Vector3(0.84, 1.1, 0.84))
	var crate := Mat.std(Color(0.3, 0.2, 0.13), 0.9)
	Mat.mesh(root, Mat.box(Vector3(0.9, 0.9, 0.9)), crate, Vector3(-2.0, 0.45, -1.3), Vector3(0, 20, 0))
	_box_col(Vector3(-2.0, 0.45, -1.3), Vector3(0.9, 0.9, 0.9))

	# --- Tunnel cart: rails out of a tunnel in the rock
	var rail := Mat.std(Color(0.35, 0.36, 0.4), 0.35, 0.85)
	var tie := Mat.std(Color(0.16, 0.12, 0.1), 0.9)
	var tx := 9.6
	for rx: float in [-0.45, 0.45]:
		Mat.mesh(root, Mat.box(Vector3(0.08, 0.1, 9.0)), rail, Vector3(tx + rx, 0.12, -0.8))
	for k in 12:
		Mat.mesh(root, Mat.box(Vector3(1.4, 0.08, 0.22)), tie, Vector3(tx, 0.05, 3.2 - k * 0.75))
	var hole := StandardMaterial3D.new()
	hole.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hole.albedo_color = Color(0.0, 0.0, 0.01)
	Mat.mesh(root, Mat.cyl(1.55, 1.55, 0.3, 20), hole, Vector3(tx, 1.4, 3.35), Vector3(90, 0, 0))
	var beam := Mat.std(Color(0.22, 0.15, 0.11), 0.9)
	Mat.mesh(root, Mat.box(Vector3(0.3, 3.0, 0.3)), beam, Vector3(tx - 1.6, 1.5, 3.0))
	Mat.mesh(root, Mat.box(Vector3(0.3, 3.0, 0.3)), beam, Vector3(tx + 1.6, 1.5, 3.0))
	Mat.mesh(root, Mat.box(Vector3(3.7, 0.35, 0.35)), beam, Vector3(tx, 3.05, 3.0))
	var sign_glow := Mat.glow(Color(0.2, 0.9, 1.0), Color(0.2, 0.9, 1.0), 2.0)
	Mat.mesh(root, Mat.sphere(0.12, 8, 4), sign_glow, Vector3(tx, 3.35, 2.85))
	# The cart
	var cart := Node3D.new()
	cart.position = Vector3(tx, 0.0, -1.6)
	root.add_child(cart)
	Mat.mesh(cart, Mat.box(Vector3(1.3, 0.75, 1.7)), rust, Vector3(0, 0.75, 0))
	Mat.mesh(cart, Mat.box(Vector3(1.4, 0.1, 1.8)), scraps[2], Vector3(0, 1.15, 0))
	for wx: float in [-0.45, 0.45]:
		for wz: float in [-0.55, 0.55]:
			Mat.mesh(cart, Mat.cyl(0.22, 0.22, 0.12, 12), scraps[2], Vector3(wx, 0.3, wz), Vector3(0, 0, 90))
	_box_col(Vector3(tx, 0.75, -1.6), Vector3(1.4, 1.5, 1.8))


## Extra life around the cabin: firewood, fence, lantern posts, a laundry line
## and things you can pick up.
func _cabin_decor() -> void:
	var wood := Mat.wood_free(Color(0.3, 0.2, 0.14), 0.9)
	var wood_dark := Mat.wood_free(Color(0.16, 0.1, 0.09), 0.9)
	var warm := Mat.glow(Color(1.0, 0.75, 0.45), Color(1.0, 0.65, 0.3), 3.0)
	var root := Node3D.new()
	add_child(root)
	# Firewood stack against the cabin side
	for row in 4:
		for i in 6 - row:
			Mat.mesh(root, Mat.cyl(0.11, 0.11, 1.2, 8), wood if (i + row) % 2 else wood_dark,
					Vector3(-1.9 + 0.0, 0.12 + row * 0.2, 3.2 + i * 0.23 + row * 0.11), Vector3(0, 0, 90))
	# Low fence along the front of the clearing
	for i in 9:
		var x := -4.0 + i * 1.1
		if absf(x - 1.0) < 1.6:
			continue
		var y := height_at(x, -4.6)
		Mat.mesh(root, Mat.box(Vector3(0.12, 0.9, 0.12)), wood, Vector3(x, y + 0.45, -4.6), Vector3(0, 0, _rng.randf_range(-4, 4)))
		if i < 8 and absf(x + 0.55 - 1.0) >= 1.6:
			Mat.mesh(root, Mat.box(Vector3(1.1, 0.07, 0.07)), wood_dark, Vector3(x + 0.55, y + 0.7, -4.6))
			Mat.mesh(root, Mat.box(Vector3(1.1, 0.07, 0.07)), wood_dark, Vector3(x + 0.55, y + 0.4, -4.6))
	# Lantern posts on the path
	for lx: float in [-0.5, 2.7]:
		var y := height_at(lx, -3.0)
		Mat.mesh(root, Mat.cyl(0.05, 0.06, 1.8, 8), wood_dark, Vector3(lx, y + 0.9, -3.0))
		Mat.mesh(root, Mat.sphere(0.14, 8, 5), warm, Vector3(lx, y + 1.85, -3.0))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.68, 0.36)
		l.light_energy = 1.8
		l.omni_range = 7.0
		l.position = Vector3(lx, y + 1.8, -3.0)
		root.add_child(l)
	# Laundry line with colorful cloth
	var y2 := height_at(5.5, -3.0)
	for lx: float in [4.2, 8.2]:
		Mat.mesh(root, Mat.cyl(0.05, 0.06, 2.0, 8), wood_dark, Vector3(lx, y2 + 1.0, -3.2))
	Mat.mesh(root, Mat.cyl(0.01, 0.01, 4.0, 4), wood_dark, Vector3(6.2, y2 + 1.95, -3.2), Vector3(0, 0, 90))
	var cols := [Color(0.9, 0.3, 0.45), Color(0.3, 0.7, 0.9), Color(0.95, 0.75, 0.2), Color(0.6, 0.35, 0.9)]
	for i in 4:
		Mat.mesh(root, Mat.box(Vector3(0.5, 0.65, 0.03)), Mat.std(cols[i], 0.95), Vector3(4.8 + i * 0.85, y2 + 1.6, -3.2), Vector3(0, 0, _rng.randf_range(-6, 6)))
	# Sign by the path
	var y3 := height_at(-1.8, -2.4)
	Mat.mesh(root, Mat.cyl(0.05, 0.06, 1.3, 8), wood_dark, Vector3(-1.8, y3 + 0.65, -2.4))
	Mat.mesh(root, Mat.box(Vector3(0.9, 0.35, 0.05)), wood, Vector3(-1.8, y3 + 1.3, -2.4), Vector3(0, 12, 0))
	Mat.mesh(root, Mat.box(Vector3(0.6, 0.08, 0.06)), Mat.glow(Color(0.2, 0.5, 0.6), Color(0.2, 0.9, 1.0), 1.5), Vector3(-1.8, y3 + 1.3, -2.42), Vector3(0, 12, 0))
	# Tree stump seats and a campfire ring
	var fy := height_at(-3.6, -1.6)
	for i in 8:
		var a := TAU * float(i) / 8.0
		Mat.mesh(root, Mat.sphere(0.18, 6, 4), Mat.std(Color(0.2, 0.22, 0.3), 0.9), Vector3(-3.6 + cos(a) * 0.5, fy + 0.08, -1.6 + sin(a) * 0.5), Vector3.ZERO, Vector3(1.2, 0.7, 1.2))
	Mat.mesh(root, Mat.cone_like(0.3, 0.5), Mat.glow(Color(1.0, 0.4, 0.1), Color(1.0, 0.5, 0.15), 3.0), Vector3(-3.6, fy + 0.3, -1.6))
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.55, 0.25)
	fl.light_energy = 2.4
	fl.omni_range = 8.0
	fl.position = Vector3(-3.6, fy + 0.8, -1.6)
	root.add_child(fl)
	for sa: float in [0.4, 2.2, 4.0]:
		var sp := Vector3(-3.6 + cos(sa) * 1.5, 0, -1.6 + sin(sa) * 1.5)
		Mat.mesh(root, Mat.cyl(0.28, 0.32, 0.4, 10), wood, Vector3(sp.x, height_at(sp.x, sp.z) + 0.2, sp.z))
	# Things to pick up around the yard
	Prop.make(root, "box", Vector3(-2.0, height_at(-2.0, -1.3) + 1.0, -1.3), Color(0.35, 0.24, 0.16))
	Prop.make(root, "box", Vector3(-1.5, height_at(-1.5, -1.0) + 0.5, -1.0), Color(0.4, 0.27, 0.18))
	Prop.make(root, "can", Vector3(6.4, height_at(6.4, -0.2) + 1.4, -0.2), Color(0.3, 0.5, 0.55))
	Prop.make(root, "ball", Vector3(3.5, height_at(3.5, -4.0) + 0.5, -4.0), Color(0.95, 0.5, 0.2))
	Prop.make(root, "jar", Vector3(-3.0, height_at(-3.0, -2.2) + 0.5, -2.2), Color(0.4, 0.8, 1.0), true)


# ---------------------------------------------------------------- Phase 2 dressing

## Boulder clusters and lone stones, half buried so nothing floats.
func _rocks() -> void:
	var xs: Array[Transform3D] = []
	var cs: Array[Color] = []
	for i in 70:
		var x := _rng.randf_range(-60, 60)
		var z := _rng.randf_range(-60, 60)
		if not _clear_of_clearings(x, z):
			continue
		var n := _rng.randi_range(1, 4)
		for k in n:
			var r := _rng.randf_range(0.5, 1.6) * (1.4 if k == 0 else 1.0)
			var px := x + _rng.randf_range(-1.4, 1.4)
			var pz := z + _rng.randf_range(-1.4, 1.4)
			var b := Basis(Vector3(_rng.randf(), _rng.randf(), _rng.randf()).normalized(), _rng.randf() * TAU)
			xs.append(Transform3D(b.scaled(Vector3(r * 1.3, r * 0.8, r)), Vector3(px, height_at(px, pz) - r * 0.25, pz)))
			cs.append(Color(0.82, 0.82, 0.86).lerp(Color(1.0, 0.97, 1.0), _rng.randf()))
			if k == 0 and r > 1.2:
				_sphere_col(Vector3(px, height_at(px, pz), pz), r * 0.8)
	# faceted rocks in three shapes so neighbours don't look stamped
	var m := RockGen.material()
	var groups := [[], [], []]
	var gcols := [[], [], []]
	for i in xs.size():
		groups[i % 3].append(xs[i])
		gcols[i % 3].append(cs[i])
	for k in 3:
		_mm(RockGen.mesh(100 + k).duplicate(), m, groups[k], gcols[k])


## Small glowing plants: bulb stalks and curly ferns.
func _plants() -> void:
	var stem_x: Array[Transform3D] = []
	var bulb_x: Array[Transform3D] = []
	var bulb_c: Array[Color] = []
	var cols := [Color(0.4, 1.0, 0.85), Color(1.0, 0.5, 0.85), Color(0.6, 0.6, 1.0), Color(1.0, 0.75, 0.3)]
	for i in 340:
		var x := _rng.randf_range(-58, 58)
		var z := _rng.randf_range(-58, 58)
		if Vector2(x, z).distance_to(CABIN_CLEARING) < 6.0:
			continue
		var y := height_at(x, z)
		var h := _rng.randf_range(0.3, 0.9)
		var c: Color = cols[_rng.randi() % cols.size()]
		for k in _rng.randi_range(1, 3):
			var o := Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))
			var hh := h * _rng.randf_range(0.7, 1.2)
			var tilt := Basis(Vector3(o.z, 0, -o.x).normalized() if o.length() > 0.01 else Vector3.RIGHT, o.length() * 0.8)
			stem_x.append(Transform3D(tilt.scaled(Vector3(0.025, hh, 0.025)), Vector3(x, y, z) + o + tilt * Vector3(0, hh * 0.5, 0)))
			bulb_x.append(Transform3D(Basis().scaled(Vector3.ONE * _rng.randf_range(0.06, 0.11)), Vector3(x, y, z) + o + tilt * Vector3(0, hh, 0)))
			bulb_c.append(c)
	_mm(Mat.cyl(1.0, 1.0, 1.0, 5), Mat.std(Color(0.12, 0.24, 0.26), 0.9), stem_x, [], false)
	var bm := Mat.glow(Color.WHITE, Color.WHITE, 2.4)
	bm.vertex_color_use_as_albedo = true
	bm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_mm(Mat.sphere(1.0, 8, 5), bm, bulb_x, bulb_c, false)


## Grass you can pull for fiber: chunk key -> {mmi, xs}. Pulled tufts hide
## (scaled to zero) and grow back after GRASS_REGROW seconds.
var _grass_chunks := {}
var _pulled := {}            # "kx,kz,i" -> seconds left
const GRASS_REGROW := 90.0
const GRASS_REACH := 1.9


## The nearest unpulled tuft a step or two in front of you, or null.
func grass_in_front(from: Vector3, fwd: Vector3) -> Variant:
	# called every frame by the prompt system: re-scan at most ~7 times a second
	var now := Time.get_ticks_msec()
	if now - _gif_ms < 140 and from.distance_to(_gif_from) < 0.25:
		return _gif_val
	_gif_ms = now
	_gif_from = from
	var hit := _find_tuft(from, fwd)
	_gif_val = null if hit.is_empty() else hit.pos
	return _gif_val


var _gif_ms := -1000
var _gif_from := Vector3.ZERO
var _gif_val: Variant = null


func _find_tuft(from: Vector3, fwd: Vector3) -> Dictionary:
	var f := Vector3(fwd.x, 0, fwd.z)
	if f.length() < 0.01:
		return {}
	f = f.normalized()
	var probe := from + f * 1.0
	var best := {}
	var best_d := GRASS_REACH
	var kx := floori(probe.x / 16.0)
	var kz := floori(probe.z / 16.0)
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var key := Vector2i(kx + dx, kz + dz)
			if not _grass_chunks.has(key):
				continue
			var xs: Array = _grass_chunks[key].xs
			# only tufts that are drawn (graphics quality thins the rest)
			var vis: int = ((_grass_chunks[key].mmi as MultiMeshInstance3D).multimesh).visible_instance_count
			var n := xs.size() if vis < 0 else mini(vis, xs.size())
			for i in n:
				var o: Vector3 = (xs[i] as Transform3D).origin
				if absf(o.x - probe.x) > best_d or absf(o.z - probe.z) > best_d:
					continue
				var d := Vector2(o.x - probe.x, o.z - probe.z).length()
				if d >= best_d:
					continue
				if (o - from).dot(f) < 0.1:
					continue
				if _pulled.has("%d,%d,%d" % [key.x, key.y, i]):
					continue
				best_d = d
				best = {"key": key, "i": i, "pos": o}
	return best


## Pulls the tuft in front of you. True if there was one.
func pull_grass_near(from: Vector3, fwd: Vector3) -> bool:
	var hit := _find_tuft(from, fwd)
	if hit.is_empty():
		return false
	var key: Vector2i = hit.key
	var i: int = hit.i
	var ch: Dictionary = _grass_chunks[key]
	var mm: MultiMesh = (ch.mmi as MultiMeshInstance3D).multimesh
	var t: Transform3D = ch.xs[i]
	mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), t.origin))
	_pulled["%d,%d,%d" % [key.x, key.y, i]] = GRASS_REGROW
	_gif_ms = -1000
	FX.burst(get_parent(), t.origin + Vector3(0, 0.25, 0), Color(0.46, 0.82, 0.36), Color(0.6, 1.0, 0.8), 8, 0.25, false)
	return true


func _regrow(dt: float) -> void:
	if _pulled.is_empty():
		return
	for k: String in _pulled.keys():
		_pulled[k] = float(_pulled[k]) - dt
		if float(_pulled[k]) <= 0.0:
			_pulled.erase(k)
			var p := k.split(",")
			var key := Vector2i(int(p[0]), int(p[1]))
			if _grass_chunks.has(key):
				var ch: Dictionary = _grass_chunks[key]
				(ch.mmi as MultiMeshInstance3D).multimesh.set_instance_transform(int(p[2]), ch.xs[int(p[2])])


## Swaying grass tufts. Count scales with the quality setting.
func _grass() -> void:
	var xs: Array[Transform3D] = []
	var tries := 34000
	for i in tries:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 58.0
		var x := cos(a) * r
		var z := sin(a) * r - 8.0
		var y := height_at(x, z)
		if y > 5.0:
			continue
		# Bare dirt right around the cabin door and along the main trail
		if Vector2(x, z).distance_to(Vector2(1.5, -2.0)) < 4.5:
			continue
		if absf(x + z * 0.08) < 1.2 and z < -3.0 and z > -44.0:
			continue
		var s := _rng.randf_range(0.7, 1.5)
		xs.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.4), s)), Vector3(x, y - 0.02, z)))
	# Shuffle so lowering visible_instance_count thins grass evenly
	for i in range(xs.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t := xs[i]
		xs[i] = xs[j]
		xs[j] = t
	# Chunks of 16 m so the camera only draws grass that's on screen and close
	var buckets := {}
	for t: Transform3D in xs:
		var key := Vector2i(floori(t.origin.x / 16.0), floori(t.origin.z / 16.0))
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(t)
	var tuft := Look.grass_tuft()
	var gmat := Look.grass_mat(Color(0.12, 0.32, 0.16), Color(0.46, 0.82, 0.36), Color(0.6, 1.0, 0.8))
	for key in buckets:
		var mmi := _mm(tuft, gmat, buckets[key], [], false)
		_grass_chunks[key] = {"mmi": mmi, "xs": buckets[key]}
		mmi.add_to_group("scaled_mm")
		mmi.visibility_range_end = 48.0
		mmi.visibility_range_end_margin = 6.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


## Big shapes you can see from far away and navigate by.
func _landmarks() -> void:
	# Giant glowing mushroom north-east of the cabin
	var gm := Vector3(24.0, 0, -22.0)
	gm.y = height_at(gm.x, gm.z)
	var stem := Mat.std(Color(0.55, 0.52, 0.7), 0.7)
	stem.rim_enabled = true
	stem.rim = 0.6
	Mat.mesh(self, Mat.cyl(1.3, 2.1, 16.0, 14), stem, gm + Vector3(0, 8.0, 0), Vector3(0, 0, 6))
	var capm := SphereMesh.new()
	capm.radius = 1.0
	capm.height = 1.0
	capm.is_hemisphere = true
	capm.radial_segments = 24
	capm.rings = 8
	var cap_mat := Mat.glow(Color(0.35, 0.1, 0.45), Color(0.6, 0.2, 0.9), 0.5, 0.5)
	cap_mat.rim_enabled = true
	cap_mat.rim = 0.9
	Mat.mesh(self, capm, cap_mat, gm + Vector3(-1.6, 15.6, 0), Vector3(0, 0, 6), Vector3(9, 5, 9))
	Mat.mesh(self, Mat.cyl(8.4, 8.4, 0.3, 24), Mat.glow(Color(0.9, 0.5, 1.0), Color(0.9, 0.5, 1.0), 2.2), gm + Vector3(-1.6, 15.5, 0), Vector3(0, 0, 6))
	for k in 9:
		var a := TAU * float(k) / 9.0
		Mat.mesh(self, Mat.sphere(0.55, 8, 5), Mat.glow(Color(1, 0.8, 1), Color(1.0, 0.8, 1.0), 2.5),
				gm + Vector3(-1.6 + cos(a) * 5.5, 19.2 + sin(a * 2.0) * 0.4, sin(a) * 5.5))
	var gl := OmniLight3D.new()
	gl.light_color = Color(0.8, 0.45, 1.0)
	gl.light_energy = 3.0
	gl.omni_range = 22.0
	gl.position = gm + Vector3(-1.6, 13.0, 0)
	add_child(gl)
	_sphere_col(gm + Vector3(0, 2.0, 0), 2.2)

	# Rock arch over the trail before the Raider's clearing
	var arch := Vector3(-2.0, 0, -34.0)
	arch.y = height_at(arch.x, arch.z)
	var am := Mat.std(RockGen.SLATE, 0.92)
	var rock_m := RockGen.material()
	for sx: float in [-4.2, 4.2]:
		for k in 4:
			var r := 1.5 - k * 0.18
			Mat.mesh(self, RockGen.mesh(40 + k + int(sx)), rock_m, arch + Vector3(sx + _rng.randf_range(-0.3, 0.3), 0.9 + k * 1.5, _rng.randf_range(-0.3, 0.3)), Vector3(0, _rng.randf() * 360, 0), Vector3(r * 1.1, 1.05, r))
		_box_col(arch + Vector3(sx, 3.0, 0), Vector3(2.2, 6.0, 2.2))
	for k in 7:
		var t := float(k) / 6.0
		var px := lerpf(-4.0, 4.0, t)
		Mat.mesh(self, RockGen.mesh(60 + k), rock_m, arch + Vector3(px, 6.4 + sin(t * PI) * 1.4, 0), Vector3(0, _rng.randf() * 360, 0), Vector3(1.3, 1.05, 1.2))
	for k in 5:
		var c: Color = [Color(0.3, 0.9, 1.0), Color(0.8, 0.4, 1.0)][k % 2]
		Mat.mesh(self, Mat.cyl(0.0, 0.18, 0.8, 5), Mat.glow(c * 0.5, c, 2.5), arch + Vector3(-3.0 + k * 1.5, 5.6 + sin(float(k) / 4.0 * PI) * 1.4, 0.6), Vector3(160, 0, _rng.randf_range(-20, 20)))

	# Stone spires on the edges of the woods, for a skyline
	for i in 10:
		var a := TAU * float(i) / 10.0 + 0.2
		var r := _rng.randf_range(64.0, 74.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r - 8.0)
		p.y = height_at(clampf(p.x, -79, 79), clampf(p.z, -79, 79)) - 2.0
		var hgt := _rng.randf_range(18.0, 34.0)
		Mat.mesh(self, Mat.cyl(_rng.randf_range(0.8, 1.6), _rng.randf_range(3.0, 5.0), hgt, 7), am, p + Vector3(0, hgt * 0.5, 0), Vector3(_rng.randf_range(-6, 6), _rng.randf() * 90, _rng.randf_range(-6, 6)))
		Mat.mesh(self, Mat.cyl(0.0, 0.5, 2.5, 5), Mat.glow(Color(0.3, 0.9, 1.0), Color(0.3, 0.9, 1.0), 2.0), p + Vector3(0, hgt + 0.8, 0))


## Soft beams falling from cracks in the cave ceiling.
func _light_shafts() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(0.5, 0.7, 1.0, 1.0);
uniform float power = 0.09;
void fragment() {
	float edge = pow(abs(dot(NORMAL, VIEW)), 1.6);
	float fall = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.75, UV.y);
	float flick = 0.85 + 0.15 * sin(TIME * 0.7 + UV.x * 6.28);
	ALBEDO = col.rgb * edge * fall * power * flick;
}
"""
	var spots := [[Vector2(-2.0, -12.0), Color(0.55, 0.7, 1.0)], [Vector2(-6.0, -46.0), Color(0.6, 0.65, 1.0)],
			[Vector2(14.0, 6.0), Color(0.75, 0.55, 1.0)], [Vector2(-18.0, -24.0), Color(0.5, 0.85, 1.0)],
			[Vector2(9.0, -30.0), Color(1.0, 0.75, 0.5)]]
	for s in spots:
		var p := ground_point(s[0].x, s[0].y)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("col", s[1])
		var c := Mat.mesh(self, Mat.cyl(1.6, 3.4, 26.0, 16), m, p + Vector3(0, 13.0, 0), Vector3(0, 0, 8))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# A soft pool of light where each beam lands
		Mat.mesh(self, Mat.cyl(3.2, 3.2, 0.02, 20), Mat.additive(Color(s[1].r, s[1].g, s[1].b, 0.06)), p + Vector3(0, 0.08, 0))


## Floating spores that drift around wherever the player is.
func attach_spores(target: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.local_coords = false
	p.amount = 90
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(12, 3, 12)
	p.position = Vector3(0, 1.5, 0)
	p.gravity = Vector3(0, 0.08, 0)
	p.direction = Vector3(0.3, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.25
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.2, 1))
	curve.add_point(Vector2(0.8, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.5, 1.0, 0.9))
	grad.set_color(1, Color(0.85, 0.55, 1.0))
	p.color_initial_ramp = grad
	var m := Mat.sphere(0.035, 5, 3)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	p.mesh = m
	p.add_to_group("scaled_particles")
	target.add_child(p)



## Rooms (Ryder's home, the lab) sit far from the outdoor map, so the sun's
## shadows never reach them and it would light them as if there were no roof.
## Inside, the sun and haze switch off and a soft, bright room light takes
## over; the rooms' own lamps add the warm pools.
var room := ""


func set_interior(on: bool, which := "home") -> void:
	if on == interior and which == room:
		return
	interior = on
	room = which
	if not on:
		sun.visible = true
		fill.visible = true
		set_mood(mood)
		return
	sun.visible = false
	fill.visible = false
	# COZY for the cabin, TECH for the lab (scripts/art/moods.gd)
	Moods.apply(env, Moods.for_place(mood, which))


## Interior lighting follows whichever camera is on screen (player or cutscene).
func _process(_dt: float) -> void:
	_regrow(_dt)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var x := cam.global_position.x
		set_interior(x > 1500.0, "lab" if x > 2500.0 else "home")
