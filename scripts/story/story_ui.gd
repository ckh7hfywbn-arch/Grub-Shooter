class_name StoryUI
extends CanvasLayer
## Everything the story needs on screen: dialogue box, "press E" prompt,
## objective tracker, title cards, letterbox bars and fades.

const K := preload("res://scripts/ui/ui_kit.gd")

var auto_advance := false   # used by the automatic tests
var skipping := false
var skippable := false
var touch_mode := false
var _skip_label: Label

var _fade: ColorRect
var _bar_top: ColorRect
var _bar_bot: ColorRect
var _panel: PanelContainer
var _speaker: Label
var _text: Label
var _more: Label
var _prompt: Label
var _obj_box: PanelContainer
var _obj_text: Label
var _card: Label
var _typing := false
var _waiting := false
var _advance := false
var _bars := 0.0
var _bars_to := 0.0
var _t := 0.0

const SPEAKER_COLORS := {
	"RYDER": Color(0.35, 0.9, 0.75),
	"MOM": Color(1.0, 0.75, 0.55),
	"DAD": Color(0.7, 0.8, 1.0),
	"YOU": Color(0.88, 0.6, 1.0),
	"GUPPY": Color(0.72, 0.25, 1.0),
}


func _ready() -> void:
	layer = 45
	_build()


func _build() -> void:
	_bar_top = _rect(Color.BLACK)
	_bar_bot = _rect(Color.BLACK)

	_card = Label.new()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.add_theme_font_override("font", K.display())
	_card.add_theme_font_size_override("font_size", 54)
	_card.add_theme_color_override("font_color", K.WHITE)
	_card.add_theme_color_override("font_outline_color", K.INK)
	_card.add_theme_constant_override("outline_size", 8)
	_card.modulate.a = 0.0
	_card.offset_left = 120
	_card.offset_right = -120
	add_child(_card)

	# Dialogue box
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 160
	_panel.offset_right = -160
	_panel.offset_top = -190
	_panel.offset_bottom = -34
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(K.MIDNIGHT.r, K.MIDNIGHT.g, K.MIDNIGHT.b, 0.94)
	sb.border_color = K.VIOLET
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.visible = false
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	_speaker = Label.new()
	_speaker.add_theme_font_override("font", K.display())
	_speaker.add_theme_font_size_override("font_size", 28)
	box.add_child(_speaker)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(0, 70)
	_text.add_theme_font_override("font", K.body())
	_text.add_theme_font_size_override("font_size", 24)
	_text.add_theme_color_override("font_color", K.WHITE)
	box.add_child(_text)
	_more = Label.new()
	_more.text = "E / Click"
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.add_theme_font_override("font", K.body())
	_more.add_theme_font_size_override("font_size", 15)
	_more.add_theme_color_override("font_color", K.BRASS)
	box.add_child(_more)

	# Press E prompt
	_prompt = Label.new()
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = -250
	_prompt.offset_bottom = -210
	_prompt.offset_left = -300
	_prompt.offset_right = 300
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_override("font", K.display())
	_prompt.add_theme_font_size_override("font_size", 30)
	_prompt.add_theme_color_override("font_color", K.AMBER)
	_prompt.add_theme_color_override("font_outline_color", K.INK)
	_prompt.add_theme_constant_override("outline_size", 7)
	_prompt.visible = false
	add_child(_prompt)

	# Objective tracker (top right)
	_obj_box = PanelContainer.new()
	_obj_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_obj_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_obj_box.offset_top = 46
	_obj_box.offset_right = -22
	var ob := StyleBoxFlat.new()
	ob.bg_color = Color(K.MIDNIGHT.r, K.MIDNIGHT.g, K.MIDNIGHT.b, 0.82)
	ob.border_color = K.BRASS
	ob.border_width_left = 4
	ob.set_corner_radius_all(3)
	ob.set_content_margin_all(10)
	_obj_box.add_theme_stylebox_override("panel", ob)
	_obj_box.visible = false
	add_child(_obj_box)
	var ov := VBoxContainer.new()
	_obj_box.add_child(ov)
	var tag := Label.new()
	tag.text = "OBJECTIVE"
	tag.add_theme_font_override("font", K.body())
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", K.BRASS)
	ov.add_child(tag)
	_obj_text = Label.new()
	_obj_text.add_theme_font_override("font", K.display())
	_obj_text.add_theme_font_size_override("font_size", 22)
	_obj_text.add_theme_color_override("font_color", K.WHITE)
	ov.add_child(_obj_text)

	_skip_label = Label.new()
	_skip_label.text = "TAB  skip"
	_skip_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip_label.offset_top = 14
	_skip_label.offset_right = -24
	_skip_label.add_theme_font_override("font", K.body())
	_skip_label.add_theme_font_size_override("font_size", 18)
	_skip_label.add_theme_color_override("font_color", K.BRASS)
	_skip_label.visible = false
	add_child(_skip_label)

	# Fade sits on top of everything
	_fade = _rect(Color.BLACK)
	_fade.modulate.a = 0.0


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _process(dt: float) -> void:
	_t += dt
	var vp := get_viewport().get_visible_rect().size
	_bars = move_toward(_bars, _bars_to, dt * 2.0)
	var h := vp.y * 0.11 * _bars
	_bar_top.position = Vector2.ZERO
	_bar_top.size = Vector2(vp.x, h)
	_bar_bot.position = Vector2(0, vp.y - h)
	_bar_bot.size = Vector2(vp.x, h)
	_fade.position = Vector2.ZERO
	_fade.size = vp
	if _prompt.visible:
		_prompt.modulate.a = 0.75 + sin(_t * 5.0) * 0.25
	if _waiting:
		_more.modulate.a = 0.5 + sin(_t * 6.0) * 0.5


