class_name MenuScreen
extends CanvasLayer
## Base for every menu (title, pause, settings, controls, credits).
## A stack of pages. Two page styles share one design language:
##   rail   the title / pause main column: numbered rows hanging off a lit rail
##   panel  sub-pages: a machined plate with an engraved header, optional tabs
##          and a help strip that explains the focused row
## Subclasses can show a side card (save file, field status). Pages slide in
## the direction you travel. Esc or Back goes up a page.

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
var _card: Control
var _tabs: HBoxContainer
var _style := "panel"
var _rail_n := 0
var _rail_y := -1.0
var _help := ""
var _tab_cycle := Callable()
var _card_in := 0.0
var _dir := 0.0           # +1 going deeper, -1 going back, 0 opening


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
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(func(): _draw_card_frame())
	_root.add_child(_card)
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	_root.add_child(_panel)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	_panel.add_child(_tabs)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_panel.add_child(_list)
	_root.visible = false


func is_open() -> bool:
	return _root.visible


func show_page(name: String) -> void:
	if _stack.is_empty() or _stack[-1] != name:
		_stack.append(name)
		_dir = 1.0 if _stack.size() > 1 else 0.0
	_rebuild()


func back() -> void:
	if _stack.size() > 1:
		_stack.pop_back()
		_dir = -1.0
		_rebuild()
		ui("back")
	else:
		on_back_from_root()


## Override: what Esc does on the first page.
func on_back_from_root() -> void:
	pass


## Override: size of the side card for the current page (zero = no card).
func side_card_size() -> Vector2:
	return Vector2.ZERO


## Override: draw the side card's contents (the frame is drawn already).
func draw_side_card(_c: Control) -> void:
	pass


func current_page() -> String:
	return _stack[-1] if not _stack.is_empty() else ""


func _rebuild(keep_tab_focus: bool = false) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	_title = ""
	_sub = ""
	_style = "panel"
	_rail_n = 0
	_help = ""
	_tab_cycle = Callable()
	var fill: Callable = pages.get(_stack[-1], Callable())
	if fill.is_valid():
		fill.call()
	if _stack.size() > 1:
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, 2)
		_list.add_child(sp)
		var b := add_button("BACK", back, K.role("secondary"))
		b.custom_minimum_size.y = 44
		b.font_size = 22
		b.sound = "back"
		b.set_meta("help", "Return to the previous page." + ("" if _is_touch() else "  Esc does the same."))
	_tabs.visible = _tabs.get_child_count() > 0
	if not keep_tab_focus:
		_panel_in = 0.0
	_card_in = 0.0
	_rail_y = -1.0
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if keep_tab_focus:
		for c in _tabs.get_children():
			if c is PlateButton and (c as PlateButton).selected:
				(c as PlateButton).grab_focus()
				return
	for c in _list.get_children():
		var f := _first_focusable(c)
		if f:
			f.grab_focus()
			break


func _first_focusable(c: Node) -> Control:
	if c is Control and (c as Control).focus_mode == Control.FOCUS_ALL and (c as Control).visible:
		if not (c is PlateButton and (c as PlateButton).compact and not (c as PlateButton).selected):
			return c as Control
	for k in c.get_children():
		var f := _first_focusable(k)
		if f:
			return f
	return null


func open_menu(first: String) -> void:
	_stack.clear()
	_root.visible = true
	_dir = 0.0
	ui("open")
	show_page(first)


func close_menu() -> void:
	if _root.visible:
		ui("close")
	_root.visible = false
	_stack.clear()


# ------------------------------------------------------------------ builders

func set_title(t: String, sub: String = "") -> void:
	_title = t
	_sub = sub


## "rail": the main column of the title / pause screen (numbered rows on a
## lit rail). "panel": a machined plate for sub-pages. Call from a page filler.
func set_style(s: String) -> void:
	_style = s


