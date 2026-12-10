class_name MomentScreens
extends CanvasLayer
## Full-screen moments: getting knocked out, and the results card at the
## end of a mission.

const K := preload("res://scripts/ui/ui_kit.gd")
const KO_LINES := [
	"Guppy drags you back to your feet...",
	"Shake it off. The Raider's still out there.",
	"Ryder would say: watch your flank.",
	"Guppy nudges you. Hard.",
]

signal results_closed

var _c: Control
var _mode := ""
var _t := 0.0
var _dur := 2.4
var _line := ""
var _stats: Array = []
var _title := ""
var _sub := ""
var _btn: PlateButton
var _extra: Dictionary = {}


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_draw_it)
	add_child(_c)
	_btn = PlateButton.new("CONTINUE", func(): _close_results(), K.TEAL)
	_btn.visible = false
	_c.add_child(_btn)


func knocked_out(secs: float) -> void:
	_mode = "ko"
	_t = 0.0
	_dur = secs
	_line = KO_LINES[randi() % KO_LINES.size()]
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE


## stats: Array of [label, value]
func results(title: String, sub: String, stats: Array, extra: Dictionary = {}) -> void:
	_mode = "results"
	_t = 0.0
	_title = title
	_sub = sub
	_stats = stats
	_extra = extra
	_c.mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_btn.visible = false
	await get_tree().create_timer(0.9).timeout
	_btn.visible = true
	MenuScreen.ui("reward")
	_btn.grab_focus()


func _close_results() -> void:
	_mode = ""
	_btn.visible = false
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	results_closed.emit()


func is_showing_results() -> bool:
	return _mode == "results"


func _input(e: InputEvent) -> void:
	if _mode == "results" and _btn.visible and e is InputEventKey and e.pressed and not e.echo \
			and e.keycode in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
		MenuScreen.tick()
		_close_results()
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	_t += dt
	if _mode == "ko" and _t > _dur + 0.4:
		_mode = ""
	if _mode == "results":
		var vp := _c.get_viewport_rect().size
		_btn.size = Vector2(300, 58)
		var h := _card_h()
		_btn.position = Vector2(vp.x * 0.5 - 150, vp.y * 0.5 + h * 0.5 - 72)
	_c.queue_redraw()


func _draw_it() -> void:
	if _mode == "ko":
		_draw_ko()
	elif _mode == "results":
		_draw_results()


func _draw_ko() -> void:
	var vp := _c.get_viewport_rect().size
	var fin := clampf(_t / 0.35, 0.0, 1.0)
	var fout := clampf((_dur + 0.4 - _t) / 0.4, 0.0, 1.0)
	var a := minf(fin, fout)
	_c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.1, 0.0, 0.03, 0.8 * a))
	var edge := vp.y * 0.3
	var on := Color(0, 0, 0, 0.75 * a)
	var off := Color(0, 0, 0, 0)
	_c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(vp.x, 0), Vector2(vp.x, edge), Vector2(0, edge)]), PackedColorArray([on, on, off, off]))
	_c.draw_polygon(PackedVector2Array([Vector2(0, vp.y - edge), Vector2(vp.x, vp.y - edge), vp, Vector2(0, vp.y)]), PackedColorArray([off, off, on, on]))
	# stamp
	var c := vp * Vector2(0.5, 0.42)
	var slam := lerpf(2.4, 1.0, 1.0 - pow(1.0 - clampf(_t / 0.25, 0.0, 1.0), 3.0))
	_c.draw_set_transform(c, deg_to_rad(-4), Vector2(slam, slam))
	var w := K.text_w(K.display(), "KNOCKED OUT", 74) + 70.0
	var r := Rect2(-w * 0.5, -52, w, 92)
	K.plate(_c, K.skew_rect(r, 16), K.DANGER.darkened(0.25), K.DANGER.darkened(0.7), K.AMBER, 5.0, 3.0, a)
	K.hazard(_c, Rect2(r.position.x + 30, r.end.y - 14, r.size.x - 60, 7), K.AMBER, 8.0, a)
	K.text(_c, K.display(), Vector2(0, 22), "KNOCKED OUT", 74, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1, a)
	_c.draw_set_transform(Vector2.ZERO)
	var la := clampf((_t - 0.35) / 0.3, 0.0, 1.0) * a
	var lw := K.text_w(K.body(), _line, K.FS_BODY + 2) + 160.0
	K.scrim(_c, Rect2(c.x - lw * 0.5, c.y + 68, lw, 34), la)
	K.text(_c, K.body(), Vector2(c.x, c.y + 92), _line, K.FS_BODY + 2, K.TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER, 4, la)
	# back-on-your-feet meter
	var bw := 360.0
	var br := Rect2(Vector2(c.x - bw * 0.5, c.y + 118), Vector2(bw, 14))
	K.cell_bg(_c, br, 5.0, Color(0, 0, 0, 0.7 * la))
	K.cell_fill(_c, br, 5.0, Color(K.TEAL, la), clampf(_t / _dur, 0.0, 1.0))
	K.guppy(_c, Vector2(br.position.x + bw * clampf(_t / _dur, 0.0, 1.0), br.position.y - 18), 0.55, _t, 1.0, la)


