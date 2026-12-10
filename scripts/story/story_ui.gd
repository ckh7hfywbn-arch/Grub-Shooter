class_name StoryUI
extends CanvasLayer
## Everything the story needs on screen: dialogue box, "press E" prompt,
## objective tracker, title cards, letterbox bars and fades.

const K := preload("res://scripts/ui/ui_kit.gd")

var auto_advance := false   # used by the automatic tests
var auto_read := 0.0        # movie capture: type lines out and hold them as a reader would
static var speaking := ""   # who has a line on screen right now (characters gesture)
var skipping := false
var skippable := false
var touch_mode := false
var _bark: RichTextLabel
var _note: Control
var _note_done := false
var _note_ready_at := 0
var _bark_id := 0
var _skip_label: Label
var _deco: Control
var _obj_flash := 0.0
var _prompt_key := ""
var _prompt_label := ""
var _prompt_a := 0.0
var _prompt_r := Rect2()
var _prompt_at := Vector3.INF      # the thing the prompt belongs to (world space)
var _prompt_pos := Vector2(-1, -1) # where the chip sits on screen (eased)
var _prompt_anchor := Vector2(-1, -1)
var _obj_age := 99.0               # seconds since the objective last changed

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
var _white: ColorRect
var skip_all := false
var _skip_armed := 0.0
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
	"GRABBER": Color(1.0, 0.55, 0.2),
	"RADIO": Color(0.75, 0.75, 0.7),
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

	# Everything drawn in the HUD style sits on this layer, behind the text
	_deco = Control.new()
	_deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deco.draw.connect(_draw_deco)
	add_child(_deco)

	# Dialogue box
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 200
	_panel.offset_right = -200
	_panel.offset_top = -200
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN   # big subtitles grow upward
	_panel.offset_bottom = -40
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = 140
	sb.content_margin_right = 44
	sb.content_margin_top = 46
	sb.content_margin_bottom = 18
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
	_speaker.visible = false   # drawn as a tab instead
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
	_more.visible = false      # drawn as a chevron instead

	# Barks: subtitles that don't stop the game (Ryder coaching you, etc.)
	_bark = RichTextLabel.new()
	_bark.bbcode_enabled = true
	_bark.fit_content = true
	_bark.scroll_active = false
	_bark.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bark.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bark.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bark.offset_left = -460
	_bark.offset_right = 460
	_bark.offset_bottom = -150
	_bark.offset_top = -220
	_bark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bark.add_theme_font_override("normal_font", K.body())
	_bark.add_theme_font_size_override("normal_font_size", 30 if touch_mode else 24)
	_bark.add_theme_color_override("default_color", K.WHITE)
	_bark.add_theme_color_override("font_outline_color", K.INK)
	_bark.add_theme_constant_override("outline_size", 10)
	_bark.modulate.a = 0.0
	add_child(_bark)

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
	_prompt.modulate.a = 0.0   # drawn as a keycap chip instead
	add_child(_prompt)

	# Objective tracker (top right)
	_obj_box = PanelContainer.new()
	_obj_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_obj_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_obj_box.offset_top = 58
	_obj_box.offset_right = -30
	var ob := StyleBoxEmpty.new()
	ob.content_margin_left = 46
	ob.content_margin_right = 26
	ob.content_margin_top = 22
	ob.content_margin_bottom = 8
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
	tag.visible = false
	ov.add_child(tag)
	_obj_text = Label.new()
	_obj_text.add_theme_font_override("font", K.display())
	_obj_text.add_theme_font_size_override("font_size", 22)
	_obj_text.add_theme_color_override("font_color", K.WHITE)
	_obj_text.add_theme_color_override("font_outline_color", K.INK)
	_obj_text.add_theme_constant_override("outline_size", 5)
	ov.add_child(_obj_text)

	_white = _rect(Color(1, 1, 1))
	_white.modulate.a = 0.0
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	_skip_label.modulate.a = 0.0   # drawn as a keycap chip; the label keeps the hit area
	add_child(_skip_label)
	if touch_mode:
		# phones: a big skip button on the left, away from the pause button,
		# and a dialogue box sized for a small screen
		_skip_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_skip_label.grow_horizontal = Control.GROW_DIRECTION_END
		_skip_label.offset_left = 22
		_skip_label.offset_top = 12
		_skip_label.add_theme_font_override("font", K.display())
		_skip_label.add_theme_font_size_override("font_size", 30)
		_skip_label.add_theme_color_override("font_outline_color", K.INK)
		_skip_label.add_theme_constant_override("outline_size", 8)
		_panel.offset_left = 70
		_panel.offset_right = -70
		_panel.offset_top = -176
		_panel.offset_bottom = -10
		(_panel.get_theme_stylebox("panel") as StyleBoxEmpty).content_margin_left = 128
		_text.add_theme_font_size_override("font_size", 32)
		_more.add_theme_font_size_override("font_size", 20)

	# Fade sits on top of everything
	_fade = _rect(Color.BLACK)
	_fade.modulate.a = 0.0
	# title cards must draw over the black fade, or they never show
	move_child(_card, -1)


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
	var h := vp.y * (0.05 if touch_mode else 0.11) * _bars
	_bar_top.position = Vector2.ZERO
	_bar_top.size = Vector2(vp.x, h)
	_bar_bot.position = Vector2(0, vp.y - h)
	_bar_bot.size = Vector2(vp.x, h)
	_fade.position = Vector2.ZERO
	_fade.size = vp
	_obj_flash = maxf(_obj_flash - dt * 1.2, 0.0)
	_obj_age += dt
	# the objective steps back once you've read it; a new one comes forward
	var oa := 1.0 if _obj_age < 6.0 else 0.6
	_obj_box.modulate.a = move_toward(_obj_box.modulate.a, oa, dt * 1.5)
	_apply_text_settings()
	# a subtitle never sits under an open dialogue box: it lifts above it
	var top := _panel.size.y + (10.0 if touch_mode else 40.0) + 24.0
	_bark.offset_bottom = -maxf(150.0, top) if _panel.visible else -150.0
	if _skip_armed > 0.0:
		_skip_armed -= dt
		if _skip_armed <= 0.0 and skippable:
			_skip_label.text = ("SKIP  >>" if touch_mode else "TAB  skip")
	_prompt_a = move_toward(_prompt_a, 1.0 if _prompt.visible else 0.0, dt * 8.0)
	_deco.queue_redraw()


