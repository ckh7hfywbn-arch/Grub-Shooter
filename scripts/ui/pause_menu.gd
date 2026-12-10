class_name PauseMenu
extends MenuScreen
## Esc menu: resume, settings, controls, restart story, back to title, quit.
## F3 toggles the FPS counter any time. On phones a small pause button
## (top-right) opens it.

var blocked := false   # true while the title screen owns the screen
var _fps: Label
var _pause_btn: Control


func _ready() -> void:
	layer = 60
	super._ready()
	pages = {
		"main": _fill_main,
		"settings": fill_settings,
		"controls": fill_controls,
	}
	_fps = Label.new()
	_fps.add_theme_font_override("font", K.body())
	_fps.add_theme_font_size_override("font_size", 18)
	_fps.add_theme_color_override("font_color", K.CYAN)
	_fps.add_theme_color_override("font_outline_color", K.INK)
	_fps.add_theme_constant_override("outline_size", 5)
	_fps.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_fps.offset_left = -130
	_fps.offset_top = 10
	_fps.offset_right = -14
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_fps)
	# Touch pause button
	_pause_btn = PauseChip.new()
	_pause_btn.menu = self
	add_child(_pause_btn)


const PLACES := {"home": "RYDER'S CABIN", "lab": "THE LAB", "woods": "THE WOODS"}


func _place_name() -> String:
	if main and main.story:
		return PLACES.get(str(main.story.place), "THE WOODS")
	return ""


func _fill_main() -> void:
	set_style("rail")
	set_title("PAUSED", _place_name())
	var r := add_button("RESUME", close, K.role("primary"))
	r.sound = "close"
	add_button("SETTINGS", func(): show_page("settings"), K.role("secondary"), "Graphics, audio, controls, accessibility")
	add_button("CONTROLS", func(): show_page("controls"), K.role("secondary"))
	var restart := add_button("RESTART STORY", func(): pass, K.role("warning"), "Starts over from the opening")
	restart.pressed.connect(func():
		# Two presses so nobody wipes their progress by accident
		if restart.text != "PRESS AGAIN TO RESTART":
			restart.text = "PRESS AGAIN TO RESTART"
			restart.accent = K.DANGER
			ui("error")
			return
		Story.erase_save_file()
		main.skip_title_once = true
		get_tree().paused = false
		get_tree().reload_current_scene())
	add_button("TITLE SCREEN", func():
		get_tree().paused = false
		main.skip_title_once = false
		get_tree().reload_current_scene(), K.role("secondary"))
	# Quitting from a browser tab just freezes the page, so only desktop gets it
	if not OS.has_feature("web") and OS.get_name() not in ["iOS", "Android"]:
		add_button("QUIT GAME", func(): get_tree().quit(), K.role("danger"))


## FIELD STATUS: a read-out of where you stand, beside the pause rail.
func side_card_size() -> Vector2:
	if current_page() != "main" or main == null or main.story == null:
		return Vector2.ZERO
	return Vector2(310, 292)