func _input(e: InputEvent) -> void:
	if not _panel.visible:
		return
	var go := false
	if e is InputEventKey and e.pressed and not e.echo:
		go = e.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		go = true
	elif e is InputEventScreenTouch and e.pressed:
		go = true
	if go:
		_advance = true
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ API

func say(speaker: String, text: String) -> void:
	if skipping:
		return
	_speaker.text = speaker
	_speaker.add_theme_color_override("font_color", SPEAKER_COLORS.get(speaker, K.WHITE))
	_text.text = text
	_text.visible_characters = 0
	_panel.visible = true
	_more.modulate.a = 0.0
	_advance = false
	_typing = true
	_waiting = false
	var total := text.length()
	var shown := 0.0
	while _typing:
		await get_tree().process_frame
		shown += get_process_delta_time() * 58.0
		if _advance or auto_advance:
			shown = total
			_advance = false
		_text.visible_characters = int(shown)
		if int(shown) >= total:
			_typing = false
	_text.visible_characters = -1
	_waiting = true
	_advance = false
	var waited := 0.0
	while not _advance:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if auto_advance and waited > 0.25:
			break
	_waiting = false
	_advance = false
	_panel.visible = false


## Each line is [speaker, text].
func say_lines(lines: Array) -> void:
	for l in lines:
		await say(l[0], l[1])


func set_fade(alpha: float) -> void:
	_fade.modulate.a = alpha


func set_skippable(on: bool) -> void:
	skippable = on
	_skip_label.visible = on


func fade_to(alpha: float, secs: float) -> void:
	if skipping or secs <= 0.0:
		_fade.modulate.a = alpha
		return
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", alpha, secs)
	await tw.finished


func title_card(text: String, secs: float = 3.0) -> void:
	if skipping:
		return
	_card.text = text
	var tw := create_tween()
	tw.tween_property(_card, "modulate:a", 1.0, 0.8)
	tw.tween_interval(secs)
	tw.tween_property(_card, "modulate:a", 0.0, 0.8)
	await tw.finished


func letterbox(on: bool) -> void:
	_bars_to = 1.0 if on else 0.0


func set_objective(text: String) -> void:
	_obj_box.visible = text != ""
	_obj_text.text = text


func show_prompt(text: String) -> void:
	if touch_mode and text.begins_with("E   "):
		text = "TAP  " + text.trim_prefix("E   ")
	_prompt.text = text
	_prompt.visible = text != ""


func prompt_rect() -> Rect2:
	return _prompt.get_global_rect().grow(36.0)


func dialogue_open() -> bool:
	return _panel.visible
