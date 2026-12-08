class_name TouchControls
extends Control
## On-screen controls for iPhone, styled like the rest of the gear.
## Left side: floating joystick. Right side: drag to look.
## Buttons: FIRE (you can also drag it to aim), JUMP, POWER.

const K := preload("res://scripts/ui/ui_kit.gd")
const JOY_R := 85.0
const FIRE_R := 72.0
const JUMP_R := 44.0
const POWER_R := 52.0

var player: Player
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
## Last known position of every finger. Look deltas are worked out from these
## per finger, and a sudden huge jump (a browser hiccup or a finger the
## browser mixed up) is ignored instead of spinning the camera.
var _last_pos := {}
const MAX_STEP := 90.0

var _t := 0.0
var _fire_flash := 0.0
var _fire_spin := 0.0
var _press_fire := 0.0
var _press_jump := 0.0
var _press_power := 0.0
var _holster := false
var _view := false
var _press_view := 0.0
var _drop := false
var _press_holster := 0.0
var _press_drop := 0.0
const SMALL_R := 32.0
var _power_flash := 0.0
var _was_loaded := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func fire_pos() -> Vector2:
	return UiLayout.fire_pos(size)


func jump_pos() -> Vector2:
	return UiLayout.jump_pos(size)


func power_pos() -> Vector2:
	return UiLayout.power_pos(size)


func joy_home() -> Vector2:
	return UiLayout.joy_home(size)


func consume_look() -> Vector2:
	var d := _look
	_look = Vector2.ZERO
	return d


func consume_jump() -> bool:
	var j := _jump
	_jump = false
	return j


func flash_power() -> void:
	_power_flash = 2.4


func consume_view() -> bool:
	var v := _view
	_view = false
	return v


func consume_holster() -> bool:
	var h := _holster
	_holster = false
	return h


func consume_drop() -> bool:
	var d := _drop
	_drop = false
	return d


func _ks() -> float:
	return GameSettings.touch_scale()


func _carrying() -> bool:
	return player != null and player.carried != null


func consume_power() -> bool:
	var p := _power
	_power = false
	return p


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			_last_pos[t.index] = t.position
		else:
			_last_pos.erase(t.index)
		if t.pressed and not t.canceled:
			var p := t.position
			var ks := _ks()
			if p.distance_to(UiLayout.view_pos(size)) < (SMALL_R + 8) * ks and player:
				_view = true
				_press_view = 1.0
			elif p.distance_to(UiLayout.holster_pos(size)) < (SMALL_R + 8) * ks and player and player.armed and not player.holster_locked:
				_holster = true
				_press_holster = 1.0
			elif _carrying() and p.distance_to(UiLayout.drop_pos(size)) < (SMALL_R + 8) * ks:
				_drop = true
				_press_drop = 1.0
			elif p.distance_to(fire_pos()) < (FIRE_R + 10) * ks:
				_fire_index = t.index
				fire_held = true
			elif p.distance_to(jump_pos()) < (JUMP_R + 8) * ks:
				_jump = true
				_press_jump = 1.0
			elif p.distance_to(power_pos()) < (POWER_R + 8) * ks and (player == null or player.burst_unlocked):
				_power = true
				_press_power = 1.0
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
			var step: Vector2 = dr.position - _last_pos.get(dr.index, dr.position)
			if step.length() < MAX_STEP * _ks():
				_look += step
		_last_pos[dr.index] = dr.position


func _process(dt: float) -> void:
	# cutscenes, dialogue and menus freeze the player: hide the thumb controls
	var show := player == null or not player.frozen
	if visible != show:
		visible = show
		if not show:
			move_vector = Vector2.ZERO
			fire_held = false
			_joy_index = -1
			_look_index = -1
			_fire_index = -1
	position = Vector2.ZERO
	size = get_viewport_rect().size
	_t += dt
	_fire_flash = maxf(_fire_flash - dt * 3.5, 0.0)
	_fire_spin = move_toward(_fire_spin, 0.0, dt * 6.0)
	_press_fire = move_toward(_press_fire, 1.0 if fire_held else 0.0, dt * 14.0)
	_press_jump = maxf(_press_jump - dt * 5.0, 0.0)
	_press_power = maxf(_press_power - dt * 4.0, 0.0)
	_press_holster = maxf(_press_holster - dt * 5.0, 0.0)
	_press_view = maxf(_press_view - dt * 5.0, 0.0)
	_power_flash = maxf(_power_flash - dt, 0.0)
	_press_drop = maxf(_press_drop - dt * 5.0, 0.0)
	if _was_loaded and not guppy_loaded:
		_fire_flash = 1.0
		_fire_spin = 1.0
	_was_loaded = guppy_loaded
	queue_redraw()


