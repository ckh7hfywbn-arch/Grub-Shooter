class_name PauseMenu
extends CanvasLayer
## Esc menu for the PC version: resume, graphics quality, mouse speed,
## fullscreen, FPS counter, quit. F3 toggles the FPS counter any time.

const K := preload("res://scripts/ui/ui_kit.gd")

var main: Node
var _root: Control
var _fps: Label
var _quality_btns: Array[Button] = []
var _full_btn: Button
var _fps_btn: Button
var _sens_label: Label


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false
	_refresh()


func _build() -> void:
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

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.04, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = K.MIDNIGHT
	sb.border_color = K.VIOLET
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(420, 0)
	panel.add_child(box)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", K.display())
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", K.WHITE)
	box.add_child(title)

	box.add_child(_button("RESUME", close))

	box.add_child(_caption("GRAPHICS"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var names := ["LOW", "MEDIUM", "HIGH"]
	for i in 3:
		var b := _button(names[i], _set_quality.bind(i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		_quality_btns.append(b)

	box.add_child(_caption("MOUSE SPEED"))
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 12)
	box.add_child(srow)
	var slider := HSlider.new()
	slider.min_value = 0.2
	slider.max_value = 3.0
	slider.step = 0.05
	slider.value = GameSettings.sens
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0, 28)
	slider.value_changed.connect(_set_sens)
	srow.add_child(slider)
	_sens_label = _caption("")
	_sens_label.custom_minimum_size = Vector2(50, 0)
	srow.add_child(_sens_label)

	_full_btn = _button("FULLSCREEN", _toggle_full)
	box.add_child(_full_btn)
	_fps_btn = _button("FPS COUNTER", _toggle_fps)
	box.add_child(_fps_btn)
	var restart := _button("RESTART STORY", func(): pass)
	restart.pressed.connect(func():
		# Two presses so nobody wipes their progress by accident
		if restart.text != "PRESS AGAIN TO RESTART":
			restart.text = "PRESS AGAIN TO RESTART"
			return
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://story.json"))
		get_tree().paused = false
		get_tree().reload_current_scene())
	box.add_child(restart)
	# Quitting from a browser tab just freezes the page, so only desktop gets it
	if not OS.has_feature("web"):
		box.add_child(_button("QUIT GAME", func(): get_tree().quit()))

	var tip := _caption("WASD move   Mouse look   Click fire   Right click power   E use   H holster   G drop   Shift sprint   Space jump")
	tip.add_theme_font_size_override("font_size", 13)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(tip)


func _caption(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", K.body())
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", K.VIOLET_HOT)
	return l


func _style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(10)
	return s


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", K.display())
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", K.WHITE)
	b.add_theme_stylebox_override("normal", _style(K.MIDNIGHT_HI, K.BRASS))
	b.add_theme_stylebox_override("hover", _style(Color(0.3, 0.16, 0.5), K.VIOLET_HOT))
	b.add_theme_stylebox_override("pressed", _style(K.VIOLET, K.WHITE))
	b.pressed.connect(cb)
	return b


func _set_quality(q: int) -> void:
	GameSettings.quality = q
	GameSettings.apply(get_tree())
	GameSettings.save()
	_refresh()


func _set_sens(v: float) -> void:
	GameSettings.sens = v
	if main and main.player:
		main.player.sens_mult = v
	GameSettings.save()
	_refresh()


func _toggle_full() -> void:
	GameSettings.fullscreen = not GameSettings.fullscreen
	GameSettings.apply(get_tree())
	GameSettings.save()
	_refresh()


func _toggle_fps() -> void:
	GameSettings.show_fps = not GameSettings.show_fps
	GameSettings.save()
	_refresh()


func _refresh() -> void:
	for i in _quality_btns.size():
		var on := i == GameSettings.quality
		_quality_btns[i].add_theme_stylebox_override("normal",
				_style(K.VIOLET if on else K.MIDNIGHT_HI, K.WHITE if on else K.BRASS))
	_sens_label.text = "%.2f" % GameSettings.sens
	_full_btn.text = "FULLSCREEN: " + ("ON" if GameSettings.fullscreen else "OFF")
	_fps_btn.text = "FPS COUNTER: " + ("ON" if GameSettings.show_fps else "OFF")
	_fps.visible = GameSettings.show_fps


func is_open() -> bool:
	return _root.visible


func open() -> void:
	if _root.visible:
		return
	_root.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if main and main.player:
		main.player.release_inputs()


func close() -> void:
	if not _root.visible:
		return
	_root.visible = false
	get_tree().paused = false
	if main and main.pc_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE and main and main.pc_mode:
			if _root.visible:
				close()
			else:
				open()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_F3:
			_toggle_fps()


func _process(_dt: float) -> void:
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