func _input(e: InputEvent) -> void:
	if _note and _note.visible:
		var close := false
		if e is InputEventKey and e.pressed and not e.echo:
			close = e.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]
		elif (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			close = true
		if close and Time.get_ticks_msec() > _note_ready_at:
			_note_done = true
		get_viewport().set_input_as_handled()
		return
	if skippable and e is InputEventScreenTouch and e.pressed \
			and _skip_label.get_global_rect().grow(24).has_point((e as InputEventScreenTouch).position):
		request_skip()
		get_viewport().set_input_as_handled()
		return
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
	speaking = speaker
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
		if _advance or (auto_advance and auto_read <= 0.0):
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
		if auto_advance and waited > maxf(0.25, auto_read + total * 0.035 * signf(auto_read)):
			break
	_waiting = false
	_advance = false
	_panel.visible = false
	speaking = ""


## Each line is [speaker, text].
func say_lines(lines: Array) -> void:
	for l in lines:
		await say(l[0], l[1])


func set_fade(alpha: float) -> void:
	_fade.modulate.a = alpha


func set_skippable(on: bool) -> void:
	skippable = on
	_skip_label.visible = on
	_skip_armed = 0.0
	_skip_label.text = ("SKIP  >>" if touch_mode else "TAB  skip")
	if not on:
		skip_all = false


## First press skips the current scene; pressing again right away skips them all.
func request_skip() -> void:
	if not skippable:
		return
	if _skip_armed > 0.0:
		skip_all = true
	skipping = true
	_skip_armed = 2.5
	_skip_label.text = ("TAP AGAIN: SKIP ALL" if touch_mode else "AGAIN  skip all")
	_panel.visible = false


## A soft white flash (the memories): fade the white overlay to `alpha`.
func white(alpha: float, secs: float) -> void:
	# partial flashes (hits) follow the Flashes setting; a full white is a scene cover
	if alpha < 1.0:
		alpha *= GameSettings.flash_mult()
	if skipping or secs <= 0.0:
		_white.modulate.a = 0.0 if skipping else alpha
		return
	var tw := create_tween()
	tw.tween_property(_white, "modulate:a", alpha, secs).set_trans(Tween.TRANS_SINE)
	await tw.finished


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
	# Only flash when the goal itself changes, not when a timer or distance ticks
	if text != "" and text.split("  ·")[0] != _obj_text.text.split("  ·")[0]:
		_obj_flash = 1.0
		_obj_age = 0.0
		_obj_box.modulate.a = 1.0
		MenuScreen.ui("tab")
	_obj_box.visible = text != ""
	_obj_text.text = text


## `at` (optional): the thing being used, in world space. The prompt then
## hangs next to it with a small marker instead of sitting mid-screen.
func show_prompt(text: String, at: Vector3 = Vector3.INF) -> void:
	if text != "" and _prompt.text == "":
		_prompt_pos = Vector2(-1, -1)
	_prompt.text = text
	_prompt.visible = text != ""
	_prompt_at = at
	if text == "":
		return
	var parts := text.split("   ", false, 1)
	_prompt_key = parts[0] if parts.size() > 1 else ""
	_prompt_label = parts[parts.size() - 1]
	if touch_mode and _prompt_key == "E":
		_prompt_key = "TAP"


func prompt_rect() -> Rect2:
	return _prompt_r.grow(30.0)


# ------------------------------------------------------------------ drawn parts

func _draw_deco() -> void:
	var vp := _deco.get_viewport_rect().size
	# Subtitles sit on a soft scrim so they read over any scene
	if _bark.modulate.a > 0.01 and _bark.text != "":
		var br := Rect2(_bark.position, _bark.size)
		var tw := minf(br.size.x, _bark.get_content_width() + 120.0) if _bark.get_content_width() > 0 else br.size.x
		K.scrim(_deco, Rect2(Vector2(br.get_center().x - tw * 0.5, br.position.y - 6), Vector2(tw, br.size.y + 12)), _bark.modulate.a * GameSettings.text_bg / 0.95)
	# Skip hint: a keycap chip (TAB) on PC, a tappable chip on phones
	if _skip_label.visible:
		var armed := _skip_armed > 0.0
		var what := "SKIP ALL" if armed else "SKIP"
		var sr := _skip_label.get_global_rect()
		if touch_mode:
			var label := ("TAP AGAIN: SKIP ALL" if armed else "SKIP  >>")
			var w := K.text_w(K.display(), label, K.FS_H3 + 4) + 40.0
			var r := Rect2(sr.position, Vector2(w, 46))
			K.plate(_deco, K.skew_rect(r, 10.0), Color(K.INK, 0.8), Color(K.INK, 0.8), K.AMBER if armed else K.STEEL_HI, 3.0, 2.0)
			K.text(_deco, K.display(), r.get_center() + Vector2(0, 9), label, K.FS_H3 + 4, K.TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER, 0)
		else:
			var tw2 := K.text_w(K.display(), what, K.FS_H3)
			var right := vp.x - 24.0
			var y := 14.0
			K.text(_deco, K.display(), Vector2(right, y + 23), what, K.FS_H3, K.AMBER_HI if armed else K.TEXT_HI, HORIZONTAL_ALIGNMENT_RIGHT, -1)
			K.keycap(_deco, Vector2(right - tw2 - 12.0 - K.keycap_w("TAB", 30.0), y + 1), "TAB", 30.0, K.AMBER if armed else K.STEEL_HI)
	if _panel.visible:
		_draw_dialogue()
	if _obj_box.visible:
		_draw_objective()
	if _prompt_a > 0.01:
		_draw_prompt(vp)


## Dialogue: a comm-channel box. The speaker's portrait sits in a lit bay on
## the left (Guppy is drawn; people get their initial on their color), the
## name runs along the top, signal bars move while the line types out.
func _draw_dialogue() -> void:
	var r := Rect2(_panel.position, _panel.size)
	var col: Color = SPEAKER_COLORS.get(_speaker.text, K.VIOLET)
	var bg := GameSettings.text_bg
	var shape := K.cut_rect(r, [18, 4, 18, 4])
	K.plate(_deco, shape, Color(K.MIDNIGHT_HI, bg), Color(K.MIDNIGHT, minf(bg + 0.02, 1.0)), col.darkened(0.25), 4.0, 2.5)
	K.grain(_deco, r.grow(-6), 41, bg)
	# portrait bay
	var pr := 40.0 if touch_mode else 44.0
	var pc := Vector2(r.position.x + 22 + pr, r.position.y + r.size.y * 0.5)
	_deco.draw_colored_polygon(K.cut_rect(Rect2(r.position + Vector2(6, 6), Vector2(pr * 2 + 32, r.size.y - 12)), [12, 0, 0, 0]),
			Color(K.INK, 0.35 * bg))
	_deco.draw_circle(pc, pr + 5, K.INK)
	_deco.draw_circle(pc, pr + 2, col.darkened(0.15))
	_deco.draw_circle(pc, pr - 2, Color(0.04, 0.03, 0.08))
	for k in 3:
		_deco.draw_circle(pc, pr * (0.9 - k * 0.22), Color(col, 0.07))
	if _speaker.text == "GUPPY":
		K.guppy(_deco, pc + Vector2(-2, 2), pr / 40.0, _t, 1.0)
	else:
		var ini := _speaker.text.left(1)
		K.text(_deco, K.display(), pc + Vector2(0, pr * 0.42), ini, int(pr * 1.2), col.lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER, -1)
	_deco.draw_arc(pc, pr - 6, -2.5, -1.6, 8, Color(1, 1, 1, 0.3), 2.0, true)
	# name + channel rule
	var nx := r.position.x + pr * 2 + 52
	var fs := 26 if not touch_mode else 30
	K.text(_deco, K.display(), Vector2(nx, r.position.y + 34), _speaker.text, fs, col.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, -1)
	var rx := nx + K.text_w(K.display(), _speaker.text, fs) + 14
	K.rule(_deco, Vector2(rx, r.position.y + 25), Vector2(r.end.x - 70, r.position.y + 25), col.darkened(0.35), 0.0, 0.8)
	# signal bars: live while typing, steady when waiting
	for b in 4:
		var hgt := 4.0 + b * 3.0
		var on := _typing and (0.5 + 0.5 * sin(_t * 14.0 + b * 1.3)) > 0.35
		var br := Rect2(Vector2(r.end.x - 56 + b * 7, r.position.y + 30 - hgt), Vector2(4, hgt))
		_deco.draw_rect(br.grow(1), K.INK)
		_deco.draw_rect(br, col if (on or not _typing) else col.darkened(0.6))
	if _waiting:
		var cx := r.end.x - 36.0
		var cy := r.end.y - 22.0 + sin(_t * 7.0) * 3.0
		_deco.draw_colored_polygon(PackedVector2Array([Vector2(cx - 10, cy - 6), Vector2(cx + 10, cy - 6), Vector2(cx, cy + 6)]), K.INK)
		_deco.draw_colored_polygon(PackedVector2Array([Vector2(cx - 7, cy - 4), Vector2(cx + 7, cy - 4), Vector2(cx, cy + 4)]), col.lightened(0.3))
		K.text(_deco, K.body(), Vector2(cx - 18, cy + 5), "TAP" if touch_mode else "E / CLICK", K.FS_CAPTION, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, 3)


## Objective: no heavy plate. A scrim that fades in from the right edge, a
## marker, the goal in display type. New goals flash and sweep; after a few
## seconds it steps back (see _process).
func _draw_objective() -> void:
	var r := Rect2(_obj_box.position, _obj_box.size)
	var a := _obj_box.modulate.a
	var fl := _obj_flash
	var vpw := _deco.get_viewport_rect().size.x
	var sr := Rect2(Vector2(r.position.x - 60, r.position.y + 2), Vector2(vpw - r.position.x + 60, r.size.y - 4))
	var c0 := Color(K.PURPLE_DEEP, 0.0)
	var c1 := Color(K.PURPLE_DEEP, 0.7 * a)
	_deco.draw_polygon(PackedVector2Array([sr.position, Vector2(sr.position.x + 90, sr.position.y),
			Vector2(sr.position.x + 90, sr.end.y), Vector2(sr.position.x, sr.end.y)]), PackedColorArray([c0, c1, c1, c0]))
	_deco.draw_rect(Rect2(Vector2(sr.position.x + 90, sr.position.y), Vector2(sr.size.x - 90, sr.size.y)), c1)
	# accent rule on the right edge, brighter on a new goal
	var acc := K.AMBER.lerp(K.WHITE, fl)
	_deco.draw_rect(Rect2(Vector2(vpw - 6, sr.position.y), Vector2(3, sr.size.y)), Color(acc, a))
	if fl > 0.0:
		var sx := lerpf(sr.end.x, sr.position.x, 1.0 - fl)
		_deco.draw_rect(Rect2(Vector2(sx, sr.position.y), Vector2(60, sr.size.y)), Color(K.AMBER_HI, 0.25 * fl))
	var ic := r.position + Vector2(26, r.size.y * 0.5 + 6)
	K.icon(_deco, "objective", ic, 20 + 6 * fl, K.AMBER.lerp(K.WHITE, fl), a)
	var tag := "NEW OBJECTIVE" if fl > 0.2 else "OBJECTIVE"
	K.text(_deco, K.body(), r.position + Vector2(46, 18), tag, K.FS_MICRO, Color(K.AMBER_HI, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 3, a)


## Use prompt: [E] Change outfit. When the prompt knows what it belongs to,
## a marker sits on the thing and the chip hangs beside it on a leader line.
func _draw_prompt(vp: Vector2) -> void:
	var a := _prompt_a
	var fs := 24
	var lw := K.text_w(K.display(), _prompt_label.to_upper(), fs)
	var kw := maxf(36.0, K.text_w(K.display(), _prompt_key, 20) + 20.0) if _prompt_key != "" else 0.0
	var w := lw + kw + 46.0
	var want := Vector2(vp.x * 0.5 - w * 0.5, vp.y * 0.64 - 22)
	var anchor := Vector2(-1, -1)
	var cam := _deco.get_viewport().get_camera_3d()
	if _prompt_at != Vector3.INF and cam:
		var wp := _prompt_at + Vector3(0, 0.5, 0)
		if not cam.is_position_behind(wp):
			var sp := cam.unproject_position(wp)
			if Rect2(vp * 0.08, vp * 0.84).has_point(sp):
				anchor = sp
				# the chip sits beside the thing, never over the crosshair
				var side := 1.0 if sp.x >= vp.x * 0.5 - 40.0 else -1.0
				var cx := sp.x + 30.0 if side > 0.0 else sp.x - 30.0 - w
				want = Vector2(clampf(cx, 16.0, vp.x - w - 16.0), clampf(sp.y - 64.0, vp.y * 0.14, vp.y * 0.74))
				var cross := Rect2(vp * 0.5 - Vector2(70, 50), Vector2(140, 100))
				if Rect2(want, Vector2(w, 44)).intersects(cross):
					want.y = cross.end.y + 12.0
	if _prompt_pos.x < 0.0:
		_prompt_pos = want
	else:
		_prompt_pos = _prompt_pos.lerp(want, 0.22)
	if anchor.x >= 0.0:
		_prompt_anchor = anchor if _prompt_anchor.x < 0.0 else _prompt_anchor.lerp(anchor, 0.35)
	else:
		_prompt_anchor = Vector2(-1, -1)
	var r := Rect2(_prompt_pos + Vector2(0, (1.0 - a) * 10.0), Vector2(w, 44))
	_prompt_r = r
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	if _prompt_anchor.x >= 0.0:
		var m := _prompt_anchor
		var to := Vector2(r.position.x if m.x < r.position.x else r.end.x, r.get_center().y)
		_deco.draw_line(m, to, Color(K.INK, 0.7 * a), 4.0, true)
		_deco.draw_line(m, to, Color(K.AMBER, 0.8 * a), 1.6, true)
		_deco.draw_arc(m, 10.0 + 5.0 * pulse, 0, TAU, 24, Color(K.AMBER, 0.45 * a * (1.0 - pulse)), 2.0, true)
		K.inked(_deco, PackedVector2Array([m + Vector2(0, -7), m + Vector2(6, 0), m + Vector2(0, 7), m + Vector2(-6, 0)]),
				K.AMBER_HI, 2.0, a)
	K.plate(_deco, K.skew_rect(r, 10.0), Color(K.INK, 0.78), Color(K.INK, 0.78), K.AMBER.darkened(0.3).lerp(K.AMBER, pulse), 3.0, 2.0, a)
	var x := r.position.x + 18.0
	if _prompt_key != "":
		var kr := Rect2(Vector2(x, r.position.y + 6), Vector2(kw, 32))
		K.plate(_deco, K.cut_rect(kr, [5, 5, 5, 5]), K.AMBER, K.AMBER.darkened(0.35), K.INK, 2.5, 0.0, a)
		K.text(_deco, K.display(), kr.get_center() + Vector2(0, 7), _prompt_key, 20, K.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, a)
		x += kw + 12.0
	K.text(_deco, K.display(), Vector2(x, r.position.y + 31), _prompt_label.to_upper(), fs, K.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, a)


## Dialogue / subtitle size and backing follow the accessibility settings.
func _apply_text_settings() -> void:
	var fs := GameSettings.text_px(32 if touch_mode else 24)
	if _text.get_theme_font_size("font_size") != fs:
		_text.add_theme_font_size_override("font_size", fs)
	var bs := GameSettings.text_px(30 if touch_mode else 24)
	if _bark.get_theme_font_size("normal_font_size") != bs:
		_bark.add_theme_font_size_override("normal_font_size", bs)


## A line of speech shown as a subtitle while you keep playing.
func bark(speaker: String, text: String, secs: float = 0.0) -> void:
	if skipping:
		return
	_bark_id += 1
	var id := _bark_id
	var col: Color = SPEAKER_COLORS.get(speaker, K.WHITE)
	_bark.text = "[center][color=#%s]%s[/color]   %s[/center]" % [col.to_html(false), speaker, text]
	var tw := create_tween()
	tw.tween_property(_bark, "modulate:a", 1.0, 0.18)
	if secs <= 0.0:
		secs = 1.6 + text.length() * 0.055
	await get_tree().create_timer(secs).timeout
	if id == _bark_id:
		create_tween().tween_property(_bark, "modulate:a", 0.0, 0.35)


## A paper document on screen (a found note). Waits until it's closed.
func show_note(title: String, body: String, stamp: String = "") -> void:
	if skipping:
		return
	if _note:
		_note.queue_free()
	_note = Control.new()
	_note.set_anchors_preset(Control.PRESET_FULL_RECT)
	_note.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_note)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_note.add_child(dim)
	var paper := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.88, 0.74)
	sb.border_color = Color(0.55, 0.44, 0.3)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(4)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 18
	sb.content_margin_left = 44
	sb.content_margin_right = 44
	sb.content_margin_top = 34
	sb.content_margin_bottom = 30
	paper.add_theme_stylebox_override("panel", sb)
	paper.custom_minimum_size = Vector2(620 if not touch_mode else 760, 0)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(center)
	center.add_child(paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	paper.add_child(col)
	var t := Label.new()
	t.text = title
	t.add_theme_font_override("font", K.display())
	t.add_theme_font_size_override("font_size", 34 if touch_mode else 30)
	t.add_theme_color_override("font_color", Color(0.18, 0.12, 0.08))
	col.add_child(t)
	var line := ColorRect.new()
	line.color = Color(0.45, 0.33, 0.2)
	line.custom_minimum_size = Vector2(0, 3)
	col.add_child(line)
	var b := RichTextLabel.new()
	b.bbcode_enabled = true
	b.fit_content = true
	b.scroll_active = false
	b.text = body
	b.add_theme_font_override("normal_font", K.body())
	b.add_theme_font_size_override("normal_font_size", 25 if touch_mode else 21)
	b.add_theme_color_override("default_color", Color(0.2, 0.14, 0.1))
	col.add_child(b)
	var hint := Label.new()
	hint.text = "Tap to close" if touch_mode else "E / Click to close"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_override("font", K.body())
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.45, 0.35, 0.25))
	col.add_child(hint)
	if stamp != "":
		var st := Label.new()
		st.text = stamp
		st.add_theme_font_override("font", K.display())
		st.add_theme_font_size_override("font_size", 46)
		st.add_theme_color_override("font_color", Color(0.75, 0.12, 0.1, 0.75))
		st.add_theme_color_override("font_outline_color", Color(0.75, 0.12, 0.1, 0.35))
		st.add_theme_constant_override("outline_size", 3)
		st.rotation = 0.28
		st.set_anchors_preset(Control.PRESET_CENTER)
		st.position = Vector2(130 if not touch_mode else 190, -170)
		_note.add_child(st)
	_note.modulate.a = 0.0
	create_tween().tween_property(_note, "modulate:a", 1.0, 0.25)
	_note_done = false
	_note_ready_at = Time.get_ticks_msec() + 700
	while not _note_done and not skipping:
		if auto_advance and Time.get_ticks_msec() > _note_ready_at + int(auto_read * 2500.0):
			break
		await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(_note, "modulate:a", 0.0, 0.2)
	await tw.finished
	_note.queue_free()
	_note = null


func clear_bark() -> void:
	_bark_id += 1
	_bark.modulate.a = 0.0


func dialogue_open() -> bool:
	return _panel.visible