func _scaled(center: Vector2, s: float) -> void:
	var k := s * _ks()
	draw_set_transform(center * (1.0 - k), 0.0, Vector2(k, k))


# ================================================================ draw

func _draw() -> void:
	_draw_joystick()
	_draw_jump(jump_pos())
	if player == null or player.burst_unlocked:
		if _power_flash > 0.0:
			var pc := power_pos()
			var f := 1.0 - fmod(_power_flash, 0.8) / 0.8
			draw_arc(pc, POWER_R * (1.0 + f * 1.4), 0, TAU, 40, Color(K.VIOLET_HOT, (1.0 - f) * 0.9), 6.0, true)
			draw_circle(pc, POWER_R + 22, Color(K.VIOLET, 0.25 * clampf(_power_flash, 0.0, 1.0)))
		_draw_power(power_pos())
	_draw_fire(fire_pos())
	if player and player.armed and not player.holster_locked:
		_draw_small(UiLayout.holster_pos(size), "DRAW" if not player.drawn else "HOLSTER", _press_holster, K.VIOLET)
	if player:
		_draw_small(UiLayout.view_pos(size), "1ST" if player.third_person else "3RD", _press_view, K.TEAL)
	if _carrying():
		_draw_small(UiLayout.drop_pos(size), "DROP", _press_drop, K.AMBER)


func _draw_small(c: Vector2, label: String, press: float, col: Color) -> void:
	_scaled(c, 1.0 - 0.1 * press)
	var hex := K.ngon(c, SMALL_R, 6, PI / 6)
	K.plate(self, hex, Color(K.MIDNIGHT_HI, 0.85).lerp(Color(col.darkened(0.3), 0.9), press),
			Color(K.MIDNIGHT, 0.85), col.darkened(0.2), 3.0, 2.0)
	K.text(self, K.display(), c + Vector2(0, 7), label, 15 if label.length() > 4 else 19, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 3)
	draw_set_transform(Vector2.ZERO)


func _draw_joystick() -> void:
	var active := _joy_index != -1
	var c := _joy_center if active else joy_home()
	var k := _joy_pos if active else joy_home()
	var a := 1.0 if active else 0.6
	draw_circle(c, JOY_R, Color(K.MIDNIGHT, 0.22 * a))
	draw_arc(c, JOY_R, 0, TAU, 56, Color(K.INK, 0.45 * a), 6.0, true)
	draw_arc(c, JOY_R, 0, TAU, 56, Color(K.CYAN, 0.32 * a), 2.0, true)
	draw_arc(c, JOY_R - 10, 0, TAU, 48, Color(1, 1, 1, 0.06 * a), 1.0, true)
	for i in 8:
		var d := Vector2.from_angle(i * TAU / 8.0)
		var lw := 3.0 if i % 2 == 0 else 1.5
		draw_line(c + d * (JOY_R - 9), c + d * (JOY_R - 2), Color(K.CYAN, 0.45 * a), lw)
	if active and move_vector.length() > 0.15:
		var ang := move_vector.angle()
		draw_arc(c, JOY_R, ang - 0.45, ang + 0.45, 16, Color(K.VIOLET_HOT, 0.85), 5.0, true)
	# knob
	var knob := K.ngon(k, 31, 8, PI / 8)
	K.plate(self, knob, Color(K.GUNMETAL.lightened(0.1), 0.85), Color(K.GUNMETAL_DK, 0.85),
			K.GUNMETAL, 3.0, 2.0, 0.75 * a + 0.1)
	draw_circle(k, 14, Color(K.INK, 0.7 * a))
	draw_circle(k, 11, Color(K.MIDNIGHT_HI, 0.9 * a))
	draw_circle(k, 5, Color(K.VIOLET_HOT, 0.9 * a))


