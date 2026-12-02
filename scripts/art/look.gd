class_name Look
extends RefCounted
## The Grub Shooter look: comic ink outlines drawn from the depth buffer,
## a painted ground, plank wood and stone block shaders, swaying grass.
## Every surface in the game should come from here or from Mat/Toon so the
## world, the cabin and the characters read as one universe.

const INK := Color(0.05, 0.02, 0.09)

# ------------------------------------------------------------------ outline
# A full-screen pass. Wherever the depth jumps (an object's silhouette against
# what's behind it) it draws a dark ink line. Lines thin out and fade with
# distance so the far forest stays soft and atmospheric.
const _OUTLINE := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 ink : source_color = vec4(0.05, 0.02, 0.09, 1.0);
uniform float width = 1.6;
uniform float strength = 0.85;
uniform float fade_near = 22.0;
uniform float fade_far = 55.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

float lin(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv * 2.0 - 1.0, d * 2.0 - 1.0);
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = max(width, VIEWPORT_SIZE.y / 480.0) / VIEWPORT_SIZE;
	float c = lin(SCREEN_UV, INV_PROJECTION_MATRIX);
	float n1 = lin(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float n2 = lin(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float n3 = lin(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float n4 = lin(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	// Only the nearer side of a depth jump gets the line, so lines sit on
	// the object's edge, not on the background behind it.
	float far_side = max(max(n1, n2), max(n3, n4)) - c;
	float e = smoothstep(0.06, 0.14, far_side / max(c, 0.05));
	// Second test: creases (a sharp change in slope) for inside corners.
	float lap = abs(n1 + n2 + n3 + n4 - 4.0 * c) / max(c, 0.05);
	e = max(e, smoothstep(0.05, 0.12, lap) * 0.55);
	float fade = 1.0 - smoothstep(fade_near, fade_far, c);
	ALBEDO = ink.rgb;
	ALPHA = clamp(e * fade * strength, 0.0, 1.0);
}
"""

# ------------------------------------------------------------------ ground
const _GROUND := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 moss_a : source_color = vec4(0.22, 0.46, 0.24, 1.0);
uniform vec4 moss_b : source_color = vec4(0.18, 0.44, 0.4, 1.0);
uniform vec4 fleck : source_color = vec4(0.3, 0.75, 0.9, 1.0);

varying vec3 wpos;

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	vec3 c = COLOR.rgb;
	// Big painted patches of moss in two hues
	float big = vn(p * 0.09) * 0.65 + vn(p * 0.23) * 0.35;
	vec3 moss = mix(moss_a.rgb, moss_b.rgb, smoothstep(0.35, 0.65, big));
	float grassy = smoothstep(0.08, 0.16, length(c - vec3(0.46, 0.36, 0.27)));
	c = mix(c, mix(c, moss, 0.55), grassy);
	// Brush strokes: posterised mid detail so it reads hand-painted, not noisy
	float mid = vn(p * 0.9 + vec2(big * 3.0));
	c *= 0.86 + floor(mid * 4.0) / 4.0 * 0.28;
	// Pebbles and glowing flecks
	vec2 cell = floor(p * 2.2);
	vec2 f = fract(p * 2.2) - 0.5;
	float r = h2(cell);
	float peb = 1.0 - smoothstep(0.08, 0.12, length(f - (vec2(h2(cell + 3.1), h2(cell + 7.7)) - 0.5) * 0.5));
	c = mix(c, c * 1.5 + vec3(0.03), peb * step(0.82, r));
	float glow = peb * step(0.975, r) * grassy;
	ALBEDO = c;
	ROUGHNESS = 0.95;
	EMISSION = fleck.rgb * glow * 1.6;
}
"""

# ------------------------------------------------------------------ planks / stone
const _SURFACE := """
shader_type spatial;
render_mode diffuse_lambert;

uniform vec4 albedo : source_color = vec4(0.3, 0.2, 0.15, 1.0);
uniform int kind = 0; // 0 planks, 1 stone blocks
uniform float board = 0.28;
uniform float rough = 0.85;

varying vec3 wpos;
varying vec3 wnrm;

float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(wnrm);
	// u runs along the board, v across it
	vec2 uv;
	if (an.y > an.x && an.y > an.z) {
		uv = wpos.xz;
	} else if (an.x > an.z) {
		uv = vec2(wpos.z, wpos.y);
	} else {
		uv = vec2(wpos.x, wpos.y);
	}
	vec3 c = albedo.rgb;
	float row = floor(uv.y / board);
	float across = fract(uv.y / board);
	if (kind == 0) {
		float len = 2.4;
		float off = h1(row) * len;
		float col = floor((uv.x + off) / len);
		float along = fract((uv.x + off) / len);
		float id = h2(vec2(row, col));
		c *= 0.8 + id * 0.35;
		// Grain streaks stretched along the board
		float g = vn(vec2(uv.x * 1.2, uv.y * 26.0) + id * 13.0);
		c *= 0.82 + g * 0.3;
		// Knots
		vec2 kp = vec2(fract(along * 3.0 + id) - 0.5, across - 0.5);
		c *= 1.0 - (1.0 - smoothstep(0.03, 0.08, length(kp * vec2(0.6, 1.0)))) * 0.35 * step(0.6, id);
		// Dark seams between boards and at board ends
		float seam = smoothstep(0.0, 0.06, across) * smoothstep(1.0, 0.94, across);
		seam *= smoothstep(0.0, 0.015, along) * smoothstep(1.0, 0.985, along);
		c *= 0.45 + seam * 0.55;
	} else {
		float bw = board * 2.2;
		float off = mod(row, 2.0) * 0.5 * bw;
		float col = floor((uv.x + off) / bw);
		float along = fract((uv.x + off) / bw);
		float id = h2(vec2(row, col));
		c *= 0.78 + id * 0.4;
		c *= 0.85 + vn(uv * 6.0 + id * 9.0) * 0.25;
		float m = smoothstep(0.0, 0.05, across) * smoothstep(1.0, 0.95, across)
				* smoothstep(0.0, 0.03, along) * smoothstep(1.0, 0.97, along);
		c *= 0.35 + m * 0.65;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
}
"""

# ------------------------------------------------------------------ grass
const _GRASS := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled, depth_draw_never;

uniform vec4 base_col : source_color = vec4(0.04, 0.1, 0.16, 1.0);
uniform vec4 tip_col : source_color = vec4(0.2, 0.5, 0.75, 1.0);
uniform vec4 glow_col : source_color = vec4(0.4, 0.9, 1.0, 1.0);

varying float h;
varying float tint;

void vertex() {
	h = UV.y;
	vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	tint = fract(sin(dot(world.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float w = sin(TIME * 1.6 + world.x * 0.35 + world.z * 0.22) * 0.5
			+ sin(TIME * 3.1 + world.x * 1.3) * 0.18;
	VERTEX.x += w * 0.22 * h * h;
	VERTEX.z += w * 0.12 * h * h;
}

void fragment() {
	vec3 c = mix(base_col.rgb, tip_col.rgb * (0.75 + tint * 0.5), h);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	// A few blades have glowing tips
	EMISSION = glow_col.rgb * smoothstep(0.75, 1.0, h) * step(0.88, tint) * 1.8;
}
"""

static var _outline_shader: Shader
static var _ground_shader: Shader
static var _surface_shader: Shader
static var _grass_shader: Shader
static var _outline_mat: ShaderMaterial
static var _surface_cache := {}
static var outlines: Array[MeshInstance3D] = []


static func _s(code: String) -> Shader:
	var s := Shader.new()
	s.code = code
	return s


## Hang the ink-outline pass off a camera. Hidden on Low quality.
static func add_outline(cam: Camera3D) -> MeshInstance3D:
	if _outline_mat == null:
		_outline_shader = _s(_OUTLINE)
		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = _outline_shader
		_outline_mat.render_priority = 100
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _outline_mat
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0, -1.0)
	cam.add_child(mi)
	mi.visible = GameSettings.quality >= 1
	if "--outlinedebug" in OS.get_cmdline_user_args():
		_outline_mat.set_shader_parameter("ink", Color(1, 0, 0))
	outlines.append(mi)
	return mi


static func set_outlines(on: bool) -> void:
	for o in outlines:
		if is_instance_valid(o):
			o.visible = on


static func ground() -> ShaderMaterial:
	if _ground_shader == null:
		_ground_shader = _s(_GROUND)
	var m := ShaderMaterial.new()
	m.shader = _ground_shader
	return m


## Plank wood (kind 0) or stone blocks (kind 1). Shared per color.
static func surface(c: Color, kind: int = 0, board: float = 0.28, rough: float = 0.85) -> ShaderMaterial:
	var key := "%s|%d|%.3f|%.2f" % [c.to_html(), kind, board, rough]
	if _surface_cache.has(key):
		return _surface_cache[key]
	if _surface_shader == null:
		_surface_shader = _s(_SURFACE)
	var m := ShaderMaterial.new()
	m.shader = _surface_shader
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("board", board)
	m.set_shader_parameter("rough", rough)
	_surface_cache[key] = m
	return m


static func grass_mat(base: Color, tip: Color, glow: Color) -> ShaderMaterial:
	if _grass_shader == null:
		_grass_shader = _s(_GRASS)
	var m := ShaderMaterial.new()
	m.shader = _grass_shader
	m.set_shader_parameter("base_col", base)
	m.set_shader_parameter("tip_col", tip)
	m.set_shader_parameter("glow_col", glow)
	return m


## A tuft of 4 curved blades. UV.y runs 0 at the root to 1 at the tip.
static func grass_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var a := TAU * float(k) / 4.0 + 0.4 * float(k % 2)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var hgt := 0.34 + 0.1 * float(k % 3)
		var base := d * 0.04
		var n := (d + Vector3(0, 1.2, 0)).normalized()
		# Two segments that bend outward, narrowing to a point
		var pts := [
			[base - side * 0.035, 0.0], [base + side * 0.035, 0.0],
			[base + d * 0.07 + Vector3(0, hgt * 0.55, 0) - side * 0.025, 0.55],
			[base + d * 0.07 + Vector3(0, hgt * 0.55, 0) + side * 0.025, 0.55],
			[base + d * 0.2 + Vector3(0, hgt, 0), 1.0],
		]
		for tri: Array in [[0, 1, 2], [1, 3, 2], [2, 3, 4]]:
			for i: int in tri:
				st.set_normal(n)
				st.set_uv(Vector2(0.5, pts[i][1]))
				st.add_vertex(pts[i][0])
	return st.commit()
