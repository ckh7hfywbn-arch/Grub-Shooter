class_name Moods
extends RefCounted
## Lighting standards. Every place in the game uses one of these grades, so
## the four feelings stay distinct and never drift:
##
##   ADVENTURE  the woods by day: bright crystal-lit cavern, cool blue-violet
##              depth, warm amber key light. Busy but readable.
##   MYSTERY    night (the intro): deep blue, moonlight key, warm lantern fill.
##   COZY       Ryder's cabin: warm amber ambient, lamp pools, soft contrast.
##   TECH       the lab: cool steel-blue ambient kept low so the teal screens,
##              violet crystals and amber work lights carve the room.
##   (DANGER    is carried by the UI and red-amber practical lights, not by a
##              global grade, so fights stay readable.)
##
## Rules shared by every grade:
##   - shadows are tinted (blue-violet outdoors, warm brown inside), never black
##   - glow only on things that emit (HDR threshold ~1), never on surfaces
##   - saturation boost <= 1.2; contrast 1.05 - 1.15
##   - one warm and one cool light in every shot

# ---------------------------------------------------------------- light colors
# Practical light colors. Room builders pick from these rather than inventing.
const LAMP_WARM := Color(1.0, 0.72, 0.45)       # cozy bulbs, lanterns
const LAMP_CANDLE := Color(1.0, 0.62, 0.32)     # low warm pools
const TECH_TEAL := Color(0.3, 0.95, 0.9)        # screens, terminals
const TECH_BLUE := Color(0.35, 0.6, 1.0)        # electric fixtures
const CRYSTAL_VIOLET := Color(0.7, 0.45, 1.0)   # Grub / crystal glow
const DANGER_RED := Color(1.0, 0.32, 0.22)      # hostile, alarms
const MOON := Color(0.78, 0.85, 1.0)

# ---------------------------------------------------------------- grades
const ADVENTURE := {
	"ambient": Color(0.6, 0.66, 0.95), "ambient_energy": 0.78,
	"exposure": 1.05, "white": 1.6,
	"glow": 0.45, "bloom": 0.04, "threshold": 1.1,
	"fog": true, "fog_color": Color(0.56, 0.62, 0.98), "fog_density": 0.0032, "fog_height": 0.0, "fog_height_density": 0.0,
	"saturation": 1.16, "contrast": 1.13,
	"sun": Color(1.0, 0.9, 0.74), "sun_energy": 1.75, "sun_rot": Vector3(-52, 35, 0), "shadow": 0.62,
	"fill": Color(0.5, 0.6, 1.0), "fill_energy": 0.4, "fill_rot": Vector3(-30, 215, 0),
	"bg": Color(0.5, 0.62, 1.0),
}

const MYSTERY := {
	"ambient": Color(0.42, 0.44, 0.58), "ambient_energy": 0.95,
	"exposure": 1.25, "white": 1.2,
	"glow": 0.7, "bloom": 0.06, "threshold": 0.95,
	"fog": true, "fog_color": Color(0.08, 0.11, 0.24), "fog_density": 0.009, "fog_height": 0.6, "fog_height_density": 0.08,
	"saturation": 1.15, "contrast": 1.05,
	"sun": MOON, "sun_energy": 1.05, "sun_rot": Vector3(-48, 35, 0), "shadow": 0.5,
	"fill": Color(1.0, 0.7, 0.48), "fill_energy": 0.42, "fill_rot": Vector3(-25, 215, 0),
	"bg": Color(0.025, 0.035, 0.08),
}

const COZY := {
	"ambient": Color(1.0, 0.9, 0.8), "ambient_energy": 0.98,
	"exposure": 1.1, "white": 1.5,
	"glow": 0.42, "bloom": 0.02, "threshold": 1.15,
	"fog": false,
	"saturation": 1.12, "contrast": 1.1,
}

const TECH := {
	"ambient": Color(0.7, 0.76, 1.0), "ambient_energy": 1.05,
	"exposure": 1.12, "white": 1.5,
	"glow": 0.55, "bloom": 0.03, "threshold": 1.05,
	"fog": false,
	"saturation": 1.14, "contrast": 1.12,
}


static func for_place(mood: String, room: String) -> Dictionary:
	if room == "lab":
		return TECH
	if room == "home":
		return COZY
	return MYSTERY if mood == "night" else ADVENTURE


## Apply a grade to the shared environment (and the sun/fill when outdoors).
static func apply(env: Environment, g: Dictionary, sun: DirectionalLight3D = null,
		fill: DirectionalLight3D = null) -> void:
	env.background_mode = Environment.BG_COLOR
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ambient_light_color = g.ambient
	env.ambient_light_energy = g.ambient_energy
	env.tonemap_exposure = g.exposure
	env.tonemap_white = g.white
	env.glow_intensity = g.glow
	env.glow_bloom = g.bloom
	env.glow_hdr_threshold = g.threshold
	env.adjustment_saturation = g.saturation
	env.adjustment_contrast = g.contrast
	env.fog_enabled = g.fog
	if g.fog:
		env.fog_sky_affect = 0.0
		env.fog_light_color = g.fog_color
		env.fog_density = g.fog_density
		env.fog_height = g.fog_height
		env.fog_height_density = g.fog_height_density
	if g.has("bg"):
		env.background_color = g.bg
	if sun and g.has("sun"):
		sun.light_color = g.sun
		sun.light_energy = g.sun_energy
		sun.rotation_degrees = g.sun_rot
		sun.shadow_opacity = g.shadow
	if fill and g.has("fill"):
		fill.light_color = g.fill
		fill.light_energy = g.fill_energy
		fill.rotation_degrees = g.fill_rot