func add_button(text: String, cb: Callable, accent: Color = K.VIOLET, sub: String = "") -> PlateButton:
	var b := PlateButton.new(text, cb, accent)
	b.sub = sub
	if _style == "rail":
		_rail_n += 1
		b.rail = true
		b.index = _rail_n
		b.custom_minimum_size = Vector2(380, 56 if sub != "" else 50)
		b.font_size = K.FS_H2 - 2
	elif sub != "":
		b.custom_minimum_size.y = 66
	_list.add_child(b)
	return b


## Tabs along the top of a panel page. `cb` gets the tab's index.
func add_tabs(names: Array, idx: int, cb: Callable) -> void:
	for i in names.size():
		var b := PlateButton.new(str(names[i]), Callable(), K.role("info"))
		b.compact = true
		b.selected = i == idx
		b.sound = "tab"
		b.custom_minimum_size = Vector2(maxf(96.0, 34.0 + K.text_w(K.display(), str(names[i]), 20)), 40)
		var k := i
		b.pressed.connect(func():
			if k != idx:
				cb.call(k)
				_rebuild(true))
		_tabs.add_child(b)
	_tab_cycle = func(step: int):
		var n := names.size()
		cb.call(posmod(idx + step, n))
		ui("tab")
		_rebuild(true)


