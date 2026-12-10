class_name PlateButton
extends Control
## A menu button drawn like a piece of Ryder's gear: a skewed riveted plate
## with an accent stripe. Lights up and slides out on hover / keyboard focus.

const K := preload("res://scripts/ui/ui_kit.gd")

signal pressed

var text := ""
var sub := ""            # small line under the label (optional)
var accent := K.VIOLET
var icon := ""           # UiKit icon name (optional)
var font_size := K.FS_H2
var selected := false    # for choice segments: shows as picked
var compact := false     # smaller, for option segments
var sound := "confirm"   # MenuScreen.ui() sound on press ("back", "tab", ...)
var rail := false        # main-menu row: numbered, hangs off the menu's rail
var index := 0           # row number shown on rail rows

var _hover := 0.0
var _press := 0.0
var _t := 0.0
var _over := false


func _init(label: String = "", cb: Callable = Callable(), col: Color = Color(0.66, 0.3, 1.0)) -> void:
	text = label
	accent = col
	if cb.is_valid():
		pressed.connect(cb)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(380, 58)
	mouse_entered.connect(func():
		_over = true
		grab_focus())
	mouse_exited.connect(func(): _over = false)
	focus_entered.connect(func(): MenuScreen.ui("hover"))


func _process(dt: float) -> void:
	_t += dt
	var want := 1.0 if (_over or has_focus()) else 0.0
	_hover = move_toward(_hover, want, dt / K.T_FAST)
	_press = maxf(_press - dt * 5.0, 0.0)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		_fire()
		accept_event()
	elif e is InputEventScreenTouch and e.pressed:
		_fire()
		accept_event()
	elif e.is_action_pressed("ui_accept"):
		_fire()
		accept_event()


func _fire() -> void:
	_press = 1.0
	MenuScreen.ui(sound)
	pressed.emit()


func _draw() -> void:
	if rail:
		_draw_rail()
		return
	var h := _hover
	var sk := 12.0 if not compact else 8.0
	var slide := h * (10.0 if not compact else 0.0)
	var r := Rect2(Vector2(slide, 0), size).grow(-2.0)
	r = Rect2(r.position + r.size * 0.03 * _press, r.size * (1.0 - 0.06 * _press))
	var on := selected
	var p := K.skew_rect(r, sk)
	if h > 0.01 or on:
		draw_colored_polygon(K.grow(p, 7.0), Color(accent, 0.22 * maxf(h, 0.6 if on else 0.0)))
	var top := K.MIDNIGHT_HI.lerp(accent.darkened(0.25), maxf(h * 0.75, 0.85 if on else 0.0))
	var bot := K.MIDNIGHT.lerp(accent.darkened(0.6), maxf(h * 0.7, 0.8 if on else 0.0))
	var rim := K.GUNMETAL.lerp(accent.lightened(0.2), maxf(h, 1.0 if on else 0.0))
	K.plate(self, p, top, bot, rim, 3.5, 2.0)
	# accent tab on the left edge
	var tab := K.skew_rect(Rect2(r.position + Vector2(4, 5), Vector2(8 + h * 6, r.size.y - 10)), sk * 0.6)
	draw_colored_polygon(tab, accent.lerp(K.WHITE, h * 0.3))
	if not compact:
		K.bolt(self, Vector2(r.end.x - sk - 10, r.position.y + 10), 2.4)
		K.bolt(self, Vector2(r.end.x - 14, r.end.y - 10), 2.4)
	# sweep of light across on hover
	if h > 0.05:
		var sx := r.position.x + fmod(_t * 380.0, r.size.x + 200.0) - 100.0
		var band := PackedVector2Array([Vector2(sx, r.position.y), Vector2(sx + 26, r.position.y),
			Vector2(sx + 26 - sk, r.end.y), Vector2(sx - sk, r.end.y)])
		var clip := Geometry2D.intersect_polygons(band, p)
		for cp in clip:
			draw_colored_polygon(cp, Color(1, 1, 1, 0.12 * h))
	var x := r.position.x + 26.0 + (h * 4.0)
	if icon != "":
		K.icon(self, icon, Vector2(x + 10, r.get_center().y), 24, K.WHITE.lerp(accent, 0.3))
		x += 32.0
	var fs := font_size if not compact else 20
	var col := K.TEXT_HI if (h > 0.3 or on or not compact) else K.TEXT_DIM
	var ty := r.get_center().y + fs * 0.34 - (8.0 if sub != "" else 0.0)
	if compact:
		K.text(self, K.display(), Vector2(r.get_center().x, ty), text, fs, col, HORIZONTAL_ALIGNMENT_CENTER, -1)
	else:
		K.text(self, K.display(), Vector2(x, ty), text, fs, col, HORIZONTAL_ALIGNMENT_LEFT, -1)
	if sub != "":
		K.text(self, K.body(), Vector2(x, ty + 19), sub, K.FS_CAPTION, K.TEXT_DIM.lerp(accent.lightened(0.55), 0.4 + 0.4 * h), HORIZONTAL_ALIGNMENT_LEFT, 3)
	# chevron that pops out on hover
	if h > 0.01 and not compact:
		var cx := r.end.x - 34.0 + h * 6.0
		var cy := r.get_center().y
		draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 9), Vector2(cx + 10, cy), Vector2(cx, cy + 9),
			Vector2(cx - 4, cy + 9), Vector2(cx + 5, cy), Vector2(cx - 4, cy - 9)]), Color(K.WHITE, h))


