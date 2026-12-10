class_name Hud
extends Control
## Grub Shooter HUD. Drawn by hand with UiKit so it reads like gear built in
## Ryder's workshop: riveted plates, brass, ink outlines, glowing Grub energy.
##
## Layout: vitals top-left (+ quick-use chip), Raider plate top-center,
## objective top-right (story_ui), and one bottom-center rig read left to right:
## weapon module (blaster, mod sockets, capsules) > Guppy's chamber (the shot)
## > Obsidian reactor (the power move). Banners upper-middle, item toasts on
## the right edge. The middle of the screen stays clear for aiming.

const K := preload("res://scripts/ui/ui_kit.gd")

var main: Node
var player: Player

# --- values set by gameplay (0..1)
var health := 1.0
var power := 0.0
var power_charge := 0.0   # Obsidian Burst wind-up, 0..1
var _unlock := 0.0
var enemy := -1.0
var enemy_name := "GRUB GRABBER RAIDER"

# --- animation state
var _t := 0.0
var _health_trail := 1.0
var _hurt := 0.0
var _power_shown := 0.0
var _burst := 0.0
var _ready_callout := 0.0
var _was_ready := false

var _enemy_state := "hidden"   # hidden, intro, active, defeat, outro
var _enemy_t := 0.0
var _enemy_trail := 1.0
var _enemy_hit := 0.0
var _enemy_last := 1.0

var _guppy_prev := true
var _launch_t := 9.0
var _lock_t := 9.0
var _clamp := 1.0

var _banners: Array[Dictionary] = []
var _hint_cur := ""
var _hint_next := ""
var _hint_a := 0.0

var _parts: Array[Dictionary] = []
var _stack_bottom := 0.0
var _hitmark := 0.0
var _hitmark_power := false
var _numbers: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _toasts: Array[Dictionary] = []   # item acquired: {id, n, t}
var _heal := 0.0
var quick_rect := Rect2()             # the quick-use chip (touch taps it)
var pack_rect := Rect2()              # the touch pack button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


# ================================================================ API

## "Item acquired" card on the right edge. Repeats of the same item merge.
func item_toast(id: String, n: int) -> void:
	if not Items.exists(id):
		return
	for q: Dictionary in _toasts:
		if q.id == id and float(q.t) < 1.6:
			q["n"] = int(q.n) + n
			q["t"] = minf(float(q.t), 0.3)
			q["bump"] = 1.0
			return
	_toasts.append({"id": id, "n": n, "t": 0.0, "bump": 0.0})
	MenuScreen.ui("reward")
	if _toasts.size() > 4:
		_toasts.pop_front()


func heal_flash() -> void:
	_heal = 1.0

func banner(title: String, sub: String = "", style: String = "zone", dur: float = 2.6) -> void:
	_banners.append({"title": title, "sub": sub, "style": style, "dur": dur, "t": 0.0})
	# Big events cut the line instead of waiting
	if _banners.size() > 1 and style in ["power", "alert", "victory"]:
		var cur: Dictionary = _banners[0]
		cur["t"] = maxf(cur["t"], cur["dur"] - 0.2)


## Older call sites still work.
func show_msg(text: String, secs: float = 2.5, _col: Color = Color.WHITE) -> void:
	banner(text, "", "zone", secs)


func set_hint(text: String) -> void:
	_hint_next = text


func hurt() -> void:
	_hurt = 1.0


func enemy_engage() -> void:
	if _enemy_state in ["intro", "active"]:
		return
	_enemy_state = "intro"
	_enemy_t = 0.0
	_enemy_trail = enemy
	_enemy_last = enemy


func enemy_defeated() -> void:
	_enemy_state = "defeat"
	_enemy_t = 0.0
	enemy = 0.0


func enemy_reset() -> void:
	_enemy_state = "hidden"
	enemy = -1.0


## Hit confirmation around the crosshair.
func hitmark(is_power: bool = false) -> void:
	_hitmark = 1.0
	_hitmark_power = is_power


## Damage that pops off the target and floats up.
func damage_number(world_pos: Vector3, amount: float, big: bool = false) -> void:
	_numbers.append({"p": world_pos, "n": int(round(amount)), "big": big, "t": 0.0,
			"dx": _rng.randf_range(-30, 30)})
	if _numbers.size() > 8:
		_numbers.pop_front()


func power_ready() -> void:
	_ready_callout = 2.4


## The power move just unlocked: the reactor lights up with a starburst.
func unlock_flash() -> void:
	_unlock = 2.6
	if main and main.touch:
		main.touch.flash_power()


func power_burst() -> void:
	_burst = 1.0
	_ready_callout = 0.0
	banner("OBSIDIAN BURST!", "Guppy goes full glass", "power", 1.5)
	var c := size * 0.5
	for i in 22:
		var a := TAU * i / 22.0 + _rng.randf_range(-0.1, 0.1)
		_spark(c + Vector2.from_angle(a) * 40.0, Vector2.from_angle(a) * _rng.randf_range(500, 900),
				K.VIOLET_HOT if i % 2 == 0 else K.CYAN, _rng.randf_range(4, 8), 0.5, "shard")


# ================================================================ update

func _process(dt: float) -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	_t += dt
	_hurt = maxf(_hurt - dt * 1.6, 0.0)
	_burst = maxf(_burst - dt * 1.4, 0.0)
	_unlock = maxf(_unlock - dt, 0.0)
	_ready_callout = maxf(_ready_callout - dt, 0.0)
	_enemy_hit = maxf(_enemy_hit - dt * 3.0, 0.0)
	_hitmark = maxf(_hitmark - dt * 4.0, 0.0)
	for i in range(_numbers.size() - 1, -1, -1):
		_numbers[i]["t"] += dt
		if _numbers[i]["t"] > 0.9:
			_numbers.remove_at(i)

	# trailing bars: the white chunk catches up after a beat
	if health > _health_trail:
		_health_trail = health
	else:
		_health_trail = move_toward(_health_trail, health, dt * (0.15 if _hurt > 0.5 else 0.6))
	if _burst > 0.0:
		_power_shown = move_toward(_power_shown, power, dt * 2.5)
	else:
		_power_shown = move_toward(_power_shown, power, dt * 1.6)
	var ready := power >= 1.0
	if ready and not _was_ready:
		power_ready()
	_was_ready = ready

	_update_enemy(dt)
	_update_guppy(dt)
	_update_banners(dt)
	_update_hint(dt)
	_update_parts(dt)
	_heal = maxf(_heal - dt * 1.4, 0.0)
	for i in range(_toasts.size() - 1, -1, -1):
		_toasts[i]["t"] = float(_toasts[i].t) + dt
		_toasts[i]["bump"] = maxf(float(_toasts[i].get("bump", 0.0)) - dt * 4.0, 0.0)
		if float(_toasts[i].t) > TOAST_LIFE:
			_toasts.remove_at(i)
	queue_redraw()


