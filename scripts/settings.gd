class_name GameSettings
extends RefCounted
## Player options saved between runs: graphics quality, mouse speed, fullscreen.
## Quality 0 = Low, 1 = Medium (default, made for older cards), 2 = High.

const PATH := "user://settings.cfg"

static var quality := 1
static var sens := 1.0
static var fullscreen := false
static var show_fps := false
static var volume := 0.8
static var touch_size := 1   # 0 small, 1 normal, 2 large


static func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	quality = clampi(int(cf.get_value("graphics", "quality", 1)), 0, 2)
	fullscreen = bool(cf.get_value("graphics", "fullscreen", false))
	show_fps = bool(cf.get_value("graphics", "show_fps", false))
	sens = clampf(float(cf.get_value("controls", "sens", 1.0)), 0.2, 3.0)
	volume = clampf(float(cf.get_value("audio", "volume", 0.8)), 0.0, 1.0)
	touch_size = clampi(int(cf.get_value("controls", "touch_size", 1)), 0, 2)


static func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("graphics", "quality", quality)
	cf.set_value("graphics", "fullscreen", fullscreen)
	cf.set_value("graphics", "show_fps", show_fps)
	cf.set_value("controls", "sens", sens)
	cf.set_value("controls", "touch_size", touch_size)
	cf.set_value("audio", "volume", volume)
	cf.save(PATH)


static func apply_audio() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)


static func touch_scale() -> float:
	return [0.82, 1.0, 1.18][touch_size]


## Pushes the current options into the running game.
static func apply(tree: SceneTree) -> void:
	apply_audio()
	var root := tree.root
	root.msaa_3d = Viewport.MSAA_2X if quality >= 2 else Viewport.MSAA_DISABLED
	root.scaling_3d_scale = 0.75 if quality == 0 else 1.0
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
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen
				else DisplayServer.WINDOW_MODE_WINDOWED)
