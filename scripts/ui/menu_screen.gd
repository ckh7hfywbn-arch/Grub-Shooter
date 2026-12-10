class_name MenuScreen
extends CanvasLayer
## Base for every menu (title, pause, settings, controls, credits).
## A stack of pages; each page is a riveted plate with a title tab and a
## column of PlateButtons / option rows. Esc or Back goes up a page.

const K := preload("res://scripts/ui/ui_kit.gd")

static var sfx: Node   # set by main so buttons can tick

var main: Node
var pages := {}            # name -> Callable that fills the page
var _stack: Array[String] = []
var _root: Control
var _bg: Control
var _panel: Control
var _list: VBoxContainer
var _title := ""
var _sub := ""
var _panel_in := 0.0
var _t := 0.0
var panel_offset := Vector2.ZERO   # title screen pushes the panel left
var dim_alpha := 0.72
var panel_top := -1.0   # >= 0 pins the panel's top edge


static func tick() -> void:
	if sfx and is_instance_valid(sfx):
		sfx.play("ui_tick", -6.0, 0.05)


## Interface sounds: hover, confirm, back, open, close, tab, error, reward.
## Hover is rate-limited so sweeping the mouse over a list doesn't rattle.
const UI_DB := {"hover": -14.0, "confirm": -7.0, "back": -8.0, "open": -6.0, "close": -7.0,
		"tab": -8.0, "error": -6.0, "reward": -4.0}
static var _last_hover := 0


static func ui(name: String) -> void:
	if not (sfx and is_instance_valid(sfx)):
		return
	if name == "hover":
		var now := Time.get_ticks_msec()
		if now - _last_hover < 45:
			return
		_last_hover = now
	sfx.play("ui_" + name, UI_DB.get(name, -8.0), 0.03)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_bg = Control.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.draw.connect(_draw_bg)
	_root.add_child(_bg)
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	_root.add_child(_panel)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_panel.add_child(_list)
	_root.visible = false


func is_open() -> bool:
	return _root.visible


func show_page(name: String) -> void:
	if _stack.is_empty() or _stack[-1] != name:
		_stack.append(name)
	_rebuild()


func back() -> void:
	if _stack.size() > 1:
		_stack.pop_back()
		_rebuild()
		tick()
	else:
		on_back_from_root()


## Override: what Esc does on the first page.
func on_back_from_root() -> void:
	pass


func _rebuild() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_title = ""
	_sub = ""
	var fill: Callable = pages.get(_stack[-1], Callable())
	if fill.is_valid():
		fill.call()
	if _stack.size() > 1:
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, 4)
		_list.add_child(sp)
		var b := add_button("BACK", back, K.role("secondary"))
		b.custom_minimum_size.y = 46
		b.font_size = 24
	_panel_in = 0.0
	await get_tree().process_frame
	for c in _list.get_children():
		if c is PlateButton:
			(c as PlateButton).grab_focus()
			break


func open_menu(first: String) -> void:
	_stack.clear()
	_root.visible = true
	show_page(first)


func close_menu() -> void:
	_root.visible = false
	_stack.clear()


# ------------------------------------------------------------------ builders

func set_title(t: String, sub: String = "") -> void:
	_title = t
	_sub = sub


func add_button(text: String, cb: Callable, accent: Color = K.VIOLET, sub: String = "") -> PlateButton:
	var b := PlateButton.new(text, cb, accent)
	b.sub = sub
	if sub != "":
		b.custom_minimum_size.y = 66
	_list.add_child(b)
	return b


## A row: label on the left, segmented choices on the right.
func add_choice(label: String, options: Array, idx: int, cb: Callable, accent: Color = K.CYAN) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(0, 44)
	row.add_child(_row_label(label))
	var segs: Array[PlateButton] = []
	for i in options.size():
		var b := PlateButton.new(str(options[i]), Callable(), accent)
		b.compact = true
		b.selected = i == idx
		b.custom_minimum_size = Vector2(maxf(86.0, 20.0 + K.text_w(K.display(), str(options[i]), 20)), 42)
		var k := i
		b.pressed.connect(func():
			for s in segs:
				s.selected = false
			b.selected = true
			cb.call(k))
		segs.append(b)
		row.add_child(b)
	_list.add_child(row)
	return row


## A row with a cell slider. `cb` gets the new value.
func add_slider(label: String, value: float, lo: float, hi: float, cb: Callable, fmt: String = "%.1fx") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(0, 44)
	row.add_child(_row_label(label))
	var s := CellSlider.new()
	s.lo = lo
	s.hi = hi
	s.value = value
	s.fmt = fmt
	s.custom_minimum_size = Vector2(290, 40)
	s.changed.connect(cb)
	row.add_child(s)
	_list.add_child(row)
	return row


