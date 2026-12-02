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

varying vec4 vcol;

void vertex() {
	// vertex colors arrive sRGB-encoded; light them in linear space
	vcol = COLOR;
}

void fragment() {
	vec3 c = vcol.rgb * tint.rgb;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = rim_color.rgb * smoothstep(0.6, 0.8, f) * rim * (c * 1.4 + 0.08) + flash_color.rgb * flash;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (!LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += smoothstep(0.0, 0.25, ndl) * LIGHT_COLOR * ATTENUATION / PI * 0.85;
	} else {
		float s1 = smoothstep(-0.05, 0.03, ndl);
		float s2 = smoothstep(0.5, 0.56, ndl);
		vec3 tone = mix(shadow_tint.rgb * 1.05, vec3(0.95), s1);
		tone = mix(tone, vec3(1.05, 1.02, 1.0), s2);
		DIFFUSE_LIGHT += tone * LIGHT_COLOR * ATTENUATION / PI;
		vec3 h = normalize(VIEW + LIGHT);
		float sp = smoothstep(0.9, 0.915, dot(NORMAL, h));
		SPECULAR_LIGHT += sp * vcol.a * LIGHT_COLOR * ATTENUATION / PI * 1.4;
	}
}
"""

const _GLOW := """
shader_type spatial;
render_mode cull_back, unshaded;

uniform float energy = 2.6;
uniform float flash = 0.0;
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	ALBEDO = vcol.rgb * (energy * 0.6 + flash);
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
static func apply(model: Node, outline: float = 2.2) -> Dictionary:
	_shaders()
	var toon := ShaderMaterial.new()
	toon.shader = _toon_shader
	if outline > 0.0:
		toon.next_pass = Toon.ink(outline)
	var glow := ShaderMaterial.new()
	glow.shader = _glow_shader
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			var nm := src.resource_name if src else ""
			m.set_surface_override_material(i, glow if nm.begins_with("GLOW") else toon)
	return {"toon": toon, "glow": glow}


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
