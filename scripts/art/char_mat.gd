class_name CharMat
extends RefCounted
## Materials for characters built with the Blender kit (tools/blender).
## Those models carry their colors as vertex colors (alpha = gloss) and use
## two material slots: TOON and GLOW. This swaps them for our cel shader with
## the ink outline, so rigged characters match the rest of the game.

const _TOON := """
shader_type spatial;
render_mode cull_back;

uniform vec4 shadow_tint : source_color = vec4(0.62, 0.58, 0.88, 1.0);
uniform vec4 rim_color : source_color = vec4(0.62, 0.76, 1.0, 1.0);
uniform float rim = 0.4;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.95, 0.9, 1.0);
uniform vec4 tint : source_color = vec4(1.0);
// a > 0: recolor purple parts (Grub color variants)
uniform vec4 swap_color : source_color = vec4(0.0);
// 1 = volcanic glass skin on glassy parts (Guppy): sheen, flecks, ember cracks
uniform float skin_fx = 0.0;
// how much sun shadow lands on the character (1 = full; heroes with sculpted
// faces use less so the face never gets torn shadow edges)
uniform float self_shadow = 1.0;
// strength of point lights (rooms with several lamps can blow out light outfits)
uniform float omni_gain = 1.0;

varying vec4 vcol;
varying vec3 lpos;
varying vec3 lnorm;

float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 swap_purple(vec3 c) {
	float purp = smoothstep(0.12, 0.25, c.b - c.g) * smoothstep(0.08, 0.18, c.r - c.g);
	float lum = max(c.r, c.b);
	vec3 to = swap_color.rgb * (lum / max(max(swap_color.r, swap_color.g), max(swap_color.b, 0.01)));
	return mix(c, to, purp * swap_color.a);
}

void vertex() {
	vcol = COLOR;
	lpos = VERTEX;
	lnorm = NORMAL;
}

void fragment() {
	vec3 c = swap_purple(vcol.rgb) * tint.rgb;
	float fx = skin_fx * step(0.001, vcol.a) * step(vcol.a, 0.3);
	vec3 glass_em = vec3(0.0);
	if (fx > 0.0) {
		// volcanic glass: mottled depth, glinting flecks, an iridescent sheen
		// at grazing angles and fine ember cracks across the back
		float mot = vn3(lpos * 6.0) * 0.6 + vn3(lpos * 13.0) * 0.4;
		c *= mix(0.8, 1.25, mot);
		float speck = step(0.9, vn3(lpos * 64.0));
		float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		float hue = 0.5 + 0.5 * sin(dot(lpos, vec3(9.0, 7.0, 11.0)) + fres * 5.0);
		vec3 irid = mix(vec3(0.62, 0.3, 1.0), vec3(0.22, 0.78, 1.0), hue);
		float dark = 1.0 - smoothstep(0.12, 0.3, max(c.r, max(c.g, c.b)));
		float n = vn3(lpos * 4.0 + vec3(3.1));
		float crack = (1.0 - smoothstep(0.006, 0.022, abs(n - 0.5))) * smoothstep(0.45, 0.85, lnorm.y) * dark;
		glass_em = irid * (fres * 0.5 + speck * 0.15) * dark
				+ vec3(1.0, 0.45, 0.12) * crack * (0.75 + 0.25 * sin(TIME * 2.2 + lpos.x * 9.0)) * 1.0;
		glass_em *= fx;
	}
	// crystals on Guppy: inner banding and bright facet edges, like cut gems
	float gem = skin_fx * step(0.45, vcol.a) * step(vcol.a, 0.55);
	if (gem > 0.0) {
		float band = vn3(lpos * 9.0 + vec3(1.7)) * 0.6 + vn3(lpos * 23.0) * 0.4;
		c *= mix(0.72, 1.18, band);
		float gf = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
		glass_em += c * gf * 0.7 * gem;
	}
	// gloss 0.45-0.55 = crystal: a soft inner light and a rim tinted by its own color
	float crystal = step(0.45, vcol.a) * step(vcol.a, 0.55);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 rim_c = mix(rim_color.rgb, c * 1.3 + 0.05, crystal);
	EMISSION = rim_c * smoothstep(0.6, 0.8, f) * mix(rim, 0.7, crystal) * mix(c * 1.4 + 0.08, vec3(1.0), crystal)
		+ c * 0.1 * crystal + glass_em + flash_color.rgb * flash;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (!LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += smoothstep(0.0, 0.25, ndl) * LIGHT_COLOR * ATTENUATION / PI * 0.85 * omni_gain;
	} else {
		float att = mix(1.0, ATTENUATION, self_shadow);
		float s1 = smoothstep(-0.05, 0.03, ndl);
		float s2 = smoothstep(0.5, 0.56, ndl);
		vec3 tone = mix(shadow_tint.rgb * 1.05, vec3(0.95), s1);
		tone = mix(tone, vec3(1.05, 1.02, 1.0), s2);
		DIFFUSE_LIGHT += tone * LIGHT_COLOR * att / PI;
		vec3 h = normalize(VIEW + LIGHT);
		// gloss 0.3 and under = glassy: a small sharp highlight (obsidian skin);
		// above that = the broad metal highlight
		float glassy = step(0.001, vcol.a) * step(vcol.a, 0.3) + step(0.45, vcol.a) * step(vcol.a, 0.55);
		float th = mix(0.9, 0.989, glassy);
		float sp = smoothstep(th, th + 0.006, dot(NORMAL, h));
		// glassy glints are softer, and lavender on Guppy's volcanic glass skin
		vec3 gl = mix(vec3(1.0), vec3(0.78, 0.7, 1.0), skin_fx);
		SPECULAR_LIGHT += sp * mix(vcol.a, mix(0.8, 0.4, skin_fx), glassy) * mix(vec3(1.0), gl, glassy) * LIGHT_COLOR * att / PI * 1.4;
	}
}
"""