func _draw_results() -> void:
	var vp := _c.get_viewport_rect().size
	var e := 1.0 - pow(1.0 - clampf(_t / 0.45, 0.0, 1.0), 3.0)
	_c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.01, 0.02, 0.04, 0.7 * e))
	# light rays from behind the card
	var c := vp * Vector2(0.5, 0.5)
	for i in 14:
		var ang := TAU * i / 14.0 + _t * 0.15
		var d1 := Vector2.from_angle(ang)
		var d2 := Vector2.from_angle(ang + 0.12)
		_c.draw_colored_polygon(PackedVector2Array([c, c + d1 * vp.x, c + d2 * vp.x]), Color(K.TEAL, 0.05 * e))
	var w := 600.0
	var h := _card_h()
	var r := Rect2(c - Vector2(w, h) * 0.5 + Vector2(0, (1.0 - e) * 40.0), Vector2(w, h))
	K.plate(_c, K.cut_rect(r, [24, 6, 24, 6]), Color(0.06, 0.14, 0.15, 0.97), Color(0.03, 0.06, 0.08, 0.97), K.TEAL, 4.0, 3.0, e)
	for p: Vector2 in [r.position + Vector2(16, 16), Vector2(r.end.x - 16, r.position.y + 16), r.end - Vector2(16, 16), Vector2(r.position.x + 16, r.end.y - 16)]:
		K.bolt(_c, p, 3.0, e)
	# header ribbon
	var hw := K.text_w(K.display(), _title, 54) + 90.0
	var hr := Rect2(Vector2(c.x - hw * 0.5, r.position.y - 30), Vector2(hw, 74))
	K.plate(_c, K.skew_rect(hr, 16), K.TEAL.darkened(0.1), K.TEAL.darkened(0.6), K.WHITE, 4.0, 2.5, e)
	K.text(_c, K.display(), Vector2(c.x, hr.position.y + 54), _title, 54, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1, e)
	K.text(_c, K.body(), Vector2(c.x, r.position.y + 78), _sub, 16, K.TEAL.lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER, 3, e)
	var top := r.position.y + 112.0
	if _extra.has("stars"):
		# three big stars slam in one by one
		for i in 3:
			var st := clampf((_t - 0.35 - i * 0.22) / 0.18, 0.0, 1.0)
			var got: bool = i < int(_extra.stars)
			var sc := lerpf(1.8, 1.0, st) if got else 1.0
			var sa := st if got else 0.9 * e
			_star(Vector2(c.x - 70 + i * 70, top + 22), 24.0 * sc, K.AMBER if got else Color(0.2, 0.22, 0.26), sa)
		top += 58.0
	# stats count in one by one
	for i in _stats.size():
		var sa := clampf((_t - 0.4 - i * 0.18) / 0.2, 0.0, 1.0)
		var y := top + i * 46.0
		var sr := Rect2(Vector2(r.position.x + 40, y), Vector2(w - 80, 38))
		K.plate(_c, K.cut_rect(sr, [8, 0, 8, 0]), Color(K.INK, 0.55), Color(K.INK, 0.55), Color(K.TEAL, 0.4), 2.0, 1.5, sa)
		K.text(_c, K.body(), Vector2(sr.position.x + 18, y + 25), str(_stats[i][0]), 16, K.BRASS.lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT, 3, sa)
		K.text(_c, K.display(), Vector2(sr.end.x - 18, y + 29), str(_stats[i][1]), 28, K.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, -1, sa)
	if _extra.has("bond_to"):
		var by := top + _stats.size() * 46.0 + 8.0
		var ba := clampf((_t - 1.0) / 0.3, 0.0, 1.0)
		var f := clampf((_t - 1.3) / 1.1, 0.0, 1.0)
		f = 1.0 - pow(1.0 - f, 3.0)
		var b0: float = _extra.bond_from
		var b1: float = _extra.bond_to
		var cur := lerpf(b0, b1, f)
		K.text(_c, K.body(), Vector2(r.position.x + 44, by + 14), "GRUB BOND", 14, K.VIOLET_HOT, HORIZONTAL_ALIGNMENT_LEFT, 3, ba)
		K.text(_c, K.display(), Vector2(r.end.x - 44, by + 18), "%d%%" % int(floor(cur)), 30, K.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, -1, ba)
		var br := Rect2(Vector2(r.position.x + 44, by + 26), Vector2(w - 88, 16))
		K.cell_bg(_c, br, 5.0, Color(0, 0, 0, 0.7 * ba))
		K.cell_fill(_c, br, 5.0, Color(K.VIOLET, ba), cur / 100.0)
		# the 50% mark where the Burst unlocks
		var mx := br.position.x + br.size.x * 0.5
		_c.draw_line(Vector2(mx, br.position.y - 4), Vector2(mx, br.end.y + 4), Color(K.AMBER, ba), 2.0)
		K.text(_c, K.body(), Vector2(r.position.x + 44, by + 64), "+%d%% BOND    +%d BOND POINTS" % [int(b1 - b0), int(_extra.get("bp", 0))], 14,
				K.CYAN, HORIZONTAL_ALIGNMENT_LEFT, 3, clampf((_t - 2.0) / 0.3, 0.0, 1.0))
	K.guppy(_c, Vector2(r.end.x - 40, r.position.y + 70), 0.9, _t, 1.0, e)


func _card_h() -> float:
	var h := 150.0 + _stats.size() * 46.0 + 70.0
	if _extra.has("stars"):
		h += 58.0
	if _extra.has("bond_to"):
		h += 84.0
	return h


func _star(c: Vector2, r: float, col: Color, a: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2.from_angle(-PI / 2 + i * TAU / 10.0) * rr)
	_c.draw_colored_polygon(K.grow(pts, 3.0), Color(K.INK, a))
	_c.draw_colored_polygon(pts, Color(col, a))