## A row: label on the left, segmented choices on the right.
func add_choice(label: String, options: Array, idx: int, cb: Callable, accent: Color = K.CYAN,
		help: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(0, 42)
	row.add_child(_row_label(label))
	var segs: Array[PlateButton] = []
	for i in options.size():
		var b := PlateButton.new(str(options[i]), Callable(), accent)
		b.compact = true
		b.selected = i == idx
		b.sound = "tab"
		b.custom_minimum_size = Vector2(maxf(78.0, 24.0 + K.text_w(K.display(), str(options[i]), 20)), 40)
		var k := i
		b.pressed.connect(func():
			for s in segs:
				s.selected = false
			b.selected = true
			cb.call(k))
		segs.append(b)
		row.add_child(b)
	if help != "":
		row.set_meta("help", help)
	_list.add_child(row)
	return row


## An ON / OFF row.
func add_toggle(label: String, on: bool, cb: Callable, help: String = "") -> HBoxContainer:
	return add_choice(label, ["OFF", "ON"], 1 if on else 0, func(i: int): cb.call(i == 1), K.CYAN, help)


## A row with a cell slider. `cb` gets the new value.
func add_slider(label: String, value: float, lo: float, hi: float, cb: Callable, fmt: String = "%.1fx",
		help: String = "", step: float = 0.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(0, 42)
	row.add_child(_row_label(label))
	var s := CellSlider.new()
	s.lo = lo
	s.hi = hi
	s.value = value
	s.fmt = fmt
	s.step = step
	s.custom_minimum_size = Vector2(330, 38)
	s.changed.connect(cb)
	row.add_child(s)
	if help != "":
		row.set_meta("help", help)
	_list.add_child(row)
	return row


## A small section label inside a page ("DISPLAY", "PERFORMANCE").
func add_section(text: String) -> void:
	var sec := SectionHead.new()
	sec.text = text
	_list.add_child(sec)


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
func add_keys(rows: Array, parent: Control = null) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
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
	if parent:
		parent.add_child(grid)
	else:
		_list.add_child(grid)


## Key groups laid out in two columns: [[group name, rows], ...].
func add_key_groups(groups: Array) -> void:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 34)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for v in [left, right]:
		v.add_theme_constant_override("separation", 6)
		cols.add_child(v)
	var half := 0
	for g in groups:
		half += (g[1] as Array).size() + 2
	var used := 0
	for g in groups:
		var col := left if used < half / 2 else right
		var sec := SectionHead.new()
		sec.text = g[0]
		col.add_child(sec)
		add_keys(g[1], col)
		used += (g[1] as Array).size() + 2
	_list.add_child(cols)


func _row_label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.custom_minimum_size = Vector2(190, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", K.body())
	l.add_theme_font_size_override("font_size", K.FS_SMALL + 1)
	l.add_theme_color_override("font_color", K.TEXT_LABEL)
	l.add_theme_color_override("font_outline_color", K.INK)
	l.add_theme_constant_override("outline_size", 3)
	return l


# ------------------------------------------------------------------ frame

func _head_h() -> float:
	if _title == "":
		return 18.0
	return 76.0 if _style == "panel" else 70.0


func _process(dt: float) -> void:
	if not _root.visible:
		return
	_t += dt
	_panel_in = minf(_panel_in + dt / K.T_BASE, 1.0)
	_card_in = minf(_card_in + dt / K.T_SLOW, 1.0)
	var vp := _root.get_viewport_rect().size
	var ls := _list.get_combined_minimum_size()
	var ts := _tabs.get_combined_minimum_size() if _tabs.visible else Vector2.ZERO
	# the help line under the focused row
	var fo := _root.get_viewport().gui_get_focus_owner()
	var h := ""
	var n: Node = fo
	while n and n != _panel:
		if n.has_meta("help"):
			h = str(n.get_meta("help"))
			break
		n = n.get_parent()
	_help = h
	var rail := _style == "rail"
	var pad := 30.0 if not rail else 22.0
	var left := pad + (22.0 if rail else 0.0)
	var foot := 0.0 if rail else 46.0
	var w := maxf(maxf(ls.x, ts.x), 400.0 if rail else (600.0 if _tabs.visible else 460.0)) + left + pad
	var top := _head_h() + (ts.y + 14.0 if ts.y > 0.0 else 0.0)
	var hh := ls.y + top + foot + (pad if not rail else 16.0)
	var e := K.ease_out(_panel_in)
	_panel.size = Vector2(w, hh)
	var slide := Vector2((1.0 - e) * 46.0 * _dir, (1.0 - e) * (26.0 if _dir == 0.0 else 0.0))
	_panel.position = (vp - _panel.size) * 0.5 + panel_offset + slide
	if panel_top >= 0.0:
		_panel.position.y = minf(panel_top, vp.y - _panel.size.y - 10.0) + slide.y
	_panel.position.y = maxf(_panel.position.y, 6.0)
	_panel.position.x = clampf(_panel.position.x, 10.0, maxf(vp.x - w - 10.0, 10.0))
	_panel.modulate.a = e
	_tabs.position = Vector2(left, _head_h())
	_tabs.size = ts
	_list.position = Vector2(left, top)
	_list.size = Vector2(w - left - pad, ls.y)
	# the rail carriage follows the focused row
	if rail and fo and _list.is_ancestor_of(fo):
		var ty := fo.get_global_rect().get_center().y - _panel.global_position.y
		_rail_y = ty if _rail_y < 0.0 else lerpf(_rail_y, ty, minf(dt * 16.0, 1.0))
	# side card
	var cs := side_card_size()
	_card.visible = cs != Vector2.ZERO
	if _card.visible:
		var ce := K.ease_out(clampf(_card_in * 1.4 - 0.25, 0.0, 1.0))
		_card.size = cs
		_card.position = Vector2(_panel.position.x + w + 24.0 + (1.0 - ce) * 30.0, _panel.position.y + top - 6.0)
		if _card.position.x + cs.x > vp.x - 10.0:
			_card.position.x = vp.x - cs.x - 10.0
		_card.modulate.a = ce
		_card.queue_redraw()
	_panel.queue_redraw()
	_bg.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if not _root.visible:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			back()
			get_viewport().set_input_as_handled()
		elif _tab_cycle.is_valid() and e.keycode in [KEY_Q, KEY_E]:
			_tab_cycle.call(-1 if e.keycode == KEY_Q else 1)
			get_viewport().set_input_as_handled()


func _draw_bg() -> void:
	var vp := _bg.get_viewport_rect().size
	if dim_alpha > 0.0:
		_bg.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.01, 0.005, 0.03, dim_alpha))
		# a soft vignette pulls the eye to the panel
		var c := _panel.position + _panel.size * 0.5
		for i in 4:
			_bg.draw_circle(c, vp.x * (0.36 - i * 0.07), Color(K.VIOLET, 0.018))
	# faint scan lines drifting down: the screen is a piece of hardware
	var y := fmod(_t * 18.0, 6.0)
	while y < vp.y:
		_bg.draw_line(Vector2(0, y), Vector2(vp.x, y), Color(0, 0, 0, 0.06), 1.0)
		y += 6.0


