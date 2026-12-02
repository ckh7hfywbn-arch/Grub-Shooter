class_name Toon
extends RefCounted
## Chunky cartoon materials: two-step cel shading, a sharp glossy highlight,
## a soft rim and an ink outline drawn as a second pass.

const INK := Color(0.07, 0.03, 0.11)

const _BODY := """
shader_type spatial;
render_mode cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 c_shadow : source_color = vec4(0.3, 0.25, 0.5, 1.0);
uniform vec4 c_mid : source_color = vec4(0.6, 0.4, 0.5, 1.0);
uniform vec4 c_light : source_color = vec4(1.0);
uniform vec4 c_hi : source_color = vec4(1.0);
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float gloss = 0.0;
uniform float gloss_size = 0.93;
uniform vec4 rim_color : source_color = vec4(0.55, 0.75, 1.0, 1.0);
uniform float rim = 0.22;
uniform float grain = 0.05;
uniform float grad_lo = 0.0;
uniform float grad_hi = 1.9;
uniform float grad_amt = 0.22;
// pattern: 0 none, 1 zigzag bands, 2 diagonal stripes, 3 spots
uniform int pattern = 0;
uniform vec4 pat_a : source_color = vec4(1.0);
uniform vec4 pat_b : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float pat_scale = 10.0;

varying vec3 wpos;
varying vec3 lpos;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
}

vec3 base_color() {
	vec3 c = albedo.rgb;
	if (pattern == 1) {
		float y = lpos.y * pat_scale + abs(fract(lpos.x * pat_scale * 0.9 + lpos.z * pat_scale * 0.9) - 0.5) * 1.4;
		float k = fract(y);
		c = k < 0.22 ? pat_a.rgb : (k > 0.5 && k < 0.62 ? pat_b.rgb : c);
	} else if (pattern == 2) {
		float k = fract((lpos.x + lpos.y) * pat_scale);
		c = k < 0.5 ? pat_a.rgb : c;
	} else if (pattern == 4) {
		// stubble / two-tone region by local height, with a slightly noisy edge
		float e = lpos.y + (vnoise(lpos * 90.0) - 0.5) * 0.014;
		c = mix(c, pat_a.rgb, smoothstep(pat_scale - 0.008, pat_scale + 0.008, e) * pat_b.a);
	} else if (pattern == 5) {
		// head: stubble on the jaw (pat_b) and a buzzcut on the scalp (pat_a).
		// The skull mesh is rotated 180 on Z, so flip x/y back to head space.
		vec3 q = vec3(-lpos.x, -lpos.y, lpos.z);
		float st = smoothstep(pat_scale - 0.008, pat_scale + 0.008, lpos.y + (vnoise(lpos * 90.0) - 0.5) * 0.014);
		c = mix(c, pat_b.rgb, st * pat_b.a);
		float lim = 0.088 - 0.62 * (q.z + 0.12) - 0.28 * abs(q.x);
		// little dip at the temples
		lim += 0.018 * smoothstep(0.03, 0.08, abs(q.x)) * smoothstep(0.0, -0.1, q.z);
		float hm = smoothstep(lim - 0.004, lim + 0.004, q.y + (vnoise(lpos * 260.0) - 0.5) * 0.008);
		vec3 hc = pat_a.rgb * (0.82 + 0.4 * vnoise(lpos * 420.0));
		c = mix(c, hc, hm);
	} else if (pattern == 3) {
		vec3 q = lpos * pat_scale;
		float d = length(fract(q) - 0.5);
		c = d < 0.22 + 0.1 * h3(floor(q)) ? pat_a.rgb : c;
	}
	return c;
}

void fragment() {
	vec3 c = base_color();
	float n = vnoise(wpos * 7.0) * 0.6 + vnoise(wpos * 23.0) * 0.4;
	float g = smoothstep(grad_lo, grad_hi, wpos.y);
	c *= mix(1.0 - grad_amt, 1.0 + grad_amt * 0.15, g) * (1.0 + (n - 0.5) * grain * 2.0);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float r = smoothstep(0.6, 0.78, f) * rim;
	EMISSION = emission.rgb * emission_energy + rim_color.rgb * r * (c * 1.6 + 0.12);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (!LIGHT_IS_DIRECTIONAL) {
		// colored fill/rim lights: one soft clean band, no ramp tint
		DIFFUSE_LIGHT += smoothstep(0.0, 0.25, ndl) * LIGHT_COLOR * ATTENUATION / PI * 0.8;
	} else {
		float s1 = smoothstep(-0.06, 0.0, ndl);
		float s2 = smoothstep(0.14, 0.2, ndl);
		float s3 = smoothstep(0.72, 0.76, ndl);
		vec3 tone = mix(c_shadow.rgb, c_mid.rgb, s1);
		tone = mix(tone, c_light.rgb, s2);
		tone = mix(tone, c_hi.rgb, s3);
		vec3 ratio = tone / max(albedo.rgb, vec3(0.03));
		DIFFUSE_LIGHT += ratio * LIGHT_COLOR * ATTENUATION / PI;
		if (gloss > 0.0) {
			vec3 h = normalize(VIEW + LIGHT);
			float s = smoothstep(gloss_size, gloss_size + 0.012, dot(NORMAL, h));
			SPECULAR_LIGHT += s * gloss * LIGHT_COLOR * ATTENUATION / PI;
		}
	}
}
"""