## Main-menu row: quiet when idle (number + label on a faint strip), and on
## focus an accent plate slides out from the rail with a chevron.
func _draw_rail() -> void:
	var h := _hover
	var r := Rect2(Vector2.ZERO, size).grow(-2.0)
	r = Rect2(r.position + r.size * 0.02 * _press, r.size * (1.0 - 0.04 * _press))
	var cy := r.get_center().y
	# connector from the rail
	draw_line(Vector2(-26, cy), Vector2(r.position.x, cy), Color(K.INK, 0.9), 4.0)
	draw_line(Vector2(-26, cy), Vector2(r.position.x, cy), Color(K.STEEL.lerp(accent, h), 0.5 + 0.5 * h), 1.5)
	var strip := K.skew_rect(r, 10.0)
	draw_colored_polygon(strip, Color(K.INK, 0.32 + 0.1 * h))
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - 1), Vector2(r.size.x, 1)), Color(K.STEEL, 0.25))
	if h > 0.01:
		var lit := Rect2(r.position, Vector2(r.size.x * K.ease_out(h), r.size.y))
		var p := K.skew_rect(lit, minf(10.0, lit.size.x * 0.4))
		if lit.size.x > 24.0:
			draw_colored_polygon(K.grow(p, 6.0), Color(accent, 0.18 * h))
			K.plate(self, p, accent.darkened(0.3), accent.darkened(0.65), accent.lightened(0.15), 3.0, 1.5, h)
			var sx := r.position.x + fmod(_t * 300.0, r.size.x + 200.0) - 100.0
			var band := PackedVector2Array([Vector2(sx, r.position.y), Vector2(sx + 22, r.position.y),
				Vector2(sx + 12, r.end.y), Vector2(sx - 10, r.end.y)])
			for cp in Geometry2D.intersect_polygons(band, p):
				draw_colored_polygon(cp, Color(1, 1, 1, 0.1 * h))
	var num := "%02d" % index
	K.text(self, K.display(), Vector2(r.position.x + 16, cy + 8), num, 20,
			K.STEEL_HI.lerp(K.WHITE, h) if accent != K.DANGER else K.DANGER.lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT, -1)
	var x := r.position.x + 52.0 + h * 8.0
	var ty := cy + font_size * 0.34 - (8.0 if sub != "" else 0.0)
	K.text(self, K.display(), Vector2(x, ty), text, font_size, K.TEXT.lerp(K.TEXT_HI, h), HORIZONTAL_ALIGNMENT_LEFT, -1)
	if sub != "":
		K.text(self, K.body(), Vector2(x, ty + 18), sub, K.FS_CAPTION, K.TEXT_DIM.lerp(K.WHITE, 0.5 * h), HORIZONTAL_ALIGNMENT_LEFT, 3)
	# role tick on the right edge so Continue / Quit read before the words
	draw_rect(Rect2(Vector2(r.end.x - 8, r.position.y + 8), Vector2(3, r.size.y - 16)), Color(accent, 0.55 + 0.45 * h))
	if h > 0.01:
		var cx := r.end.x - 30.0 + h * 6.0
		draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 8), Vector2(cx + 9, cy), Vector2(cx, cy + 8),
			Vector2(cx - 4, cy + 8), Vector2(cx + 5, cy), Vector2(cx - 4, cy - 8)]), Color(K.WHITE, h))