func add_text(text: String, fs: int = K.FS_BODY - 2, col: Color = K.TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(520, 0)
	l.add_theme_font_override("font", K.body())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", K.INK)
	l.add_theme_constant_override("outline_size", 3)
	_list.add_child(l)
	return l


## Rows of [key, what it does], drawn as keycaps.
func add_keys(rows: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 2)
	for r in rows:
		var cap := KeyCap.new()
		cap.key = r[0]
		grid.add_child(cap)
		var l := Label.new()
		l.text = r[1]
		l.add_theme_font_override("font", K.body())
		l.add_theme_font_size_override("font_size", K.FS_SMALL + 1)
		l.add_theme_color_override("font_color", K.TEXT)
		l.add_theme_color_override("font_outline_color", K.INK)
		l.add_theme_constant_override("outline_size", 3)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(l)
	_list.add_child(grid)


func _row_label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.custom_minimum_size = Vector2(170, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", K.body())
	l.add_theme_font_size_override("font_size", K.FS_SMALL + 1)
	l.add_theme_color_override("font_color", K.TEXT_LABEL)
	l.add_theme_color_override("font_outline_color", K.INK)
	l.add_theme_constant_override("outline_size", 3)
	return l


# ------------------------------------------------------------------ frame

func _process(dt: float) -> void:
	if not _root.visible:
		return
	_t += dt
	_panel_in = minf(_panel_in + dt / K.T_BASE, 1.0)
	var vp := _root.get_viewport_rect().size
	var ls := _list.get_combined_minimum_size()
	var w := maxf(ls.x, 460.0) + 76.0
	var h := ls.y + 120.0
	var e := K.ease_out(_panel_in)
	_panel.size = Vector2(w, h)
	_panel.position = (vp - _panel.size) * 0.5 + panel_offset + Vector2(0, (1.0 - e) * 30.0)
	if panel_top >= 0.0:
		_panel.position.y = minf(panel_top, vp.y - _panel.size.y - 10.0) + (1.0 - e) * 30.0
	_panel.modulate.a = e
	_list.position = Vector2(38, 92)
	_list.size = Vector2(w - 76, ls.y)
	_panel.queue_redraw()
	_bg.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if not _root.visible:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		back()
		get_viewport().set_input_as_handled()


func _draw_bg() -> void:
	var vp := _bg.get_viewport_rect().size
	if dim_alpha > 0.0:
		_bg.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.01, 0.005, 0.03, dim_alpha))
	# diagonal scan stripes for texture
	for i in int(vp.x / 26.0) + 20:
		var x := i * 26.0 - vp.y * 0.4 + fmod(_t * 10.0, 26.0)
		_bg.draw_line(Vector2(x, 0), Vector2(x + vp.y * 0.4, vp.y), Color(K.VIOLET, 0.025), 8.0)


func _draw_panel() -> void:
	var s := _panel.size
	var body := K.cut_rect(Rect2(Vector2(0, 30), s - Vector2(0, 30)), [22, 6, 22, 6])
	K.panel(_panel, body, "menu")
	K.scratches(_panel, Rect2(Vector2(0, 30), s), 31, 6)
	for p: Vector2 in [Vector2(16, 46), Vector2(s.x - 16, 46), Vector2(16, s.y - 16), Vector2(s.x - 16, s.y - 16)]:
		K.bolt(_panel, p, 3.0)
	# Hazard strip along the bottom edge
	K.hazard(_panel, Rect2(Vector2(40, s.y - 14), Vector2(s.x - 80, 6)), Color(K.BRASS, 0.55), 6.0)
	# Title tab sticking up from the plate
	if _title != "":
		var tw := K.text_w(K.display(), _title, K.FS_H1) + 70.0
		var tab := K.skew_rect(Rect2(Vector2(26, 0), Vector2(tw, 60)), 14.0)
		K.plate(_panel, tab, K.VIOLET.darkened(0.15), K.VIOLET.darkened(0.55), K.VIOLET_HOT, 4.0, 2.5)
		K.text(_panel, K.display(), Vector2(26 + tw * 0.5, 44), _title, K.FS_H1, K.TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER, -1)
		if _sub != "":
			K.text(_panel, K.body(), Vector2(tw + 46, 52), _sub, K.FS_CAPTION, K.CYAN, HORIZONTAL_ALIGNMENT_LEFT, 3)


# ------------------------------------------------------------------ shared pages

## Settings rows, used by both the title screen and the pause menu.
func fill_settings() -> void:
	set_title("SETTINGS", "Saved automatically")
	add_choice("GRAPHICS", ["LOW", "MEDIUM", "HIGH"], GameSettings.quality, func(i: int):
		GameSettings.quality = i
		GameSettings.apply(get_tree())
		GameSettings.save())
	if not OS.has_feature("web") and not _is_touch():
		add_choice("FULLSCREEN", ["OFF", "ON"], 1 if GameSettings.fullscreen else 0, func(i: int):
			GameSettings.fullscreen = i == 1
			GameSettings.apply(get_tree())
			GameSettings.save())
	add_choice("FPS COUNTER", ["OFF", "ON"], 1 if GameSettings.show_fps else 0, func(i: int):
		GameSettings.show_fps = i == 1
		GameSettings.save())
	add_slider("LOOK SPEED" if _is_touch() else "MOUSE SPEED", GameSettings.sens, 0.2, 3.0, func(v: float):
		GameSettings.sens = v
		if main and main.player:
			main.player.sens_mult = v
		GameSettings.save())
	add_slider("VOLUME", GameSettings.volume, 0.0, 1.0, func(v: float):
		GameSettings.volume = v
		GameSettings.apply_audio()
		GameSettings.save(), "%d%%")
	if _is_touch():
		add_choice("BUTTON SIZE", ["SMALL", "NORMAL", "LARGE"], GameSettings.touch_size, func(i: int):
			GameSettings.touch_size = i
			GameSettings.save())
	var q := ["Low: no grass, outlines or shadows. Best for older phones and cards.",
			"Medium: half grass, outlines, sun shadows. Made for cards like a GTX 960.",
			"High: full grass, all shadows, smoothing."]
	add_text(q[GameSettings.quality], K.FS_CAPTION + 1, K.TEXT_DIM)