func _draw_fire(c: Vector2) -> void:
	var loaded := guppy_loaded
	var press := _press_fire
	_scaled(c, 1.0 - 0.08 * press)
	if loaded:
		var g := 0.18 + 0.08 * sin(_t * 2.5)
		draw_arc(c, FIRE_R + 6, 0, TAU, 56, Color(K.VIOLET, g), 10.0, true)
	var rot := _t * 0.15 + _fire_spin * 0.9
	var gear := K.gear(c, FIRE_R - 6, FIRE_R + 2, 14, rot)
	K.plate(self, gear, Color(K.GUNMETAL.lightened(0.05), 0.92), Color(K.GUNMETAL_DK, 0.92),
			K.GUNMETAL, 3.5, 1.5)
	var face := K.ngon(c, FIRE_R - 14, 8, PI / 8)
	var ftop := K.MIDNIGHT_HI.lerp(K.VIOLET.darkened(0.4), press * 0.8)
	K.plate(self, face, Color(ftop, 0.95), Color(K.MIDNIGHT, 0.95), K.BRASS, 3.0, 2.5)
	for i in 4:
		K.bolt(self, c + Vector2.from_angle(PI / 8 + i * PI / 2) * (FIRE_R - 22), 2.6)
	if not loaded and player:
		var prog := player.guppy_return_progress()
		draw_arc(c, FIRE_R - 14, -PI / 2, -PI / 2 + TAU * prog, 48, Color(K.CYAN, 0.9), 4.0, true)
	var ia := 1.0 if loaded else 0.4
	K.icon(self, "blaster", c + Vector2(0, -12), 50, K.GUNMETAL.lightened(0.45), ia)
	K.text(self, K.display(), c + Vector2(0, 32), "FIRE", 28, K.WHITE if loaded else Color(0.7, 0.7, 0.8),
			HORIZONTAL_ALIGNMENT_CENTER, -1, ia)
	draw_set_transform(Vector2.ZERO)
	if _fire_flash > 0.0:
		var f := 1.0 - _fire_flash
		draw_arc(c, FIRE_R + f * 34.0, 0, TAU, 56, Color(K.VIOLET_HOT, _fire_flash), 6.0 * _fire_flash + 1.0, true)
		draw_circle(c, FIRE_R - 16, Color(1, 1, 1, _fire_flash * 0.25))


func _draw_jump(c: Vector2) -> void:
	var p := _press_jump
	_scaled(c, 1.0 - 0.1 * p)
	var hex := K.ngon(c, JUMP_R, 6, 0.0)
	K.plate(self, hex, Color(K.GUNMETAL, 0.85).lerp(Color(K.CYAN.darkened(0.4), 0.9), p),
			Color(K.GUNMETAL_DK, 0.85), K.BRASS, 3.0, 2.0)
	draw_colored_polygon(K.ngon(c, JUMP_R - 9, 6, 0.0), Color(K.MIDNIGHT, 0.6))
	K.icon(self, "jump", c + Vector2(0, -5), 30, K.CYAN)
	K.text(self, K.body(), c + Vector2(0, 26), "JUMP", 11, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 3)
	draw_set_transform(Vector2.ZERO)


func _draw_power(c: Vector2) -> void:
	var ready := power_ratio >= 1.0
	var p := _press_power
	var pulse := 0.5 + 0.5 * sin(_t * 7.0)
	_scaled(c, (1.0 - 0.1 * p) * (1.0 + (0.04 * pulse if ready else 0.0)))
	if ready:
		draw_circle(c, POWER_R + 18, Color(K.VIOLET, 0.12 + 0.12 * pulse))
		for i in 12:
			var a0 := _t * 1.6 + i * TAU / 12.0
			draw_arc(c, POWER_R + 13, a0, a0 + 0.3, 6, Color(K.VIOLET_HOT, 0.9), 3.0, true)
	var segs := 12
	var filled := power_ratio * segs
	for i in segs:
		var a0 := -PI / 2 + i * TAU / segs + 0.05
		var a1 := a0 + TAU / segs - 0.1
		draw_arc(c, POWER_R + 5, a0, a1, 6, Color(K.INK, 0.8), 7.0, true)
		var f := clampf(filled - i, 0.0, 1.0)
		if f > 0.0:
			var col := K.VIOLET.lerp(K.CYAN, float(i) / segs)
			if ready:
				col = col.lerp(K.WHITE, 0.3 * pulse)
			draw_arc(c, POWER_R + 5, a0, lerpf(a0, a1, f), 6, col, 4.0, true)
	var hex := K.ngon(c, POWER_R - 2, 6, PI / 6)
	var top := K.VIOLET.darkened(0.25) if ready else K.MIDNIGHT_HI
	var bot := K.VIOLET.darkened(0.65) if ready else K.MIDNIGHT
	K.plate(self, hex, Color(top, 0.95), Color(bot, 0.95), K.VIOLET_HOT if ready else K.GUNMETAL, 3.5, 2.5)
	if ready:
		K.icon(self, "power", c + Vector2(0, -8), 34, K.WHITE)
		K.text(self, K.display(), c + Vector2(0, 26), "POWER", 20, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		K.icon(self, "power", c + Vector2(0, -12), 26, K.GUNMETAL.lightened(0.35), 0.8)
		K.text(self, K.body(), c + Vector2(0, 12), "%d%%" % int(power_ratio * 100.0), 14,
				Color(0.8, 0.72, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 3)
		K.text(self, K.body(), c + Vector2(0, 28), "POWER", 10, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 3)
	draw_set_transform(Vector2.ZERO)