func draw_side_card(c: Control) -> void:
	var st: Story = main.story
	var w := c.size.x
	K.stencil(c, Vector2(18, 24), "FIELD STATUS", K.ELECTRIC_HI)
	K.lamp(c, Vector2(w - 22, 19), 4.0, K.TEAL, true, 0.5 + 0.5 * sin(_t * 2.0))
	K.rule(c, Vector2(18, 34), Vector2(w - 18, 34), K.ELECTRIC.darkened(0.2))
	# objective
	var obj: String = st.ui._obj_text.text if st.ui and st.ui._obj_text else ""
	K.icon(c, "objective", Vector2(28, 58), 18, K.AMBER)
	K.text(c, K.body(), Vector2(44, 53), "OBJECTIVE", K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
	var lines := _wrap(obj if obj != "" else "Nothing pressing. Explore, or check the lab computer.", w - 62, K.FS_SMALL)
	for i in mini(lines.size(), 2):
		K.text(c, K.body(), Vector2(44, 74 + i * 18), lines[i], K.FS_SMALL, K.TEXT_HI if obj != "" else K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
	# health
	var hp: float = clampf(main.player.health / 100.0, 0.0, 1.0) if main.player else 1.0
	K.icon(c, "health", Vector2(28, 132), 18, K.TEAL)
	K.text(c, K.body(), Vector2(44, 127), "HEALTH", K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
	var hr := Rect2(Vector2(44, 136), Vector2(w - 120, 12))
	K.cell(c, hr, 4.0, K.TEAL if hp > 0.3 else K.DANGER, hp)
	K.text(c, K.display(), Vector2(w - 18, 149), str(int(round(hp * 100.0))), K.FS_H3, K.TEXT_HI, HORIZONTAL_ALIGNMENT_RIGHT, -1)
	# Guppy
	var g: Dictionary = st.grubs.get("guppy", {})
	var gr := Rect2(Vector2(14, 164), Vector2(w - 28, 60))
	c.draw_rect(gr, Color(K.INK, 0.45))
	K.guppy(c, gr.position + Vector2(36, 32), 0.58, _t, 0.8)
	K.text(c, K.display(), gr.position + Vector2(74, 24), GrubData.display_name(g).to_upper(), K.FS_H3, K.VIOLET_HOT, HORIZONTAL_ALIGNMENT_LEFT, -1)
	var bond := float(g.get("bond", 44.0)) / 100.0
	K.cell(c, Rect2(gr.position + Vector2(74, 33), Vector2(gr.size.x - 88, 10)), 4.0, K.VIOLET, bond)
	K.text(c, K.body(), gr.position + Vector2(74, 56), "BOND %d%%   ·   %d BP" % [int(bond * 100.0), int(g.get("bp", 0))],
			K.FS_MICRO, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
	# pack + jobs
	var used := st.inventory.slots_used() if st.inventory else 0
	K.icon(c, "chest", Vector2(28, 248), 18, K.AMBER)
	K.text(c, K.body(), Vector2(44, 243), "PACK", K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
	K.text(c, K.display(), Vector2(44, 270), "%d / %d" % [used, Items.BAG_SLOTS], K.FS_H3, K.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, -1)
	var jobs := 0
	if st.missions:
		for m in st.missions.list:
			jobs += int(bool(m.get("done", false)))
	K.icon(c, "objective", Vector2(168, 248), 18, K.ELECTRIC_HI)
	K.text(c, K.body(), Vector2(184, 243), "JOBS DONE", K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
	K.text(c, K.display(), Vector2(184, 270), str(maxi(jobs, int(g.get("missions", 0)))), K.FS_H3, K.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, -1)


static func _wrap(s: String, w: float, fs: int) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in s.split(" "):
		var tryl := word if line == "" else line + " " + word
		if K.text_w(K.body(), tryl, fs) > w and line != "":
			out.append(line)
			line = word
		else:
			line = tryl
	if line != "":
		out.append(line)
	return out


func on_back_from_root() -> void:
	close()


func open() -> void:
	if is_open() or blocked:
		return
	open_menu("main")
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if main and main.player:
		main.player.release_inputs()


func close() -> void:
	if not is_open():
		return
	close_menu()
	get_tree().paused = false
	if main and main.pc_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F3:
			GameSettings.show_fps = not GameSettings.show_fps
			GameSettings.save()
			get_viewport().set_input_as_handled()
			return
		if e.keycode == KEY_ESCAPE and not is_open() and main and main.pc_mode and not blocked:
			open()
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(e)


func _process(dt: float) -> void:
	var cs := side_card_size()
	panel_offset = Vector2(-(cs.x + 24.0) * 0.5, 0) if cs != Vector2.ZERO else Vector2.ZERO
	super._process(dt)
	_fps.visible = GameSettings.show_fps
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	# the lab terminal has its own CLOSE in that corner
	var terminal_open: bool = main != null and main.story != null and main.story.computer != null \
			and (main.story.computer.is_open() or (main.story.pack_ui != null and main.story.pack_ui.is_open()))
	_pause_btn.visible = main != null and not main.pc_mode and not is_open() and not blocked and not terminal_open


class PauseChip extends Control:
	var menu: PauseMenu

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		set_anchors_preset(Control.PRESET_TOP_RIGHT)
		offset_left = -150
		offset_right = -96
		offset_top = 14
		offset_bottom = 62

	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
			menu.open()
			accept_event()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-4)
		K.plate(self, K.cut_rect(r, [6, 6, 6, 6]), Color(K.MIDNIGHT_HI, 0.8), Color(K.MIDNIGHT, 0.8), K.GUNMETAL, 3.0, 2.0)
		for x: float in [-6.0, 6.0]:
			draw_rect(Rect2(r.get_center() + Vector2(x - 3, -10), Vector2(6, 20)), K.WHITE)
