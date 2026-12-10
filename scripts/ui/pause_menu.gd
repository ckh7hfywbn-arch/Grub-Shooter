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


func _fill_main() -> void:
	set_title("PAUSED")
	add_button("RESUME", close, K.role("primary"))
	add_button("SETTINGS", func(): show_page("settings"), K.role("secondary"))
	add_button("CONTROLS", func(): show_page("controls"), K.role("secondary"))
	var restart := add_button("RESTART STORY", func(): pass, K.role("warning"), "Starts over from the opening")
	restart.pressed.connect(func():
		# Two presses so nobody wipes their progress by accident
		if restart.text != "PRESS AGAIN TO RESTART":
			restart.text = "PRESS AGAIN TO RESTART"
			restart.accent = K.DANGER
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