func _update_enemy(dt: float) -> void:
	_enemy_t += dt
	if enemy >= 0.0 and enemy < _enemy_last - 0.001:
		_enemy_hit = 1.0
	if enemy >= 0.0:
		_enemy_last = enemy
	if _enemy_state == "intro" and _enemy_t > 0.5:
		_enemy_state = "active"
	if _enemy_state == "defeat" and _enemy_t > 2.4:
		_enemy_state = "outro"
		_enemy_t = 0.0
	if _enemy_state == "outro" and _enemy_t > 0.45:
		_enemy_state = "hidden"
		enemy = -1.0
	var target := maxf(enemy, 0.0)
	if target > _enemy_trail:
		_enemy_trail = target
	else:
		_enemy_trail = move_toward(_enemy_trail, target, dt * (0.12 if _enemy_hit > 0.4 else 0.7))


func _update_guppy(dt: float) -> void:
	_launch_t += dt
	_lock_t += dt
	if player == null:
		return
	var ready := player.guppy_ready
	if _guppy_prev and not ready:
		_launch_t = 0.0
	elif not _guppy_prev and ready:
		_lock_t = 0.0
		var c := _chamber_center()
		for i in 16:
			var a := TAU * i / 16.0
			_spark(c + Vector2.from_angle(a) * 20.0, Vector2.from_angle(a) * _rng.randf_range(90, 180),
					K.CYAN if i % 2 == 0 else K.VIOLET_HOT, _rng.randf_range(2, 3.5), 0.35)
	_guppy_prev = ready
	_clamp = move_toward(_clamp, 1.0 if ready else 0.0, dt * (9.0 if ready else 5.0))
	if not ready and _launch_t > 0.15 and _rng.randf() < dt * 30.0:
		# energy pulled back into the empty chamber
		var c := _chamber_center()
		var a := _rng.randf() * TAU
		var p := c + Vector2.from_angle(a) * 46.0
		_spark(p, (c - p) * 2.6, K.CYAN, 2.0, 0.38)


func _update_banners(dt: float) -> void:
	if _banners.is_empty():
		return
	var b: Dictionary = _banners[0]
	b["t"] += dt
	if b["t"] >= b["dur"]:
		_banners.pop_front()


func _update_hint(dt: float) -> void:
	if _hint_next != _hint_cur:
		_hint_a = move_toward(_hint_a, 0.0, dt * 5.0)
		if _hint_a <= 0.0:
			_hint_cur = _hint_next
	elif _hint_cur != "":
		var target := 0.0 if not _banners.is_empty() else 1.0
		_hint_a = move_toward(_hint_a, target, dt * 4.0)


func _spark(p: Vector2, v: Vector2, col: Color, sz: float, life: float, kind: String = "dot") -> void:
	if _parts.size() > 140:
		return
	_parts.append({"p": p, "v": v, "c": col, "s": sz, "l": life, "m": life, "k": kind})


func _update_parts(dt: float) -> void:
	for i in range(_parts.size() - 1, -1, -1):
		var q: Dictionary = _parts[i]
		q["l"] -= dt
		if q["l"] <= 0.0:
			_parts.remove_at(i)
			continue
		q["p"] += q["v"] * dt
		q["v"] *= 1.0 - minf(dt * 3.0, 0.9)


# ================================================================ draw

func _draw() -> void:
	var ins := UiLayout.insets(size)
	_draw_vignettes()
	_draw_numbers()
	_draw_crosshair()
	_draw_hitmark()
	_draw_health(Vector2(ins.x, ins.y))
	_draw_rig(UiLayout.rig_rect(size))
	var hint_y := ins.y + 8.0
	if _enemy_state != "hidden":
		hint_y = _draw_enemy(ins.y) + 10.0
	_stack_bottom = hint_y
	_draw_hint(hint_y)
	_draw_banner()
	_draw_ready_callout()
	_draw_quick(Vector2(ins.x, ins.y + 78))
	_draw_toasts()
	_draw_parts()


# ---------------------------------------------------------------- overlays

func _edge(col: Color, a: float, depth: float) -> void:
	if a <= 0.004:
		return
	var w := size.x
	var h := size.y
	var d := depth * h
	var on := Color(col, a)
	var off := Color(col, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, d), Vector2(0, d)]),
			PackedColorArray([on, on, off, off]))
	draw_polygon(PackedVector2Array([Vector2(0, h - d), Vector2(w, h - d), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([off, off, on, on]))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(d * 1.3, 0), Vector2(d * 1.3, h), Vector2(0, h)]),
			PackedColorArray([on, off, off, on]))
	draw_polygon(PackedVector2Array([Vector2(w - d * 1.3, 0), Vector2(w, 0), Vector2(w, h), Vector2(w - d * 1.3, h)]),
			PackedColorArray([off, on, on, off]))


func _draw_vignettes() -> void:
	_edge(K.TEAL, _heal * 0.4, 0.2)
	_edge(K.DANGER, _hurt * 0.45, 0.22)
	if health < 0.3 and health > 0.0:
		var beat := pow(maxf(sin(_t * 5.5), 0.0), 3.0)
		_edge(K.DANGER, 0.12 + beat * 0.22, 0.28)
	if power_charge > 0.0:
		_edge(K.VIOLET, power_charge * 0.45, 0.18 + power_charge * 0.12)
	if _burst > 0.0:
		_edge(K.VIOLET, _burst * 0.6 * GameSettings.flash_mult(), 0.35)
		draw_rect(Rect2(Vector2.ZERO, size), Color(K.VIOLET_HOT, pow(_burst, 3.0) * 0.22 * GameSettings.flash_mult()))


