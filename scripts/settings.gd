class_name GameSettings
extends RefCounted
## Player options saved between runs. Every option here is read by a real
## system; nothing is decorative.
##   graphics   quality (0 Low, 1 Medium default, 2 High), render scale, fullscreen,
##              vsync, frame cap, field of view, FPS counter
##   audio      master / music / effects volume (buses Master, Music, SFX)
##   controls   look speed, invert look, touch button size
##   access     subtitle size, dialogue backing, screen shake, flashes, crosshair size

const PATH := "user://settings.cfg"

static var quality := 1
static var render_scale := 1.0     # 0.5 .. 1.0 of the window, Low also caps it at 0.75
static var fullscreen := false
static var vsync := true
static var max_fps := 0            # 0 = no cap
static var fov := 78.0
static var show_fps := false
static var volume := 0.8           # master
static var music_vol := 0.8
static var sfx_vol := 1.0
static var sens := 1.0
static var invert_y := false
static var touch_size := 1         # 0 small, 1 normal, 2 large
static var text_size := 1          # 0 small, 1 normal, 2 large  (dialogue + subtitles)
static var text_bg := 0.95         # dialogue / subtitle backing opacity
static var shake := 2              # 0 off, 1 reduced, 2 full
static var flashes := true         # false = soften full-screen flashes
static var crosshair := 1          # 0 small, 1 normal, 2 large

const FPS_CAPS := [0, 30, 60, 120, 144]


static func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	quality = clampi(int(cf.get_value("graphics", "quality", 1)), 0, 2)
	render_scale = clampf(float(cf.get_value("graphics", "render_scale", 1.0)), 0.5, 1.0)
	fullscreen = bool(cf.get_value("graphics", "fullscreen", false))
	vsync = bool(cf.get_value("graphics", "vsync", true))
	max_fps = int(cf.get_value("graphics", "max_fps", 0))
	if not FPS_CAPS.has(max_fps):
		max_fps = 0
	fov = clampf(float(cf.get_value("graphics", "fov", 78.0)), 60.0, 100.0)
	show_fps = bool(cf.get_value("graphics", "show_fps", false))
	sens = clampf(float(cf.get_value("controls", "sens", 1.0)), 0.2, 3.0)
	invert_y = bool(cf.get_value("controls", "invert_y", false))
	touch_size = clampi(int(cf.get_value("controls", "touch_size", 1)), 0, 2)
	volume = clampf(float(cf.get_value("audio", "volume", 0.8)), 0.0, 1.0)
	music_vol = clampf(float(cf.get_value("audio", "music", 0.8)), 0.0, 1.0)
	sfx_vol = clampf(float(cf.get_value("audio", "sfx", 1.0)), 0.0, 1.0)
	text_size = clampi(int(cf.get_value("access", "text_size", 1)), 0, 2)
	text_bg = clampf(float(cf.get_value("access", "text_bg", 0.95)), 0.4, 1.0)
	shake = clampi(int(cf.get_value("access", "shake", 2)), 0, 2)
	flashes = bool(cf.get_value("access", "flashes", true))
	crosshair = clampi(int(cf.get_value("access", "crosshair", 1)), 0, 2)


static func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("graphics", "quality", quality)
	cf.set_value("graphics", "render_scale", render_scale)
	cf.set_value("graphics", "fullscreen", fullscreen)
	cf.set_value("graphics", "vsync", vsync)
	cf.set_value("graphics", "max_fps", max_fps)
	cf.set_value("graphics", "fov", fov)
	cf.set_value("graphics", "show_fps", show_fps)
	cf.set_value("controls", "sens", sens)
	cf.set_value("controls", "invert_y", invert_y)
	cf.set_value("controls", "touch_size", touch_size)
	cf.set_value("audio", "volume", volume)
	cf.set_value("audio", "music", music_vol)
	cf.set_value("audio", "sfx", sfx_vol)
	cf.set_value("access", "text_size", text_size)
	cf.set_value("access", "text_bg", text_bg)
	cf.set_value("access", "shake", shake)
	cf.set_value("access", "flashes", flashes)
	cf.set_value("access", "crosshair", crosshair)
	cf.save(PATH)


## Music and SFX get their own buses (made here, so no bus layout file is needed).
static func bus(name: String) -> int:
	var i := AudioServer.get_bus_index(name)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, "Master")
	return i


static func _set_vol(i: int, v: float) -> void:
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)


static func apply_audio() -> void:
	_set_vol(0, volume)
	_set_vol(bus("Music"), music_vol)
	_set_vol(bus("SFX"), sfx_vol)


static func touch_scale() -> float:
	return [0.82, 1.0, 1.18][touch_size]


## Camera shake multiplier for everything that shakes the view or the HUD.
static func shake_mult() -> float:
	return [0.0, 0.45, 1.0][shake]


## Full-screen flash multiplier (Obsidian Burst, hits, memory whites).
static func flash_mult() -> float:
	return 1.0 if flashes else 0.35


static func crosshair_scale() -> float:
	return [0.75, 1.0, 1.35][crosshair]


## Dialogue / subtitle font size for a base size.
static func text_px(base: int) -> int:
	return int(round(base * [0.9, 1.0, 1.25][text_size]))


## Pushes the current options into the running game.
static func apply(tree: SceneTree) -> void:
	apply_audio()
	var root := tree.root
	root.msaa_3d = Viewport.MSAA_2X if quality >= 2 else Viewport.MSAA_DISABLED
	root.scaling_3d_scale = minf(render_scale, 0.75 if quality == 0 else 1.0)
	Engine.max_fps = max_fps
	for n in root.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if not l.has_meta("authored_shadow"):
			l.set_meta("authored_shadow", l.shadow_enabled)
		var authored: bool = l.get_meta("authored_shadow")
		if l is DirectionalLight3D:
			l.shadow_enabled = authored and quality >= 1
		else:
			l.shadow_enabled = authored and quality >= 2
	Look.set_outlines(quality >= 1)
	# Grass and spores scale with quality (Low 15%, Medium 55%, High 100%).
	# Low keeps a sparse 15%: grass is pulled for fiber, so some must show.
	var dens: float = [0.15, 0.55, 1.0][quality]
	for n in tree.get_nodes_in_group("scaled_mm"):
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		mm.visible_instance_count = int(mm.instance_count * dens)
	for n in tree.get_nodes_in_group("scaled_particles"):
		var cp := n as CPUParticles3D
		cp.visible = quality >= 1
	for n in root.find_children("*", "WorldEnvironment", true, false):
		var we := n as WorldEnvironment
		if we.environment:
			we.environment.glow_enabled = quality >= 1
	for n in tree.get_nodes_in_group("settings_listeners"):
		if n.has_method("apply_settings"):
			n.call("apply_settings")
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		if not OS.has_feature("web"):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen
					else DisplayServer.WINDOW_MODE_WINDOWED)