const _INK := """
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec4 color : source_color = vec4(0.07, 0.03, 0.11, 1.0);
uniform float width = 2.6;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = mat3(MODELVIEW_MATRIX) * NORMAL;
	vec2 d = (PROJECTION_MATRIX * vec4(n, 0.0)).xy;
	float l = length(d);
	if (l > 0.0001) {
		d /= l;
	}
	float px = width * clamp(4.0 / max(clip.w, 0.01), 0.35, 1.6);
	clip.xy += d * px * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = color.rgb;
}
"""

static var _body_shader: Shader
static var _ink_shader: Shader
static var _ink_mats := {}


static func _shaders() -> void:
	if _body_shader == null:
		_body_shader = Shader.new()
		_body_shader.code = _BODY
		_ink_shader = Shader.new()
		_ink_shader.code = _INK


static func ink(width: float = 2.6, c: Color = INK) -> ShaderMaterial:
	_shaders()
	var key := "%s_%s" % [width, c.to_html()]
	if not _ink_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _ink_shader
		m.set_shader_parameter("color", c)
		m.set_shader_parameter("width", width)
		m.render_priority = -1
		_ink_mats[key] = m
	return _ink_mats[key]


static func _hs(c: Color, dh: float, ds: float, dv: float) -> Color:
	var h := c.h
	return Color.from_hsv(fposmod(h + dh, 1.0), clampf(c.s * ds, 0.0, 1.0),
			clampf(c.v * dv, 0.0, 1.0))


## Shift hue toward a target hue by up to amt.
static func _toward(h: float, target: float, amt: float) -> float:
	var d := fposmod(target - h + 0.5, 1.0) - 0.5
	return h + clampf(d, -amt, amt)


## c: base color. Options: glow (Color), energy, gloss, gloss_size, rim,
## rim_color, shade (shadow color), grain, outline (px, 0 = none),
## pattern (1 zigzag, 2 stripes, 3 spots), pat_a, pat_b, pat_scale,
## grad (Vector2 lo/hi height), grad_amt.
static func mat(c: Color, o: Dictionary = {}) -> ShaderMaterial:
	_shaders()
	var m := ShaderMaterial.new()
	m.shader = _body_shader
	m.set_shader_parameter("albedo", c)
	# Painterly ramp: shadows go cooler and richer, highlights warmer.
	var sh: Color
	if o.has("shade"):
		sh = o["shade"]
	else:
		sh = Color.from_hsv(fposmod(_toward(c.h, 0.72, 0.08), 1.0),
				clampf(c.s * 1.1 + 0.08, 0.0, 1.0), c.v * 0.6)
	var mid := Color.from_hsv(fposmod(_toward(c.h, 0.97, 0.05), 1.0),
			clampf(c.s * 1.2 + 0.05, 0.0, 1.0), c.v * 0.84)
	var hi := Color.from_hsv(fposmod(_toward(c.h, 0.12, 0.035), 1.0),
			clampf(c.s * 0.88, 0.0, 1.0), minf(c.v * 1.14 + 0.03, 1.0))
	m.set_shader_parameter("c_shadow", sh)
	if o.has("mid"):
		mid = o["mid"]
	m.set_shader_parameter("c_mid", mid)
	m.set_shader_parameter("c_light", c)
	m.set_shader_parameter("c_hi", hi)
	if o.has("glow"):
		m.set_shader_parameter("emission", o["glow"])
		m.set_shader_parameter("emission_energy", o.get("energy", 1.5))
	m.set_shader_parameter("gloss", o.get("gloss", 0.0))
	m.set_shader_parameter("gloss_size", o.get("gloss_size", 0.93))
	m.set_shader_parameter("rim", o.get("rim", 0.3))
	var rc: Color = o.get("rim_color", Color.from_hsv(fposmod(_toward(c.h, 0.55, 0.12), 1.0),
			clampf(c.s * 0.6 + 0.2, 0.0, 1.0), 1.0))
	m.set_shader_parameter("rim_color", rc)
	m.set_shader_parameter("grain", o.get("grain", 0.05))
	var gr: Vector2 = o.get("grad", Vector2(0.0, 1.9))
	m.set_shader_parameter("grad_lo", gr.x)
	m.set_shader_parameter("grad_hi", gr.y)
	m.set_shader_parameter("grad_amt", o.get("grad_amt", 0.22))
	if o.has("pattern"):
		m.set_shader_parameter("pattern", o["pattern"])
		m.set_shader_parameter("pat_a", o.get("pat_a", Color.WHITE))
		m.set_shader_parameter("pat_b", o.get("pat_b", Color.BLACK))
		m.set_shader_parameter("pat_scale", o.get("pat_scale", 10.0))
	var w: float = o.get("outline", 2.6)
	if w > 0.0:
		m.next_pass = ink(w)
	return m


## Glowing parts: flat bright color, no shading, thin outline.
static func lit(c: Color, energy: float = 2.0, outline: float = 1.6) -> ShaderMaterial:
	return mat(c, {"glow": c, "energy": energy, "rim": 0.0, "outline": outline,
			"shade": c, "grain": 0.0, "grad_amt": 0.0})