func _draw_panel() -> void:
	var s := _panel.size
	if s.x < 40.0 or s.y < 40.0:
		return
	if _style == "rail":
		_draw_rail(s)
	else:
		_draw_plate(s)


## Sub-page plate: machined panel, grain, brackets, engraved header, help strip.
func _draw_plate(s: Vector2) -> void:
	var body := K.cut_rect(Rect2(Vector2.ZERO, s), [20, 6, 20, 6])
	K.panel(_panel, body, "menu")
	K.grain(_panel, Rect2(Vector2(6, 6), s - Vector2(12, 12)), 77 + _title.length())
	K.brackets(_panel, Rect2(Vector2(-6, -6), s + Vector2(12, 12)), 20.0, K.BRASS, 2.5)
	for p: Vector2 in [Vector2(14, s.y - 14), Vector2(s.x - 14, 14)]:
		K.bolt(_panel, p, 3.0)
	if _title != "":
		K.header(_panel, Vector2(30, 14), s.x - 60, _title, _sub, K.BRASS, K.TEAL, _t)
	if _tabs.visible and _tab_cycle.is_valid() and not _is_touch():
		# Q / E hints at each end of the tab strip
		var tr := Rect2(_tabs.position, _tabs.size)
		K.keycap(_panel, Vector2(s.x - 30 - 56, tr.position.y + 8), "Q", 24, K.STEEL_HI)
		K.keycap(_panel, Vector2(s.x - 30 - 26, tr.position.y + 8), "E", 24, K.STEEL_HI)
	# help strip
	var hr := Rect2(Vector2(22, s.y - 44), Vector2(s.x - 44, 30))
	_panel.draw_rect(hr, Color(K.INK, 0.5))
	_panel.draw_rect(Rect2(hr.position, Vector2(3, hr.size.y)), Color(K.ELECTRIC, 0.8))
	var msg := _help if _help != "" else "Changes save automatically."
	K.text(_panel, K.body(), hr.position + Vector2(14, 20), msg, K.FS_CAPTION + 1,
			K.TEXT if _help != "" else K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
	K.stencil(_panel, Vector2(s.x - 30, s.y - 50), "GS-" + current_page().to_upper().left(4) + "/0%d" % _stack.size(),
			K.STEEL, 1.0, HORIZONTAL_ALIGNMENT_RIGHT)


## Main rail: a dark slab with a lit rail down the left; numbered rows hang off it.
func _draw_rail(s: Vector2) -> void:
	var slab := K.cut_rect(Rect2(Vector2.ZERO, s), [0, 18, 0, 18])
	K.fill_grad(_panel, slab, Color(K.PURPLE_DEEP, 0.86), Color(K.PURPLE_DEEP, 0.7))
	var closed := slab.duplicate()
	closed.append(slab[0])
	_panel.draw_polyline(closed, Color(K.BRASS, 0.35), 1.5, true)
	K.grain(_panel, Rect2(Vector2(4, 4), s - Vector2(8, 8)), 9, 0.8)
	K.brackets(_panel, Rect2(Vector2(-4, -4), s + Vector2(8, 8)), 18.0, K.BRASS, 2.5)
	var x := 18.0
	var y0 := _head_h() - 4.0
	var y1 := s.y - 12.0
	_panel.draw_line(Vector2(x, y0), Vector2(x, y1), Color(K.INK, 0.9), 6.0)
	_panel.draw_line(Vector2(x, y0), Vector2(x, y1), Color(K.STEEL, 0.6), 2.0)
	var yy := y0 + 6.0
	while yy < y1:
		_panel.draw_line(Vector2(x - 4, yy), Vector2(x - 1, yy), Color(K.STEEL, 0.4), 1.0)
		yy += 10.0
	K.lamp(_panel, Vector2(x, y0 - 6.0), 4.0, K.TEAL, true, 0.5 + 0.5 * sin(_t * 2.2))
	if _rail_y >= 0.0:
		var c := Vector2(x, _rail_y)
		_panel.draw_line(Vector2(x, _rail_y - 18), Vector2(x, _rail_y + 18), Color(K.VIOLET_HOT, 0.85), 3.0)
		_panel.draw_circle(c, 12.0, Color(K.VIOLET, 0.16))
		K.inked(_panel, PackedVector2Array([c + Vector2(0, -7), c + Vector2(6, 0), c + Vector2(0, 7), c + Vector2(-6, 0)]),
				K.VIOLET_HOT, 2.0)
	if _title != "":
		K.header(_panel, Vector2(16, 10), s.x - 32, _title, _sub, K.BRASS, K.TEAL, _t, K.FS_H1)


func _draw_card_frame() -> void:
	var s := _card.size
	if s.x < 40.0 or s.y < 40.0:
		return
	var body := K.cut_rect(Rect2(Vector2.ZERO, s), [14, 4, 14, 4])
	K.panel(_card, body, "terminal")
	K.grain(_card, Rect2(Vector2(5, 5), s - Vector2(10, 10)), 41)
	K.brackets(_card, Rect2(Vector2(-4, -4), s + Vector2(8, 8)), 12.0, K.ELECTRIC, 2.0)
	draw_side_card(_card)


# ------------------------------------------------------------------ shared pages

var settings_tab := 0


func _opt(cb: Callable) -> Callable:
	# every option: change, push into the game, save
	return func(v):
		cb.call(v)
		GameSettings.apply(get_tree())
		GameSettings.save()


## Settings, used by both the title screen and the pause menu. Four tabs; every
## option is read by a real system (see settings.gd).
func fill_settings() -> void:
	set_title("SETTINGS", "Saved automatically")
	var pc := not _is_touch()
	var desktop := pc and not OS.has_feature("web") and OS.get_name() not in ["iOS", "Android"]
	add_tabs(["GRAPHICS", "AUDIO", "CONTROLS", "ACCESS"], settings_tab, func(i: int): settings_tab = i)
	match settings_tab:
		0:
			add_choice("QUALITY", ["LOW", "MEDIUM", "HIGH"], GameSettings.quality,
					_opt(func(i: int): GameSettings.quality = i), K.CYAN,
					["Low: sparse grass, no outlines or shadows. For older phones and cards.",
					"Medium: half grass, outlines, sun shadows. Made for cards like a GTX 960.",
					"High: full grass, every shadow, smoothing."][GameSettings.quality])
			add_slider("RENDER SCALE", GameSettings.render_scale, 0.5, 1.0,
					_opt(func(v: float): GameSettings.render_scale = v), "%d%%",
					"Draws the 3D world at a lower resolution. Menus stay sharp.", 0.05)
			add_slider("FIELD OF VIEW", GameSettings.fov, 60.0, 100.0,
					_opt(func(v: float): GameSettings.fov = v), "%d°",
					"How wide you see. Higher shows more around you.", 1.0)
			if desktop:
				add_toggle("FULLSCREEN", GameSettings.fullscreen,
						_opt(func(on: bool): GameSettings.fullscreen = on), "Fill the whole screen.")
				add_toggle("VSYNC", GameSettings.vsync,
						_opt(func(on: bool): GameSettings.vsync = on), "Stops tearing. Turn off for the lowest input delay.")
			var caps: Array = GameSettings.FPS_CAPS
			add_choice("FRAME CAP", ["NONE", "30", "60", "120", "144"], maxi(caps.find(GameSettings.max_fps), 0),
					_opt(func(i: int): GameSettings.max_fps = caps[i]), K.CYAN,
					"Limit frames per second. Saves battery and keeps fans quiet.")
			add_toggle("FPS COUNTER", GameSettings.show_fps,
					_opt(func(on: bool): GameSettings.show_fps = on), "Show frames per second in the corner." + ("  F3 toggles it." if pc else ""))
		1:
			add_slider("MASTER", GameSettings.volume, 0.0, 1.0, _vol(func(v: float): GameSettings.volume = v), "%d%%",
					"Everything at once.", 0.05)
			add_slider("MUSIC", GameSettings.music_vol, 0.0, 1.0, _vol(func(v: float): GameSettings.music_vol = v), "%d%%",
					"The score and themes.", 0.05)
			add_slider("EFFECTS", GameSettings.sfx_vol, 0.0, 1.0, _vol(func(v: float): GameSettings.sfx_vol = v), "%d%%",
					"Shots, Grubs, footsteps, the woods and the menus.", 0.05)
		2:
			add_slider("LOOK SPEED" if not pc else "MOUSE SPEED", GameSettings.sens, 0.2, 3.0,
					_opt(func(v: float): GameSettings.sens = v), "%.1fx",
					"How fast the view turns.", 0.1)
			add_toggle("INVERT LOOK", GameSettings.invert_y,
					_opt(func(on: bool): GameSettings.invert_y = on), "Up looks down, like a flight stick.")
			if not pc:
				add_choice("BUTTON SIZE", ["SMALL", "NORMAL", "LARGE"], GameSettings.touch_size,
						_opt(func(i: int): GameSettings.touch_size = i), K.CYAN, "Size of the on-screen buttons.")
			var kb := add_button("SEE ALL CONTROLS", func(): show_page("controls"), K.role("info"))
			kb.custom_minimum_size.y = 44
			kb.font_size = 22
			kb.set_meta("help", "Every key and button, grouped by what it does.")
		3:
			add_choice("SUBTITLE SIZE", ["SMALL", "NORMAL", "LARGE"], GameSettings.text_size,
					_opt(func(i: int): GameSettings.text_size = i), K.CYAN, "Dialogue and subtitles.")
			add_slider("TEXT BACKING", GameSettings.text_bg, 0.4, 1.0,
					_opt(func(v: float): GameSettings.text_bg = v), "%d%%",
					"How solid the box behind dialogue and subtitles is.", 0.05)
			add_choice("CAMERA SHAKE", ["OFF", "REDUCED", "FULL"], GameSettings.shake,
					_opt(func(i: int): GameSettings.shake = i), K.CYAN, "Shake from hits, Bursts and landings.")
			add_choice("FLASHES", ["SOFT", "FULL"], 1 if GameSettings.flashes else 0,
					_opt(func(i: int): GameSettings.flashes = i == 1), K.CYAN,
					"Soft dims full-screen white flashes (Bursts, hits, memories).")
			add_choice("CROSSHAIR", ["SMALL", "NORMAL", "LARGE"], GameSettings.crosshair,
					_opt(func(i: int): GameSettings.crosshair = i), K.CYAN, "Size of the aiming reticle.")


## Volume sliders also give a short tick so you hear the level.
func _vol(cb: Callable) -> Callable:
	return func(v: float):
		cb.call(v)
		GameSettings.apply_audio()
		GameSettings.save()
		ui("hover")


func fill_controls() -> void:
	set_title("CONTROLS", "Touch" if _is_touch() else "Mouse and keyboard")
	if _is_touch():
		add_key_groups([
			["MOVE", [["LEFT", "Drag to move"], ["RIGHT", "Drag to look"], ["JUMP", "Jump"]]],
			["BLASTER", [["FIRE", "Launch Guppy (hold, drag to aim)"], ["POWER", "Obsidian Burst, meter full"],
				["H", "Holster / draw"]]],
			["WORLD", [["TAP", "Tap the prompt to use things"], ["DROP", "Drop what you carry"]]],
			["PACK", [["PACK", "Chest button, top right"], ["BANDAGE", "Quick-use chip by health"]]],
		])
	else:
		add_key_groups([
			["MOVE", [["WASD", "Move"], ["SHIFT", "Sprint"], ["SPACE", "Jump"], ["MOUSE", "Look"]]],
			["BLASTER", [["L-CLICK", "Launch Guppy / throw"], ["R-CLICK", "Obsidian Burst (meter full)"],
				["H", "Holster / draw"]]],
			["WORLD", [["E", "Use, talk, pick up, pull grass"], ["G", "Drop what you carry"]]],
			["PACK", [["I", "Items, gear, Grubs, crafting"], ["X", "Quick use (bandage)"]]],
			["SYSTEM", [["TAB", "Skip cutscene"], ["ESC", "Menu"], ["F3", "FPS counter"]]],
		])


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


class SectionHead extends Control:
	## A small engraved group label with a rule: "DISPLAY", "MOVE".
	var text := ""

	func _init() -> void:
		custom_minimum_size = Vector2(0, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		K.text(self, K.body(), Vector2(0, 17), text, K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
		var x := K.text_w(K.body(), text, K.FS_CAPTION) + 10.0
		if size.x - x > 20.0:
			K.rule(self, Vector2(x, 12), Vector2(size.x - 8.0, 12), K.BRASS_DK, 0.0, 0.8)


class CellSlider extends Control:
	signal changed(v: float)
	var lo := 0.0
	var hi := 1.0
	var value := 0.5
	var fmt := "%.1f"
	var step := 0.0      # snap (0 = free; "%.1fx" snaps to 0.1)
	var _drag := false
	var _hov := 0.0

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_entered.connect(func(): MenuScreen.ui("hover"))
		mouse_entered.connect(func(): grab_focus())

	func _process(dt: float) -> void:
		var want := 1.0 if has_focus() else 0.0
		if absf(_hov - want) > 0.001:
			_hov = move_toward(_hov, want, dt / K.T_FAST)
			queue_redraw()

	func _snap(v: float) -> float:
		var st := step if step > 0.0 else (0.1 if fmt == "%.1fx" else 0.0)
		return clampf(snappedf(v, st) if st > 0.0 else v, lo, hi)

	func _set_from(x: float) -> void:
		var f := clampf((x - 8.0) / (size.x - 96.0), 0.0, 1.0)
		var v := _snap(lerpf(lo, hi, f))
		if v != value:
			value = v
			changed.emit(value)
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
			if e.pressed:
				_set_from(e.position.x)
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
			var st := step if step > 0.0 else (hi - lo) / 20.0
			value = _snap(clampf(value + st * (1.0 if e.is_action_pressed("ui_right") else -1.0), lo, hi))
			changed.emit(value)
			MenuScreen.ui("hover")
			queue_redraw()
			accept_event()

	func _draw() -> void:
		var n := 16
		var w := size.x - 96.0
		var cw := w / n - 3.0
		var f := (value - lo) / maxf(hi - lo, 0.0001)
		if _hov > 0.01:
			draw_rect(Rect2(Vector2(2, 3), Vector2(w + 10, size.y - 6)), Color(K.CYAN, 0.08 * _hov))
		for i in n:
			var cr := Rect2(Vector2(8 + i * (cw + 3.0), 8), Vector2(cw, size.y - 16))
			K.cell_bg(self, cr, 4.0)
			var fill := clampf(f * n - i, 0.0, 1.0)
			if fill > 0.0:
				K.cell_fill(self, cr, 4.0, K.VIOLET.lerp(K.CYAN, float(i) / n), fill)
		# the handle: a bright notch at the value
		var hx := 8.0 + f * (w - 3.0)
		draw_rect(Rect2(Vector2(hx - 2, 3), Vector2(4, size.y - 6)), K.INK)
		draw_rect(Rect2(Vector2(hx - 1, 4), Vector2(2, size.y - 8)), K.WHITE.lerp(K.CYAN, _hov))
		var label := fmt % (value * 100.0 if fmt == "%d%%" else value)
		var vr := Rect2(Vector2(size.x - 78, 4), Vector2(76, size.y - 8))
		K.plate(self, K.skew_rect(vr, 6.0), Color(K.INK, 0.8), Color(K.INK, 0.8), K.GUNMETAL.lerp(K.CYAN, _hov), 2.0, 1.5)
		K.text(self, K.display(), Vector2(vr.get_center().x, size.y * 0.5 + 8), label, 22,
				K.WHITE.lerp(K.CYAN, _hov), HORIZONTAL_ALIGNMENT_CENTER, -1)