const _GLOW := """
shader_type spatial;
render_mode cull_back, unshaded;

uniform float energy = 2.6;
uniform float flash = 0.0;
uniform vec4 swap_color : source_color = vec4(0.0);
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	vec3 c = vcol.rgb;
	float purp = smoothstep(0.12, 0.25, c.b - c.g) * smoothstep(0.08, 0.18, c.r - c.g);
	vec3 to = swap_color.rgb * (max(c.r, c.b) / max(max(swap_color.r, swap_color.g), max(swap_color.b, 0.01)));
	c = mix(c, to, purp * swap_color.a);
	ALBEDO = c * (energy * 0.6 + flash);
}
"""

static var _toon_shader: Shader
static var _glow_shader: Shader


static func _shaders() -> void:
	if _toon_shader == null:
		_toon_shader = Shader.new()
		_toon_shader.code = _TOON
		_glow_shader = Shader.new()
		_glow_shader.code = _GLOW


## Gives `model` its own pair of materials (so hit flashes stay per
## character) and returns them as {"toon": ..., "glow": ...}.
## `tints`: mesh name -> Color. Those meshes get their own toon material
## multiplied by the color (used to dye the player's jacket per outfit).
static func apply(model: Node, outline: float = 2.2, tints: Dictionary = {}) -> Dictionary:
	_shaders()
	var toon := ShaderMaterial.new()
	toon.shader = _toon_shader
	if outline > 0.0:
		toon.next_pass = Toon.ink(outline)
	var glow := ShaderMaterial.new()
	glow.shader = _glow_shader
	var out := {"toon": toon, "glow": glow}
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var mat := toon
		if tints.has(String(m.name)):
			mat = toon.duplicate() as ShaderMaterial
			mat.set_shader_parameter("tint", tints[String(m.name)])
			out[String(m.name)] = mat
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			var nm := src.resource_name if src else ""
			m.set_surface_override_material(i, glow if nm.begins_with("GLOW") else mat)
	return out


static func set_flash(mats: Dictionary, amount: float) -> void:
	if mats.is_empty():
		return
	(mats.toon as ShaderMaterial).set_shader_parameter("flash", amount)
	(mats.glow as ShaderMaterial).set_shader_parameter("flash", amount)


## Shows one of the meshes whose names start with `prefix` and hides the rest.
## Returns the name shown.
static func pick_variant(model: Node, prefix: String, which: int = -1) -> String:
	var opts: Array[Node3D] = []
	for n in model.find_children(prefix + "*", "Node3D", true, false):
		opts.append(n as Node3D)
	if opts.is_empty():
		return ""
	var k := which if which >= 0 else randi() % opts.size()
	for i in opts.size():
		opts[i].visible = i == k % opts.size()
	return opts[k % opts.size()].name


## Marks the looping clips (glTF clips import as one-shots).
static func set_loops(ap: AnimationPlayer, names: Array) -> void:
	for n: String in names:
		if ap.has_animation(n):
			ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