func _draw_crosshair() -> void:
	var c := size * 0.5
	var on_enemy := _aim_on_enemy()
	var loaded := player == null or player.guppy_ready
	var col := K.DANGER if on_enemy else K.WHITE
	var a := 1.0 if loaded else 0.45
	var k := GameSettings.crosshair_scale()
	var r := (9.0 if on_enemy else 12.0) * k
	var rot := PI / 4 if on_enemy else 0.0
	for i in 4:
		var ang := rot + i * PI / 2 + PI / 4
		var corner := c + Vector2.from_angle(ang) * r
		var d1 := Vector2.from_angle(ang + PI * 0.75) * 6.0 * k
		var d2 := Vector2.from_angle(ang - PI * 0.75) * 6.0 * k
		var pts := PackedVector2Array([corner + d1, corner, corner + d2])
		draw_polyline(pts, Color(K.INK, 0.7 * a), 5.0, true)
		draw_polyline(pts, Color(col, a), 2.2, true)
	draw_circle(c, 3.6 * k, Color(K.INK, 0.7 * a))
	draw_circle(c, 2.2 * k, Color(K.VIOLET_HOT if not on_enemy else K.DANGER, a))


func _draw_hitmark() -> void:
	if _hitmark <= 0.0:
		return
	var c := size * 0.5
	var col := K.VIOLET_HOT if _hitmark_power else K.WHITE
	var a := _hitmark
	var r0 := 14.0 + (1.0 - _hitmark) * 6.0
	var r1 := r0 + (13.0 if _hitmark_power else 9.0)
	for i in 4:
		var d := Vector2.from_angle(PI / 4 + i * PI / 2)
		draw_line(c + d * r0, c + d * r1, Color(K.INK, 0.8 * a), 6.0, true)
		draw_line(c + d * r0, c + d * r1, Color(col, a), 3.0, true)


func _draw_numbers() -> void:
	if player == null or _numbers.is_empty():
		return
	var cam := player.cam
	for q in _numbers:
		var wp: Vector3 = q["p"]
		if cam.is_position_behind(wp):
			continue
		var t: float = q["t"]
		var sp := cam.unproject_position(wp) + Vector2(q["dx"] * t, -70.0 * t)
		var big: bool = q["big"]
		var pop := 1.0 + 0.6 * maxf(0.0, 1.0 - t / 0.12)
		var a := clampf((0.9 - t) / 0.3, 0.0, 1.0)
		var fs := int((44 if big else 30) * pop)
		var col := K.VIOLET_HOT if big else Color(1.0, 0.92, 0.55)
		draw_set_transform(sp, deg_to_rad(-6 if big else 4), Vector2.ONE)
		K.text(self, K.display(), Vector2(0, 0), str(q["n"]), fs, col, HORIZONTAL_ALIGNMENT_CENTER, -1, a)
		draw_set_transform(Vector2.ZERO)


func _aim_on_enemy() -> bool:
	if main == null or main.raider == null or not main.raider.alive or player == null:
		return false
	var cam := player.cam
	var p: Vector3 = main.raider.global_position + Vector3(0, 1.2, 0)
	if cam.is_position_behind(p):
		return false
	if cam.global_position.distance_to(p) > 45.0:
		return false
	return cam.unproject_position(p).distance_to(get_viewport_rect().size * 0.5) < 48.0


# ---------------------------------------------------------------- vitals

func _health_color() -> Color:
	if health > 0.6:
		return K.TEAL
	if health > 0.3:
		return K.AMBER.lerp(K.TEAL, (health - 0.3) / 0.3)
	return K.DANGER