func fill_controls() -> void:
	set_title("CONTROLS")
	if _is_touch():
		add_keys([["LEFT", "Drag to move"], ["RIGHT", "Drag to look"], ["FIRE", "Launch Guppy (hold and drag to aim)"],
				["POWER", "Obsidian Burst when the meter is full"], ["JUMP", "Jump"], ["TAP", "Tap the yellow prompt to use things"],
				["H", "Holster / draw the blaster"], ["DROP", "Drop what you're carrying (fire throws it)"],
				["PACK", "Chest button, top right: items, gear, Grubs, crafting"], ["BANDAGE", "Quick-use chip under your health"]])
	else:
		add_keys([["WASD", "Move"], ["SHIFT", "Sprint"], ["SPACE", "Jump"], ["MOUSE", "Look"],
				["L-CLICK", "Launch Guppy  /  throw what you carry"], ["R-CLICK", "Obsidian Burst (meter full)"],
				["E", "Use, talk, pick up, pull grass"], ["G", "Drop what you carry"], ["H", "Holster / draw the blaster"],
				["I", "Pack: items, gear, Grubs, crafting"], ["X", "Quick use (bandage)"],
				["TAB", "Skip cutscene"], ["ESC", "Menu"], ["F3", "FPS counter"]])


func fill_credits() -> void:
	set_title("CREDITS")
	var head := add_text("GRUB SHOOTER", K.FS_H2, K.VIOLET_HOT)
	head.add_theme_font_override("font", K.display())
	add_text("Created by Stewey\nStory, world, characters and Grub designs by Stewey", K.FS_BODY - 1, K.TEXT_HI)
	add_text("Built in Godot 4.7, with code help from Claude", K.FS_SMALL - 1, K.TEXT)
	add_text("Fonts: Bangers and Chakra Petch (SIL Open Font License)", K.FS_CAPTION, K.TEXT_DIM)


func _is_touch() -> bool:
	return main != null and not main.pc_mode


# ------------------------------------------------------------------ small widgets

class KeyCap extends Control:
	var key := ""

	func _init() -> void:
		custom_minimum_size = Vector2(110, 36)

	func _draw() -> void:
		# reference keys are steel; live prompts in the world are amber
		var h := size.y - 6.0
		var w := K.keycap_w(key, h)
		K.keycap(self, Vector2(size.x - w, 2), key, h, K.STEEL_HI)


class CellSlider extends Control:
	signal changed(v: float)
	var lo := 0.0
	var hi := 1.0
	var value := 0.5
	var fmt := "%.1f"
	var _drag := false

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _set_from(x: float) -> void:
		var f := clampf((x - 8.0) / (size.x - 90.0), 0.0, 1.0)
		value = lerpf(lo, hi, f)
		if fmt == "%.1fx":
			value = snappedf(value, 0.1)
		changed.emit(value)
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
			if e.pressed:
				_set_from(e.position.x)
				MenuScreen.tick()
			accept_event()
		elif e is InputEventMouseMotion and _drag:
			_set_from(e.position.x)
			accept_event()
		elif e is InputEventScreenTouch:
			_drag = e.pressed
			if e.pressed:
				_set_from(e.position.x)
		elif e is InputEventScreenDrag:
			_set_from(e.position.x)
		elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
			var step := (hi - lo) / 20.0 * (1.0 if e.is_action_pressed("ui_right") else -1.0)
			value = clampf(value + step, lo, hi)
			changed.emit(value)
			MenuScreen.tick()
			queue_redraw()
			accept_event()

	func _draw() -> void:
		var n := 16
		var w := size.x - 90.0
		var cw := w / n - 3.0
		var f := (value - lo) / maxf(hi - lo, 0.0001)
		var foc := has_focus()
		for i in n:
			var cr := Rect2(Vector2(8 + i * (cw + 3.0), 8), Vector2(cw, size.y - 16))
			K.cell_bg(self, cr, 4.0)
			var fill := clampf(f * n - i, 0.0, 1.0)
			if fill > 0.0:
				K.cell_fill(self, cr, 4.0, K.VIOLET.lerp(K.CYAN, float(i) / n), fill)
		var label := fmt % (value * 100.0 if fmt == "%d%%" else value)
		K.text(self, K.display(), Vector2(size.x - 4, size.y * 0.5 + 8), label, 22,
				K.WHITE if not foc else K.CYAN, HORIZONTAL_ALIGNMENT_RIGHT, -1)
