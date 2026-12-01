class_name TouchControls
extends Control
## On-screen controls for iPhone.
## Left side: floating joystick. Right side: drag to look.
## Buttons: FIRE (also drags to look), JUMP, POWER.

const JOY_R := 85.0

var move_vector := Vector2.ZERO
var fire_held := false
var power_ratio := 0.0
var guppy_loaded := true

var _look := Vector2.ZERO
var _jump := false
var _power := false
var _joy_index := -1
var _joy_center := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _look_index := -1
var _fire_index := -1
var _pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func fire_pos() -> Vector2:
	return Vector2(size.x - 150, size.y - 135)


func jump_pos() -> Vector2:
	return Vector2(size.x - 285, size.y - 70)


func power_pos() -> Vector2:
	return Vector2(size.x - 110, size.y - 285)


func joy_home() -> Vector2:
	return Vector2(165, size.y - 150)


func consume_look() -> Vector2:
	var d := _look
	_look = Vector2.ZERO
	return d


func consume_jump() -> bool:
	var j := _jump
	_jump = false
	return j


func consume_power() -> bool:
	var p := _power
	_power = false
	return p


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			var p := t.position
			if p.distance_to(fire_pos()) < 80:
				_fire_index = t.index
				fire_held = true
			elif p.distance_to(jump_pos()) < 52:
				_jump = true
			elif p.distance_to(power_pos()) < 60:
				_power = true
			elif p.x < size.x * 0.42 and _joy_index == -1:
				_joy_index = t.index
				_joy_center = p
				_joy_pos = p
			elif _look_index == -1:
				_look_index = t.index
		else:
			if t.index == _joy_index:
				_joy_index = -1
				move_vector = Vector2.ZERO
			if t.index == _look_index:
				_look_index = -1
			if t.index == _fire_index:
				_fire_index = -1
				fire_held = false
	elif e is InputEventScreenDrag:
		var dr := e as InputEventScreenDrag
		if dr.index == _joy_index:
			_joy_pos = dr.position
			var v := (_joy_pos - _joy_center) / JOY_R
			if v.length() > 1.0:
				_joy_center = _joy_pos - v.normalized() * JOY_R
				v = v.normalized()
			move_vector = v
		elif dr.index == _look_index or dr.index == _fire_index:
			_look += dr.relative


func _process(dt: float) -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	_pulse += dt
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	# Joystick
	var c := _joy_center if _joy_index != -1 else joy_home()
	var k := _joy_pos if _joy_index != -1 else joy_home()
	draw_circle(c, JOY_R, Color(0.05, 0.08, 0.18, 0.35))
	draw_arc(c, JOY_R, 0, TAU, 48, Color(0.5, 0.8, 1.0, 0.45), 3.0, true)
	draw_circle(k, 36, Color(0.55, 0.85, 1.0, 0.55))
	draw_arc(k, 36, 0, TAU, 32, Color(1, 1, 1, 0.6), 2.0, true)

	# FIRE
	var fp := fire_pos()
	var fire_col := Color(0.72, 0.25, 1.0, 0.85 if guppy_loaded else 0.35)
	draw_circle(fp, 72, Color(0.08, 0.03, 0.14, 0.55))
	draw_arc(fp, 72, 0, TAU, 48, fire_col, 5.0, true)
	if fire_held:
		draw_circle(fp, 62, Color(0.72, 0.25, 1.0, 0.3))
	_label(font, fp, "FIRE", 24, Color(1, 1, 1, 0.95))

	# JUMP
	var jp := jump_pos()
	draw_circle(jp, 44, Color(0.05, 0.08, 0.18, 0.45))
	draw_arc(jp, 44, 0, TAU, 40, Color(0.5, 0.8, 1.0, 0.6), 3.0, true)
	_label(font, jp, "JUMP", 16, Color(1, 1, 1, 0.9))

	# POWER: ring fills up as the meter charges
	var pp := power_pos()
	var ready := power_ratio >= 1.0
	var pc := Color(1.0, 0.55, 1.0) if ready else Color(0.72, 0.25, 1.0)
	var r := 52.0
	if ready:
		r += sin(_pulse * 8.0) * 4.0
		draw_circle(pp, r + 10, Color(0.85, 0.3, 1.0, 0.25))
	draw_circle(pp, r, Color(0.08, 0.03, 0.14, 0.55))
	draw_arc(pp, r, 0, TAU, 40, Color(1, 1, 1, 0.15), 5.0, true)
	if power_ratio > 0.0:
		draw_arc(pp, r, -PI / 2, -PI / 2 + TAU * clampf(power_ratio, 0, 1), 48, pc, 6.0, true)
	_label(font, pp, "POWER", 15, Color(1, 1, 1, 0.95 if ready else 0.6))


func _label(font: Font, center: Vector2, text: String, fs: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := center + Vector2(-w * 0.5, fs * 0.35)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.6))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