func _draw_health(o: Vector2) -> void:
	var shake := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 5.0 * _hurt * _hurt * GameSettings.shake_mult()
	o += shake
	var col := _health_color()
	var crit := health < 0.3
	var beat := pow(maxf(sin(_t * 5.5), 0.0), 3.0) if crit else 0.0

	var panel := Rect2(o + Vector2(30, 10), Vector2(292, 56))
	var pp := K.cut_rect(panel, [4, 16, 4, 16])
	var rim := K.GUNMETAL.lerp(K.DANGER, maxf(_hurt, beat * 0.7))
	K.plate(self, pp, Color(K.MIDNIGHT_HI, 0.88), Color(K.MIDNIGHT, 0.9), rim)
	K.scratches(self, panel, 11)
	# little title tab
	var tab := Rect2(panel.position + Vector2(52, -8), Vector2(74, 16))
	K.plate(self, K.cut_rect(tab, [0, 6, 0, 6]), K.BRASS, K.BRASS_DK, K.BRASS_DK, 2.5, 1.0)
	K.text(self, K.body(), tab.position + Vector2(8, 12.5), "VITALS", 11, K.INK, HORIZONTAL_ALIGNMENT_LEFT, 0)

	# number
	var hp := int(ceil(health * 100.0))
	K.text(self, K.display(), panel.position + Vector2(52, 46), str(hp), 34, K.WHITE.lerp(col, 0.25))
	K.text(self, K.body(), panel.position + Vector2(52 + K.text_w(K.display(), str(hp), 34) + 4, 46),
			"HP", 12, Color(col, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 3)

	# segmented bar
	var n := 10
	var x0 := panel.position.x + 126.0
	var cw := 15.0
	var gap := 1.0
	for i in n:
		var r := Rect2(Vector2(x0 + i * (cw + gap), panel.position.y + 20), Vector2(cw, 22))
		K.cell_bg(self, r, 4.0)
		var trail := clampf(_health_trail * n - i, 0.0, 1.0)
		var val := clampf(health * n - i, 0.0, 1.0)
		if trail > val:
			K.cell_fill(self, r, 4.0, Color(1.0, 0.95, 0.85), trail)
		var c := col
		if crit:
			c = c.lightened(beat * 0.4)
		K.cell_fill(self, r, 4.0, c, val)
	for bx: float in [panel.position.x + 122.0, panel.end.x - 8.0]:
		K.bolt(self, Vector2(bx, panel.position.y + 9), 2.6)
		K.bolt(self, Vector2(bx, panel.end.y - 9), 2.6)

	# badge (drawn last so it sits on top of the plate edge)
	var bc := o + Vector2(36, 38)
	var badge := K.ngon(bc, 34, 6, PI / 6)
	K.plate(self, badge, K.GUNMETAL, K.GUNMETAL_DK, K.BRASS)
	for i in 6:
		K.bolt(self, bc + Vector2.from_angle(PI / 6 + i * TAU / 6) * 27.0, 2.2)
	var hs := 40.0 * (1.0 + beat * 0.18 + _hurt * 0.12)
	K.icon(self, "health", bc, hs, col)


# ---------------------------------------------------------------- Guppy chamber + reactor

func _chamber_center() -> Vector2:
	var r := UiLayout.rig_rect(size)
	return r.position + Vector2(40, 30)


func _draw_rig(r: Rect2) -> void:
	# ------- reactor plate
	var ready := power >= 1.0
	var plate_r := Rect2(r.position + Vector2(56, 10), Vector2(r.size.x - 56, 56))
	var pp := K.cut_rect(plate_r, [0, 14, 4, 0])
	if ready or _burst > 0.0:
		var glow := (0.35 + 0.25 * sin(_t * 8.0)) if ready else _burst
		draw_colored_polygon(K.grow(pp, 10), Color(K.VIOLET, glow * 0.35))
		draw_colored_polygon(K.grow(pp, 5), Color(K.VIOLET_HOT, glow * 0.3))
	var rim := K.GUNMETAL.lerp(K.VIOLET, 0.6 if ready else 0.0).lerp(K.WHITE, _burst)
	K.plate(self, pp, Color(K.MIDNIGHT_HI, 0.9), Color(K.MIDNIGHT, 0.92), rim)
	K.scratches(self, plate_r, 23, 4)

	# top row: Guppy status (left), reactor % (right)
	var status := "GUPPY READY"
	var scol := K.TEAL
	var g_ready := player == null or player.guppy_ready
	if power_charge > 0.0:
		status = "OBSIDIAN FORM..."
		scol = K.VIOLET_HOT.lerp(K.WHITE, 0.5 + 0.5 * sin(_t * 30.0))
	elif player and player.carried:
		status = "CLICK TO THROW"
		scol = K.AMBER
	elif player and not player.drawn:
		status = "ON YOUR SHOULDER"
		scol = K.VIOLET_HOT
	elif not g_ready:
		if _launch_t < 0.25:
			status = "LAUNCHED!"
			scol = K.AMBER
		else:
			status = "RETURNING"
			scol = K.CYAN
	elif _lock_t < 0.5:
		status = "LOCKED IN"
		scol = K.WHITE
	var tx := plate_r.position.x + 30
	K.icon(self, "ammo", Vector2(tx + 4, plate_r.position.y + 13), 22, K.GUNMETAL.lightened(0.4))
	K.text(self, K.body(), Vector2(tx + 16, plate_r.position.y + 21), status, 16, scol,
			HORIZONTAL_ALIGNMENT_LEFT, 4)
	var pct := "%d%%" % int(floor(_power_shown * 100.0 + 0.001))
	var rlabel := "OBSIDIAN " + pct
	var locked := player != null and not player.burst_unlocked
	if locked:
		rlabel = "OBSIDIAN  LOCKED"
	elif _burst > 0.3:
		rlabel = "OBSIDIAN FORM!"
	elif ready:
		rlabel = "BURST READY"
	if status.length() > 13 and _burst <= 0.3:
		# long status on the left: keep the right label short so they never touch
		rlabel = "LOCKED" if locked else ("READY" if ready else pct)
	var rcol := K.VIOLET_HOT if ready else Color(0.75, 0.68, 0.95)
	if locked:
		rcol = Color(0.55, 0.52, 0.62)
	K.text(self, K.body(), Vector2(plate_r.end.x - 34, plate_r.position.y + 21), rlabel, 16, rcol,
			HORIZONTAL_ALIGNMENT_RIGHT, 4)
	K.icon(self, "power", Vector2(plate_r.end.x - 20, plate_r.position.y + 12), 18,
			K.VIOLET_HOT if ready else K.GUNMETAL.lightened(0.4))

	# energy cells
	var n := 10
	var cx0 := plate_r.position.x + 28.0
	var cells_w := plate_r.size.x - 44.0
	var cw := cells_w / n - 2.0
	var cy := plate_r.position.y + 29.0
	var v := _power_shown * n
	for i in n:
		var cr := Rect2(Vector2(cx0 + i * (cw + 2.0), cy), Vector2(cw, 15))
		K.cell_bg(self, cr, 5.0)
		var f := clampf(v - i, 0.0, 1.0)
		if f <= 0.0:
			continue
		var c := K.VIOLET.lerp(K.CYAN, float(i) / (n - 1))
		if f < 1.0:
			# the charging cell crackles
			c = c.lerp(K.WHITE, 0.25 + 0.25 * sin(_t * 40.0 + i))
		var intensity := clampf((_power_shown - 0.6) / 0.4, 0.0, 1.0)
		c = c.lightened(intensity * 0.15 * (0.5 + 0.5 * sin(_t * 12.0 + i * 0.7)))
		if ready:
			c = c.lerp(K.WHITE, 0.2 + 0.2 * sin(_t * 9.0 - i * 0.6))
		K.cell_fill(self, cr, 5.0, c, f)
	# arcs dance over the cells once it's past 70%
	if _power_shown > 0.7:
		var arc_rng := RandomNumberGenerator.new()
		arc_rng.seed = int(_t * 18.0)
		var end_x := cx0 + cells_w * _power_shown
		for k in (2 if ready else 1):
			var pts := PackedVector2Array()
			var x := cx0 + arc_rng.randf_range(0, cells_w * 0.4)
			while x < end_x:
				pts.append(Vector2(x, cy + arc_rng.randf_range(-1, 16)))
				x += arc_rng.randf_range(8, 18)
			if pts.size() > 1:
				draw_polyline(pts, Color(K.CYAN, 0.35), 3.0, true)
				draw_polyline(pts, Color(K.WHITE, 0.8), 1.2, true)
	if ready:
		# light sweep across the reactor
		var sweep := fmod(_t * 0.9, 1.4) - 0.2
		var sx := cx0 + cells_w * sweep
		var band := PackedVector2Array([Vector2(sx, cy - 2), Vector2(sx + 16, cy - 2),
			Vector2(sx + 6, cy + 17), Vector2(sx - 10, cy + 17)])
		var clip := Geometry2D.intersect_polygons(band, PackedVector2Array([
			Vector2(cx0, cy - 2), Vector2(cx0 + cells_w, cy - 2), Vector2(cx0 + cells_w, cy + 17), Vector2(cx0, cy + 17)]))
		for cp in clip:
			draw_colored_polygon(cp, Color(1, 1, 1, 0.45))
	K.bolt(self, Vector2(plate_r.end.x - 8, plate_r.end.y - 8), 2.4)

	if _unlock > 0.0:
		var ua := clampf(_unlock / 0.6, 0.0, 1.0)
		var uc := plate_r.get_center()
		for i in 16:
			var ang := TAU * i / 16.0 + _t * 0.8
			var d1 := Vector2.from_angle(ang)
			var d2 := Vector2.from_angle(ang + 0.1)
			draw_colored_polygon(PackedVector2Array([uc, uc + d1 * 260.0, uc + d2 * 260.0]), Color(K.VIOLET_HOT, 0.12 * ua))
		draw_colored_polygon(K.grow(pp, 14.0 * ua), Color(K.VIOLET_HOT, 0.35 * ua))
		K.text(self, K.display(), Vector2(uc.x, plate_r.position.y - 72), "POWER MOVE UNLOCKED", 30, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1, ua)
	_draw_chamber(_chamber_center())
	_draw_weapon(r)


const TOAST_LIFE := 3.0


## Item acquired cards: slide in from the right with a small overshoot,
## rarity-colored, then fade. Uses the shared item language (icon, rarity).
func _draw_toasts() -> void:
	var ins := UiLayout.insets(size)
	var y := size.y * 0.34
	for q: Dictionary in _toasts:
		var d := Items.def(q.id)
		var t := float(q.t)
		var a := clampf(t / K.T_BASE, 0.0, 1.0) * clampf((TOAST_LIFE - t) / 0.4, 0.0, 1.0)
		var slide := (1.0 - K.ease_back(t / K.T_SLOW)) * 260.0
		var col := K.rarity_color(int(d.get("rarity", 0)))
		var w := 280.0
		var r := Rect2(Vector2(size.x - ins.z - w + slide, y), Vector2(w, 58))
		var shape := K.cut_rect(r, [12, 2, 12, 2])
		if float(q.get("bump", 0.0)) > 0.0 or t < 0.3:
			draw_colored_polygon(K.grow(shape, 6.0), Color(col, 0.3 * a * maxf(float(q.get("bump", 0.0)), 1.0 - t / 0.3)))
		K.panel(self, shape, "card", a, col.darkened(0.15))
		draw_rect(Rect2(r.position + Vector2(5, 6), Vector2(4, r.size.y - 12)), Color(col, a))
		var ic := r.position + Vector2(38, r.size.y * 0.5)
		draw_circle(ic, 22, Color(col, 0.16 * a))
		K.icon(self, str(d.get("icon", "objective")), ic, 34, col.lerp(K.WHITE, 0.2), a)
		var tag := "NEW WEAPON" if str(d.get("cat", "")) == "weapons" else ("CRAFTED" if str(d.get("cat", "")) == "equipment" else "ACQUIRED")
		K.text(self, K.body(), r.position + Vector2(68, 21), tag, K.FS_MICRO, Color(col.lightened(0.2), 1.0), HORIZONTAL_ALIGNMENT_LEFT, 3, a)
		K.text(self, K.display(), r.position + Vector2(68, 45), str(d.get("name", q.id)).to_upper(), K.FS_H3, K.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, -1, a)
		K.text(self, K.display(), Vector2(r.end.x - 14, r.position.y + 42), "+%d" % int(q.n), K.FS_H2 - 4, col.lerp(K.WHITE, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, -1, a)
		y += 66.0


## Quick-use chip under the vitals: [X] bandage x2. Phones tap it.
func _draw_quick(o: Vector2) -> void:
	quick_rect = Rect2()
	pack_rect = Rect2()
	var st: Variant = main.get("story") if main else null
	if st == null or not (st is Story):
		return
	var story: Story = st
	var touch: bool = main != null and not main.pc_mode
	if touch:
		# pack button, left of the pause chip
		pack_rect = Rect2(Vector2(size.x - 214, 14), Vector2(56, 48))
		K.plate(self, K.cut_rect(pack_rect.grow(-4), [6, 6, 6, 6]), Color(K.MIDNIGHT_HI, 0.8), Color(K.MIDNIGHT, 0.8), K.ELECTRIC.darkened(0.2), 3.0, 2.0)
		K.icon(self, "chest", pack_rect.get_center(), 30, K.ELECTRIC_HI)
	var id := str(story.inventory.equipped.get("quick", ""))
	if id == "":
		return
	var n := story.inventory.count(id)
	var d := Items.def(id)
	var w := 132.0
	var r := Rect2(o, Vector2(w, 40))
	quick_rect = r.grow(8)
	var can := n > 0 and health < 0.999
	K.plate(self, K.skew_rect(r, 8), Color(K.MIDNIGHT_HI, 0.86), Color(K.MIDNIGHT, 0.88), K.TEAL.darkened(0.2) if can else K.GUNMETAL, 3.0, 2.0)
	var x := r.position.x + 12.0
	if not touch:
		x += K.keycap(self, Vector2(x, r.position.y + 7), "X", 26.0, K.AMBER if can else K.STEEL) + 8.0
	K.icon(self, str(d.icon), Vector2(x + 14, r.get_center().y), 26, K.TEAL if n > 0 else K.TEXT_OFF)
	K.text(self, K.display(), Vector2(r.end.x - 14, r.position.y + 29), "x%d" % n, K.FS_H3, K.TEXT_HI if n > 0 else K.TEXT_OFF, HORIZONTAL_ALIGNMENT_RIGHT, -1)


## The weapon module, left of Guppy's chamber: what you're holding, its three
## mod sockets (lit when a mod is fitted) and the empty capsules you carry.
## Holstered, it says so (and on PC shows the H key).
func _draw_weapon(rig: Rect2) -> void:
	var st: Variant = main.get("story") if main else null
	var story: Story = st if st is Story else null
	var caps := int(story.capsules) if story else 0
	var armed := player != null and player.armed
	if not armed and caps <= 0:
		return
	var touch: bool = main != null and not main.pc_mode
	var w := 140.0 if touch else 172.0
	var r := Rect2(Vector2(rig.position.x - w + 4.0, rig.position.y + 10), Vector2(w, 56))
	var holstered := armed and not player.drawn
	var rim := K.GUNMETAL.lerp(K.AMBER, 0.5) if holstered else K.GUNMETAL
	K.plate(self, K.cut_rect(r, [14, 0, 0, 4]), Color(K.MIDNIGHT_HI, 0.88), Color(K.MIDNIGHT, 0.9), rim, 3.5, 2.0)
	K.scratches(self, r, 29, 3)
	var x := r.position.x + 14.0
	if armed:
		var cap := "HOLSTERED" if holstered else "GRUB BLASTER"
		K.text(self, K.body(), Vector2(x, r.position.y + 17), cap, K.FS_MICRO,
				K.AMBER_HI if holstered else K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
		if holstered and not touch:
			K.keycap(self, Vector2(r.end.x - 40, r.position.y + 4), "H", 18.0, K.AMBER)
		# mod sockets
		if story:
			var slots := ["mod_barrel", "mod_core", "mod_spring"]
			for k in 3:
				var id := str(story.inventory.equipped.get(slots[k], ""))
				var sc := Vector2(x + 8 + k * 20, r.position.y + 38)
				var dm := PackedVector2Array([sc + Vector2(0, -7), sc + Vector2(7, 0), sc + Vector2(0, 7), sc + Vector2(-7, 0)])
				if id != "":
					var col := K.rarity_color(int(Items.def(id).get("rarity", 0)))
					K.inked(self, dm, col, 2.0)
					draw_colored_polygon(PackedVector2Array([dm[0], dm[1], sc]), Color(1, 1, 1, 0.35))
				else:
					K.inked(self, dm, Color(0.08, 0.07, 0.12), 2.0)
					draw_polyline(PackedVector2Array([dm[0], dm[1], dm[2], dm[3], dm[0]]), Color(K.STEEL, 0.5), 1.0)
	# capsules: the jars you catch Grubs in
	if caps > 0:
		var cc := Vector2(r.end.x - (58.0 if touch else 70.0), r.position.y + 38)
		draw_circle(cc + Vector2(0, -5), 6.0, K.INK)
		draw_circle(cc + Vector2(0, 5), 6.0, K.INK)
		draw_rect(Rect2(cc - Vector2(6, 5), Vector2(12, 10)), K.INK)
		draw_circle(cc + Vector2(0, -5), 4.2, Color(K.CYAN, 0.65))
		draw_circle(cc + Vector2(0, 5), 4.2, K.BRASS)
		draw_rect(Rect2(cc - Vector2(4.2, 5), Vector2(8.4, 5)), Color(K.CYAN, 0.65))
		draw_rect(Rect2(cc - Vector2(4.2, 0), Vector2(8.4, 5)), K.BRASS)
		K.text(self, K.display(), Vector2(cc.x + 12, cc.y + 8), "x%d" % caps, 21, K.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1)
		if not armed:
			K.text(self, K.body(), Vector2(x, r.position.y + 17), "CAPSULES", K.FS_MICRO, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)


func _draw_chamber(c: Vector2) -> void:
	var ready := player == null or player.guppy_ready
	var lock := clampf(_lock_t / 0.35, 0.0, 1.0)
	# brass clamps that grab Guppy when he locks back in
	for s: float in [-1.0, 1.0]:
		var off := (1.0 - _clamp) * 9.0
		var cr := Rect2(c + Vector2(s * (40 + off) - 7, -9), Vector2(14, 18))
		K.plate(self, K.cut_rect(cr, [3, 3, 3, 3]), K.BRASS, K.BRASS_DK, K.BRASS_DK, 2.5, 1.0)
	var oct := K.ngon(c, 40, 8, PI / 8)
	K.plate(self, oct, K.GUNMETAL, K.GUNMETAL_DK, K.BRASS)
	for i in 4:
		K.bolt(self, c + Vector2.from_angle(PI / 4 + i * PI / 2) * 33.0, 2.6)
	# glass well
	draw_circle(c, 29.0, K.INK)
	draw_circle(c, 27.0, Color(0.05, 0.03, 0.1))
	if ready:
		var pulse := 0.5 + 0.5 * sin(_t * 2.6)
		draw_circle(c, 26.0, Color(K.VIOLET, 0.22 + 0.1 * pulse))
		draw_circle(c, 17.0, Color(K.VIOLET_HOT, 0.12 + 0.08 * pulse))
	else:
		draw_circle(c, 26.0, Color(K.MIDNIGHT, 0.9))
		# return progress ring
		var prog := player.guppy_return_progress() if player else 1.0
		draw_arc(c, 23.0, -PI / 2, -PI / 2 + TAU * prog, 40, Color(K.CYAN, 0.9), 3.5, true)
		draw_arc(c, 23.0, -PI / 2, -PI / 2 + TAU * prog, 40, Color(K.WHITE, 0.4), 1.2, true)

	var holstered := player != null and not player.drawn
	# Ready to hatch: obsidian shards orbit the chamber when the meter is full
	if power >= 1.0 and ready and not holstered:
		for i in 8:
			var ang := _t * 1.6 + TAU * i / 8.0
			var d := Vector2.from_angle(ang)
			var tip := c + d * (44.0 + 3.0 * sin(_t * 6.0 + i))
			var side := Vector2(-d.y, d.x) * 4.5
			var base := c + d * 34.0
			draw_colored_polygon(PackedVector2Array([base - side, tip, base + side]), K.INK)
			draw_colored_polygon(PackedVector2Array([base - side * 0.6, tip - d * 2.0, base + side * 0.6]), K.VIOLET_HOT if i % 2 == 0 else K.VIOLET)
	# Guppy
	if holstered:
		K.guppy(self, c + Vector2(-2, 2), 0.62, _t, 0.4, 0.45)
	elif ready:
		var sc := 0.82
		if lock < 1.0:
			sc *= 1.0 + 0.35 * sin(lock * PI) * (1.0 - lock)
		K.guppy(self, c + Vector2(-2, 2), sc, _t, 1.0)
	elif _launch_t < 0.2:
		var f := _launch_t / 0.2
		K.guppy(self, c + Vector2(-2 + f * 50.0, 2 - f * 30.0), 0.82 * (1.0 - f * 0.4), _t, 1.0, 1.0 - f)
	# glass glint
	draw_arc(c, 21.0, -2.6, -1.7, 8, Color(1, 1, 1, 0.35), 2.0, true)
	# lock flash
	if lock < 1.0:
		draw_arc(c, 30.0 + lock * 22.0, 0, TAU, 32, Color(K.CYAN, 1.0 - lock), 4.0 * (1.0 - lock) + 1.0, true)
		draw_circle(c, 26.0, Color(1, 1, 1, (1.0 - lock) * 0.45))


# ---------------------------------------------------------------- Raider plate

func _draw_enemy(top: float) -> float:
	var w := 452.0
	var h := 64.0
	var y := top + 6.0
	var a := 1.0
	match _enemy_state:
		"intro":
			var f := clampf(_enemy_t / 0.45, 0.0, 1.0)
			y = lerpf(top - 90.0, top + 6.0, _back_out(f))
		"outro":
			var f := clampf(_enemy_t / 0.45, 0.0, 1.0)
			y = lerpf(top + 6.0, top - 80.0, f * f)
			a = 1.0 - f
	var shake := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 4.0 * _enemy_hit * _enemy_hit * GameSettings.shake_mult()
	var r := Rect2(Vector2(size.x * 0.5 - w * 0.5, y) + shake, Vector2(w, h))
	var pp := K.cut_rect(r, [16, 4, 16, 4])
	var defeated := _enemy_state in ["defeat", "outro"]
	var rim := K.AMBER.darkened(0.35).lerp(K.WHITE, _enemy_hit * 0.8)
	if defeated:
		rim = K.GUNMETAL
	K.plate(self, pp, Color(0.2, 0.08, 0.08, 0.9) if not defeated else Color(0.12, 0.1, 0.14, 0.9),
			Color(0.08, 0.03, 0.05, 0.92), rim, 4.0, 2.5, a)
	# hazard ends
	for side in [0, 1]:
		var hr := Rect2(Vector2(r.position.x + 10 if side == 0 else r.end.x - 30, r.position.y + 8), Vector2(20, h - 16))
		K.hazard(self, hr, K.AMBER if not defeated else K.GUNMETAL, 6.0, a)
	# detection icon
	K.icon(self, "enemy", r.position + Vector2(56, h * 0.5), 38, K.AMBER if not defeated else K.GUNMETAL.lightened(0.3), a)
	# name + tag
	var nx := r.position.x + 86.0
	K.text(self, K.body(), Vector2(nx, r.position.y + 17), "GRUB GRABBERS  //  ROOKIE", 10,
			Color(K.AMBER, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 3, a)
	K.text(self, K.display(), Vector2(nx, r.position.y + 39), enemy_name, 25,
			K.WHITE if not defeated else Color(0.6, 0.6, 0.65), HORIZONTAL_ALIGNMENT_LEFT, -1, a)
	# health cells
	var n := 20
	var bx := nx
	var bw := r.end.x - 42.0 - bx
	var cw := bw / n - 1.5
	var v := maxf(enemy, 0.0) * n
	var tr := _enemy_trail * n
	for i in n:
		var cr := Rect2(Vector2(bx + i * (cw + 1.5), r.position.y + 44), Vector2(cw, 10))
		K.cell_bg(self, cr, 3.0, Color(0.04, 0.02, 0.03, 0.85 * a))
		var tf := clampf(tr - i, 0, 1)
		var vf := clampf(v - i, 0, 1)
		if tf > vf:
			K.cell_fill(self, cr, 3.0, Color(1.0, 0.95, 0.85, a), tf)
		K.cell_fill(self, cr, 3.0, Color(K.DANGER.lerp(K.AMBER, float(i) / n), a), vf)

	# warning strip while he's arriving
	if _enemy_state == "intro" or (_enemy_state == "active" and _enemy_t < 1.4):
		var blink := 1.0 if fmod(_enemy_t, 0.24) < 0.14 else 0.35
		var wr := Rect2(Vector2(size.x * 0.5 - 120, r.end.y + 7), Vector2(240, 18))
		K.plate(self, K.cut_rect(wr, [0, 6, 0, 6]), Color(K.DANGER, 0.9 * blink), Color(K.DANGER.darkened(0.3), 0.9 * blink), K.INK, 2.0, 0.0, 1.0)
		K.text(self, K.body(), wr.get_center() + Vector2(0, 5), "!  HOSTILE SHOOTER  !", 12, Color(K.WHITE, blink),
				HORIZONTAL_ALIGNMENT_CENTER, 3)
		return r.end.y + 26.0

	# DEFEATED stamp
	if defeated:
		var f := clampf(_enemy_t / 0.22, 0.0, 1.0) if _enemy_state == "defeat" else 1.0
		var sc := lerpf(2.2, 1.0, _out(f))
		var sa := f * a
		draw_set_transform(r.get_center() + Vector2(10, 4), deg_to_rad(-7), Vector2(sc, sc))
		var sw := K.text_w(K.display(), "DEFEATED", 40) + 34
		var srect := Rect2(Vector2(-sw * 0.5, -26), Vector2(sw, 46))
		draw_colored_polygon(K.grow(K.cut_rect(srect, [6, 6, 6, 6]), 3), Color(K.INK, sa))
		draw_colored_polygon(K.cut_rect(srect, [6, 6, 6, 6]), Color(K.TEAL, sa))
		draw_colored_polygon(K.cut_rect(srect.grow(-5), [4, 4, 4, 4]), Color(K.MIDNIGHT, sa))
		K.text(self, K.display(), Vector2(0, 13), "DEFEATED", 40, K.TEAL.lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER, -1, sa)
		draw_set_transform(Vector2.ZERO)
	return r.end.y


# ---------------------------------------------------------------- objective hint

func _draw_hint(y: float) -> void:
	if _hint_cur == "" or _hint_a <= 0.01:
		return
	var a := _hint_a
	var fs := 14
	var tw := K.text_w(K.body(), _hint_cur, fs)
	var w := tw + 56
	var r := Rect2(Vector2(size.x * 0.5 - w * 0.5, y + (1.0 - a) * -8.0), Vector2(w, 28))
	K.plate(self, K.cut_rect(r, [10, 0, 10, 0]), Color(K.MIDNIGHT, 0.72), Color(K.MIDNIGHT, 0.72),
			K.GUNMETAL, 3.0, 1.5, a)
	K.icon(self, "objective", r.position + Vector2(20, 14), 20, K.CYAN, a)
	K.text(self, K.body(), r.position + Vector2(36, 19), _hint_cur, fs, K.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 3, a)


# ---------------------------------------------------------------- banners

const STYLES := {
	# banner kinds follow the panel family in ui_kit (menu / alert / reward / accent)
	"zone": {"accent": K.CYAN, "body": K.MIDNIGHT, "title": Color(0.88, 0.98, 1.0)},
	"alert": {"accent": K.AMBER, "body": Color(0.22, 0.06, 0.05), "title": K.AMBER_HI},
	"victory": {"accent": K.TEAL, "body": Color(0.04, 0.13, 0.13), "title": Color(0.85, 1.0, 0.92)},
	"power": {"accent": K.VIOLET, "body": Color(0.13, 0.04, 0.22), "title": Color(0.92, 0.75, 1.0)},
	"loot": {"accent": K.ELECTRIC, "body": Color(0.04, 0.07, 0.16), "title": K.ELECTRIC_HI},
}


func _draw_banner() -> void:
	if _banners.is_empty():
		return
	var b: Dictionary = _banners[0]
	var t: float = b["t"]
	var dur: float = b["dur"]
	var style: String = b["style"]
	var st: Dictionary = STYLES.get(style, STYLES["zone"])
	var accent: Color = st["accent"]
	var body_col: Color = st["body"]
	var title: String = b["title"]
	var sub: String = b["sub"]
	var fs := 52 if style != "zone" else 46
	var tw := K.text_w(K.display(), title, fs)
	var enter := clampf(t / 0.25, 0.0, 1.0)
	var leave := clampf((dur - t) / 0.3, 0.0, 1.0)
	var a := leave
	var grow_x := _back_out(enter)
	var c := Vector2(size.x * 0.5, maxf(size.y * 0.27, _stack_bottom + 52.0))
	var tilt := deg_to_rad(-2.5) if style in ["alert", "power"] else 0.0
	var w := tw + 90.0
	var h := 62.0

	draw_set_transform(c, tilt, Vector2(grow_x, 1.0) * lerpf(1.0, 0.9, 1.0 - leave))
	var body := K.skew_rect(Rect2(-w * 0.5, -h * 0.5, w, h), 18.0)
	for s: float in [-1.0, 1.0]:
		var tail := K.skew_rect(Rect2(s * (w * 0.5 + 8) - 22, -h * 0.5 + 10, 44, h - 8), 14.0)
		K.plate(self, tail, body_col.darkened(0.3), body_col.darkened(0.5), accent.darkened(0.5), 3.0, 1.5, a)
	K.plate(self, body, body_col.lightened(0.12), body_col, accent.darkened(0.15), 4.0, 2.5, a)
	var stripe := K.skew_rect(Rect2(-w * 0.5 + 4, h * 0.5 - 9, w - 12, 5), 3.0)
	draw_colored_polygon(stripe, Color(accent, a))
	if style == "alert":
		K.hazard(self, Rect2(-w * 0.5 + 24, -h * 0.5 - 12, w - 48, 8), accent, 7.0, a)
	draw_set_transform(Vector2.ZERO)

	# title slams in
	var slam := lerpf(1.6, 1.0, _out(clampf((t - 0.05) / 0.2, 0.0, 1.0)))
	var ta := clampf((t - 0.05) / 0.12, 0.0, 1.0) * a
	draw_set_transform(c, tilt, Vector2(slam, slam))
	K.text(self, K.display(), Vector2(0, fs * 0.34), title, fs, st["title"], HORIZONTAL_ALIGNMENT_CENTER, -1, ta)
	draw_set_transform(Vector2.ZERO)

	# speed lines for place names
	if style == "zone":
		for i in 4:
			var ly := c.y - 18 + i * 12
			var ext := 60.0 + 120.0 * _out(enter)
			var lx := w * 0.5 + 40
			var lc := Color(accent, 0.35 * a * (1.0 - i * 0.2))
			draw_line(Vector2(c.x - lx - ext, ly), Vector2(c.x - lx, ly), lc, 2.0)
			draw_line(Vector2(c.x + lx, ly), Vector2(c.x + lx + ext, ly), lc, 2.0)

	if sub != "":
		var sfs := 13
		var sw := K.text_w(K.body(), sub.to_upper(), sfs) + 30
		var sr := Rect2(Vector2(c.x - sw * 0.5, c.y + h * 0.5 + 8), Vector2(sw, 22))
		var sa := clampf((t - 0.2) / 0.2, 0.0, 1.0) * a
		K.plate(self, K.cut_rect(sr, [0, 8, 0, 8]), Color(K.INK, 0.85), Color(K.INK, 0.85), accent.darkened(0.3), 2.0, 1.5, sa)
		K.text(self, K.body(), sr.get_center() + Vector2(0, 5), sub.to_upper(), sfs, accent.lightened(0.3),
				HORIZONTAL_ALIGNMENT_CENTER, 0, sa)


func _draw_ready_callout() -> void:
	if _ready_callout <= 0.0 or power < 1.0:
		return
	var t := 2.4 - _ready_callout
	var enter := clampf(t / 0.22, 0.0, 1.0)
	var a := clampf(_ready_callout / 0.3, 0.0, 1.0)
	var rig := UiLayout.rig_rect(size)
	var c := Vector2(rig.position.x + 56 + (rig.size.x - 56) * 0.5, rig.position.y - 22)
	var sc := _back_out(enter) * (1.0 + 0.04 * sin(_t * 10.0))
	draw_set_transform(c, deg_to_rad(-3), Vector2(sc, sc))
	var label := "OBSIDIAN BURST READY"
	var w := K.text_w(K.display(), label, 30) + 52
	var r := Rect2(-w * 0.5, -20, w, 36)
	draw_colored_polygon(K.grow(K.skew_rect(r, 12), 9), Color(K.VIOLET, 0.25 * a))
	K.plate(self, K.skew_rect(r, 12), K.VIOLET.lightened(0.1), K.VIOLET.darkened(0.45), K.VIOLET_HOT, 4.0, 2.0, a)
	K.icon(self, "power", Vector2(-w * 0.5 + 22, -2), 24, K.WHITE, a)
	K.text(self, K.display(), Vector2(8, 9), label, 30, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1, a)
	if main and main.pc_mode:
		K.keycap(self, Vector2(w * 0.5 - 14, -16), "R-CLICK", 26.0, K.AMBER, a)
	draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- particles

func _draw_parts() -> void:
	for q in _parts:
		var f: float = q["l"] / q["m"]
		var col: Color = q["c"]
		var p: Vector2 = q["p"]
		var s: float = q["s"]
		if q["k"] == "shard":
			var v: Vector2 = q["v"]
			var d := v.normalized()
			var n := Vector2(-d.y, d.x)
			var tri := PackedVector2Array([p + d * s * 3.0, p + n * s * 0.8, p - n * s * 0.8])
			draw_colored_polygon(K.grow(tri, 1.5), Color(K.INK, f))
			draw_colored_polygon(tri, Color(col, f))
		else:
			draw_circle(p, s * (0.5 + f * 0.5), Color(col, f))


# ---------------------------------------------------------------- easing

func _out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _back_out(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)
