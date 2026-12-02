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
func results(title: String, sub: String, stats: Array) -> void:
	_mode = "results"
	_t = 0.0
	_title = title
	_sub = sub
	_stats = stats
	_c.mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_btn.visible = false
	await get_tree().create_timer(0.9).timeout
	_btn.visible = true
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
		var h := 150.0 + _stats.size() * 46.0 + 70.0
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
	_c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.12, 0.0, 0.02, 0.62 * a))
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
	K.text(_c, K.body(), Vector2(c.x, c.y + 92), _line, 20, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 4, la)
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
	var w := 560.0
	var h := 150.0 + _stats.size() * 46.0 + 70.0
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
	# stats count in one by one
	for i in _stats.size():
		var sa := clampf((_t - 0.4 - i * 0.18) / 0.2, 0.0, 1.0)
		var y := r.position.y + 112 + i * 46.0
		var sr := Rect2(Vector2(r.position.x + 40, y), Vector2(w - 80, 38))
		K.plate(_c, K.cut_rect(sr, [8, 0, 8, 0]), Color(K.INK, 0.55), Color(K.INK, 0.55), Color(K.TEAL, 0.4), 2.0, 1.5, sa)
		K.text(_c, K.body(), Vector2(sr.position.x + 18, y + 25), str(_stats[i][0]), 16, K.BRASS.lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT, 3, sa)
		K.text(_c, K.display(), Vector2(sr.end.x - 18, y + 29), str(_stats[i][1]), 28, K.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, -1, sa)
	K.guppy(_c, Vector2(r.end.x - 40, r.position.y + 70), 0.9, _t, 1.0, e)
