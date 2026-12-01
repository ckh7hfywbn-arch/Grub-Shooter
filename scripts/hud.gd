class_name Hud
extends Control
## Health, power meter, Raider health, crosshair, and big on-screen messages.

var health := 1.0
var power := 0.0
var enemy := -1.0
var enemy_name := "GRUB GRABBER RAIDER"

var _hurt := 0.0
var _pulse := 0.0
var _msg := ""
var _msg_t := 0.0
var _msg_col := Color.WHITE
var _hint := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func show_msg(text: String, secs: float = 2.5, col: Color = Color.WHITE) -> void:
	_msg = text
	_msg_t = secs
	_msg_col = col


func set_hint(text: String) -> void:
	_hint = text


func hurt() -> void:
	_hurt = 1.0


func _process(dt: float) -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	_hurt = maxf(_hurt - dt * 1.8, 0.0)
	_pulse += dt
	_msg_t -= dt
	queue_redraw()


func _bar(r: Rect2, v: float, col: Color) -> void:
	draw_rect(r.grow(3), Color(0, 0, 0, 0.55))
	draw_rect(r, Color(0.05, 0.07, 0.14, 0.8))
	var fill := Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y))
	draw_rect(fill, col)
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, r.size.y * 0.35)), Color(1, 1, 1, 0.18))


func _text(pos: Vector2, text: String, fs: int, col: Color, centered: bool = false) -> void:
	var font := ThemeDB.fallback_font
	var p := pos
	if centered:
		p.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, max(4, fs / 5), Color(0, 0, 0, 0.75))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw() -> void:
	var s := size
	if _hurt > 0.0:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.8, 0.05, 0.1, _hurt * 0.28))

	# Health
	_text(Vector2(30, 36), "HEALTH", 16, Color(0.75, 0.9, 1.0))
	var hc := Color(0.25, 0.95, 0.75) if health > 0.3 else Color(1.0, 0.35, 0.3)
	_bar(Rect2(30, 44, 250, 16), health, hc)

	# Power meter
	var pw := 340.0
	var r := Rect2((s.x - pw) * 0.5, s.y - 40, pw, 16)
	var pc := Color(0.72, 0.25, 1.0)
	if power >= 1.0:
		pc = pc.lerp(Color(1.0, 0.8, 1.0), (sin(_pulse * 9.0) + 1.0) * 0.3)
	_bar(r, power, pc)
	for i in range(1, 10):
		var x := r.position.x + r.size.x * i / 10.0
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0, 0, 0, 0.4), 2)
	var ptxt := "POWER MOVE READY" if power >= 1.0 else "POWER"
	_text(Vector2(s.x * 0.5, r.position.y - 8), ptxt, 16, Color(0.9, 0.75, 1.0), true)

	# Raider health
	if enemy >= 0.0:
		var er := Rect2((s.x - 380) * 0.5, 44, 380, 14)
		_text(Vector2(s.x * 0.5, 36), enemy_name, 16, Color(1.0, 0.65, 0.3), true)
		_bar(er, enemy, Color(1.0, 0.5, 0.15))

	# Crosshair
	var c := s * 0.5
	var cc := Color(1, 1, 1, 0.85)
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_line(c + d * 7, c + d * 15, Color(0, 0, 0, 0.5), 4)
		draw_line(c + d * 7, c + d * 15, cc, 2)
	draw_circle(c, 2.2, Color(0.85, 0.5, 1.0))

	# Message
	if _msg_t > 0.0 and _msg != "":
		var a := clampf(_msg_t * 2.0, 0.0, 1.0)
		var col := _msg_col
		col.a = a
		_text(Vector2(s.x * 0.5, s.y * 0.3), _msg, 40, col, true)

	if _hint != "":
		_text(Vector2(s.x * 0.5, 86), _hint, 18, Color(0.85, 0.92, 1.0, 0.9), true)
