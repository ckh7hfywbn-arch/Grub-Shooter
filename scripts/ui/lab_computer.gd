class_name LabComputer
extends CanvasLayer
## Ryder's lab computer. TRAINING lists the three current missions.
## GRUB ARSENAL shows your Grubs; pick one for its stats, skill tree,
## power moves and customization (nickname + color variant).

const K := preload("res://scripts/ui/ui_kit.gd")

signal closed
signal mission_chosen(idx: int)

var story: Story
var tutorial_lock := false   # first visit: only the Raider job can start
var _root: Control
var _frame: Control
var _content: Control
var _tab := "training"
var _sub := "stats"
var _grub_id := ""
var _t := 0.0
var _scan := 0.0
var _vp: SubViewport
var _model_root: Node3D
var _model: Node3D
var _tab_btns := {}
var _toast := ""
var _toast_t := 0.0


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	_frame = Control.new()
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	_root.add_child(_frame)
	var bar := HBoxContainer.new()
	bar.name = "Tabs"
	bar.add_theme_constant_override("separation", 8)
	_root.add_child(bar)
	for t: Array in [["training", "TRAINING", "reward"], ["arsenal", "GRUB ARSENAL", "accent"], ["stash", "PACK", "info"]]:
		var b := PlateButton.new(t[1], func(): _switch(t[0]), K.role(t[2]))
		b.compact = true
		b.custom_minimum_size = Vector2(210, 44)
		bar.add_child(b)
		_tab_btns[t[0]] = b
	var close := PlateButton.new("CLOSE", close_ui, K.role("secondary"))
	close.compact = true
	close.name = "Close"
	close.custom_minimum_size = Vector2(120, 44)
	_root.add_child(close)
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_content)


func is_open() -> bool:
	return _root.visible


func open(tab: String = "training") -> void:
	_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_scan = 0.0
	MenuScreen.ui("open")
	_switch(tab)


func close_ui() -> void:
	if not _root.visible:
		return
	_root.visible = false
	MenuScreen.ui("close")
	_clear_model()
	closed.emit()


func _switch(tab: String) -> void:
	if tab == "stash":
		# the stash lives in Ryder's pack now: open it over the terminal
		if story.pack_ui:
			story.pack_ui.open("items", "materials")
		return
	if tab == "arsenal" and not story.arsenal_unlocked:
		_toast_msg("LOCKED  /  FINISH YOUR FIRST MISSION")
		MenuScreen.ui("error")
		return
	_tab = tab
	_grub_id = ""
	_rebuild()


func _toast_msg(t: String) -> void:
	_toast = t
	_toast_t = 2.2
	MenuScreen.tick()


func _input(e: InputEvent) -> void:
	if not _root.visible:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		if _grub_id != "":
			_grub_id = ""
			_rebuild()
		else:
			close_ui()
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	if not _root.visible:
		return
	_t += dt
	_scan = minf(_scan + dt * 3.0, 1.0)
	_toast_t = maxf(_toast_t - dt, 0.0)
	var vp := _root.get_viewport_rect().size
	var area := _area(vp)
	var bar: Control = _root.get_node("Tabs")
	bar.position = area.position + Vector2(30, 18)
	var cl: Control = _root.get_node("Close")
	cl.position = Vector2(area.end.x - 150, area.position.y + 18)
	cl.size = Vector2(120, 44)
	_content.position = area.position + Vector2(30, 84)
	_content.size = area.size - Vector2(60, 110)
	for k in _tab_btns:
		(_tab_btns[k] as PlateButton).selected = k == _tab
	if _model and is_instance_valid(_model):
		_model.rotation.y += dt * 0.6
	_frame.queue_redraw()


func _area(vp: Vector2) -> Rect2:
	var w := minf(vp.x - 80.0, 1240.0)
	var h := minf(vp.y - 60.0, 700.0)
	return Rect2((vp - Vector2(w, h)) * 0.5, Vector2(w, h))


func _draw_frame() -> void:
	var vp := _frame.get_viewport_rect().size
	_frame.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.0, 0.01, 0.03, 0.82))
	var a := _area(vp)
	# A Ryder-Net terminal: the "terminal" panel surface in a brass housing
	K.plate(_frame, K.cut_rect(a, [20, 20, 20, 20]), Color(0.07, 0.07, 0.11, 0.98), Color(0.03, 0.03, 0.06, 0.98), K.BRASS.darkened(0.15), 5.0, 3.0)
	var scr := a.grow(-14)
	K.panel(_frame, K.cut_rect(scr, [12, 12, 12, 12]), "terminal")
	K.grain(_frame, scr.grow(-6), 63)
	K.brackets(_frame, a.grow(4), 24.0, K.ELECTRIC, 2.5)
	for i in int(scr.size.y / 4.0):
		_frame.draw_line(Vector2(scr.position.x, scr.position.y + i * 4.0), Vector2(scr.end.x, scr.position.y + i * 4.0), Color(K.ELECTRIC_HI, 0.022), 1.0)
	# boot sweep
	if _scan < 1.0:
		var y := scr.position.y + scr.size.y * _scan
		_frame.draw_rect(Rect2(scr.position.x, y - 10, scr.size.x, 10), Color(K.ELECTRIC_HI, 0.25 * (1.0 - _scan)))
	_frame.draw_line(Vector2(scr.position.x + 16, a.position.y + 74), Vector2(scr.end.x - 16, a.position.y + 74), Color(K.ELECTRIC, 0.55), 2.0)
	# Bond chip in the header
	var g: Dictionary = story.grubs.guppy
	var label := "%s  /  GRUB BOND %d%%  /  %d BP" % [GrubData.display_name(g).to_upper(), int(g.bond), int(g.bp)]
	K.text(_frame, K.body(), Vector2(a.end.x - 170, a.position.y + 46), label, K.FS_SMALL - 1, K.ELECTRIC_HI, HORIZONTAL_ALIGNMENT_RIGHT, 3)
	K.lamp(_frame, Vector2(a.position.x + 34, a.end.y - 19), 3.5, K.TEAL, true, 0.5 + 0.5 * sin(_t * 2.2))
	K.stencil(_frame, Vector2(a.position.x + 46, a.end.y - 14), "RYDER-NET  //  LAB TERMINAL", K.ELECTRIC_HI)
	if _toast_t > 0.0:
		var ta := clampf(_toast_t / 0.3, 0.0, 1.0)
		var tw := K.text_w(K.display(), _toast, 24) + 60
		var tr := Rect2(Vector2(vp.x * 0.5 - tw * 0.5, a.end.y - 70), Vector2(tw, 44))
		K.plate(_frame, K.skew_rect(tr, 10), K.DANGER.darkened(0.3), K.DANGER.darkened(0.6), K.AMBER, 3.0, 2.0, ta)
		K.text(_frame, K.display(), tr.get_center() + Vector2(0, 8), _toast, 24, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1, ta)


# ------------------------------------------------------------------ pages

func _rebuild() -> void:
	_clear_model()
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	if _tab == "training":
		_build_training()
	elif _grub_id == "":
		_build_arsenal()
	else:
		_build_grub()


func _label(text: String, fs: int, col: Color, font: Font = null, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else K.body())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", K.INK)
	l.add_theme_constant_override("outline_size", 3 if fs < 24 else 6)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build_training() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 14)
	_content.add_child(col)
	col.add_child(_label("DAILY TRAINING", 34, K.AMBER, K.display()))
	col.add_child(_label("Finish all three for a new set. Stars grow your Grub Bond (1 star = +1%) and earn Bond Points.", 15, K.TEXT, null, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	var ms: Missions = story.missions
	for i in ms.list.size():
		row.add_child(_mission_card(i, ms.list[i]))


func _mission_card(i: int, m: Dictionary) -> Control:
	var card := MissionCard.new()
	card.m = m
	card.active = story.missions.is_active() and int(story.missions.active.get("idx", -1)) == i
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 440)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.position = Vector2(22, 110)
	card.add_child(v)
	card.resized.connect(func(): v.size.x = card.size.x - 44)
	v.add_child(_label(m.title, 28, K.WHITE, K.display()))
	v.add_child(_label(Missions.description(m), 14, K.TEXT, null, true))
	var lines := Missions.star_lines(m)
	for k in 3:
		var got: bool = m.done and k < int(m.stars)
		v.add_child(_label(("★ " if got else "☆ ") + str(lines[k]), 14, K.AMBER if got else K.TEXT_OFF))
	v.add_child(_label("REWARD:  +1 to 3%% BOND  /  up to %d BP" % (30 + (5 if m.type != "targets" else 0)), 13, K.CYAN))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	v.add_child(sp)
	var btn: PlateButton
	if m.done:
		btn = PlateButton.new("COMPLETE", Callable(), K.TEAL)
		btn.selected = true
	elif card.active:
		btn = PlateButton.new("ABANDON", func():
			story.missions.abandon()
			_rebuild(), K.DANGER)
	else:
		btn = PlateButton.new("START", func():
			if tutorial_lock and m.type != "raider":
				_toast_msg("TAKE RYDER'S RAIDER JOB FIRST")
				return
			mission_chosen.emit(i)
			close_ui(), K.AMBER)
	btn.compact = true
	btn.custom_minimum_size = Vector2(0, 48)
	v.add_child(btn)
	return card


func _build_arsenal() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 14)
	_content.add_child(col)
	col.add_child(_label("GRUB ARSENAL", 34, K.VIOLET_HOT, K.display()))
	col.add_child(_label("Your Grubs. Pick one to see its stats, skills, power moves and look.", 15, K.TEXT))
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 18)
	col.add_child(grid)
	for id in story.grubs:
		var gc := GrubCard.new()
		gc.g = story.grubs[id]
		gc.custom_minimum_size = Vector2(230, 280)
		var gid: String = id
		gc.pressed.connect(func():
			_grub_id = gid
			_sub = "stats"
			MenuScreen.tick()
			_rebuild())
		grid.add_child(gc)
	# what the bond is building toward, from the real numbers
	var path := BondPath.new()
	path.g = story.grubs.get("guppy", {})
	path.custom_minimum_size = Vector2(560, 280)
	path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(path)


func _build_grub() -> void:
	var g: Dictionary = story.grubs[_grub_id]
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 24)
	_content.add_child(row)
	# Left: turntable + name + bond
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(340, 0)
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	var back := PlateButton.new("< ARSENAL", func():
		_grub_id = ""
		_rebuild(), K.role("secondary"))
	back.compact = true
	back.custom_minimum_size = Vector2(160, 40)
	left.add_child(back)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(340, 300)
	left.add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	svc.add_child(_vp)
	_model_root = Node3D.new()
	_vp.add_child(_model_root)
	var cam := Camera3D.new()
	cam.fov = 30.0
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.55, 1.9), Vector3(0, 0.22, 0))
	var key := DirectionalLight3D.new()
	key.light_energy = 1.4
	key.rotation_degrees = Vector3(-35, 30, 0)
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_energy = 1.0
	rim.light_color = GrubData.variant_color(g)
	rim.rotation_degrees = Vector3(-15, 200, 0)
	_vp.add_child(rim)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.45, 0.65)
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	_show_model(g)
	left.add_child(_label(GrubData.display_name(g).to_upper(), 40, K.WHITE, K.display()))
	left.add_child(_label("OBSIDIAN GRIT GRUB", 13, K.VIOLET_HOT))
	var bm := BondMeter.new()
	bm.bond = float(g.bond)
	bm.custom_minimum_size = Vector2(320, 46)
	left.add_child(bm)
	# Right: sub tabs + page
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	right.add_child(tabs)
	for t: Array in [["stats", "STATS"], ["skills", "SKILL TREE"], ["moves", "POWER MOVES"], ["custom", "CUSTOMIZE"]]:
		var b := PlateButton.new(t[1], func():
			_sub = t[0]
			_rebuild(), K.CYAN)
		b.compact = true
		b.selected = _sub == t[0]
		b.custom_minimum_size = Vector2(170, 42)
		tabs.add_child(b)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	right.add_child(page)
	match _sub:
		"stats": _page_stats(page, g)
		"skills": _page_skills(page, g)
		"moves": _page_moves(page, g)
		"custom": _page_custom(page, g)


func _show_model(g: Dictionary) -> void:
	_clear_model()
	var rig := GuppyRig.make(_model_root, 0.95, "idle", "ground")
	rig.set_variant(GrubData.variant_color(g), g.variant != "nightglass")
	rig.personality = true
	rig.add_shadow()
	_model = rig


func _clear_model() -> void:
	if _model and is_instance_valid(_model):
		_model.queue_free()
	_model = null


func _page_stats(page: VBoxContainer, g: Dictionary) -> void:
	var rows := [
		["DAMAGE", GrubData.damage(g), GrubData.BASE.damage * 1.25, "%.1f"],
		["SPEED", GrubData.speed(g), GrubData.BASE.speed * 1.25, "%.0f m/s"],
		["RETURN TIME", GrubData.return_time(g), GrubData.BASE["return"], "%.2f s"],
		["POWER CHARGE", GrubData.charge_rate(g), GrubData.BASE.charge * 1.25, "x%.2f"],
	]
	for r in rows:
		var sb := StatBar.new()
		sb.label = r[0]
		sb.value_text = r[3] % r[1]
		sb.fill = clampf(r[1] / r[2], 0.0, 1.0) if r[0] != "RETURN TIME" else clampf(1.25 - r[1] / r[2], 0.0, 1.0) / 1.25 + 0.0
		if r[0] == "RETURN TIME":
			sb.fill = clampf((GrubData.BASE["return"] * 1.25 - r[1]) / (GrubData.BASE["return"] * 0.5), 0.0, 1.0)
		sb.custom_minimum_size = Vector2(0, 48)
		page.add_child(sb)
	page.add_child(_label("MISSIONS DONE: %d     STARS EARNED: %d     BURST DAMAGE: %.0f" % [int(g.missions), int(g.stars), GrubData.burst_damage(g)], 14, K.TEXT))


func _page_skills(page: VBoxContainer, g: Dictionary) -> void:
	page.add_child(_label("%d BOND POINTS TO SPEND" % int(g.bp), 22, K.CYAN, K.display()))
	page.add_child(_label("Earn Bond Points from missions and fights. Each rank is +5%, up to +25%. Ranks get pricey.", 13, K.TEXT, null, true))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	page.add_child(cols)
	for sk: Dictionary in GrubData.SKILLS:
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 6)
		cols.add_child(c)
		var br := SkillBranch.new()
		br.skill = sk
		br.rank = GrubData.rank(g, sk.id)
		br.custom_minimum_size = Vector2(0, 250)
		c.add_child(br)
		var cost := GrubData.cost(g, sk.id)
		var txt := "MAXED" if cost < 0 else "UPGRADE  %d BP" % cost
		var b := PlateButton.new(txt, Callable(), sk.color)
		b.compact = true
		b.custom_minimum_size = Vector2(0, 42)
		var sid: String = sk.id
		b.pressed.connect(func():
			if GrubData.buy(g, sid):
				story.save()
				story.main.player.apply_grub(g)
				story.main.sfx.play("power_ready", -6.0, 0.0)
				_rebuild()
			elif cost > 0:
				_toast_msg("NOT ENOUGH BOND POINTS"))
		c.add_child(b)


func _page_moves(page: VBoxContainer, g: Dictionary) -> void:
	for mv: Dictionary in GrubData.POWER_MOVES:
		var mc := MoveCard.new()
		mc.mv = mv
		mc.unlocked = float(g.bond) >= float(mv.bond)
		mc.custom_minimum_size = Vector2(0, 130)
		page.add_child(mc)


func _page_custom(page: VBoxContainer, g: Dictionary) -> void:
	page.add_child(_label("NICKNAME", 16, K.TEXT_LABEL))
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 10)
	page.add_child(nrow)
	var le := LineEdit.new()
	le.text = str(g.nickname)
	le.placeholder_text = str(g.name)
	le.max_length = 16
	le.custom_minimum_size = Vector2(320, 44)
	le.add_theme_font_override("font", K.display())
	le.add_theme_font_size_override("font_size", 24)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.05, 0.07)
	sb.border_color = K.CYAN
	sb.set_border_width_all(2)
	sb.set_content_margin_all(8)
	le.add_theme_stylebox_override("normal", sb)
	le.add_theme_stylebox_override("focus", sb)
	nrow.add_child(le)
	var save := PlateButton.new("SAVE NAME", func():
		g.nickname = le.text.strip_edges()
		story.save()
		_rebuild(), K.CYAN)
	save.compact = true
	save.custom_minimum_size = Vector2(170, 44)
	nrow.add_child(save)
	page.add_child(_label("COLOR VARIANT", 16, K.TEXT_LABEL))
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 10)
	page.add_child(vrow)
	for v: Array in GrubData.VARIANTS:
		var sw := Swatch.new()
		sw.vname = v[1]
		sw.col = v[2]
		sw.need = v[3]
		sw.locked = float(g.bond) < float(v[3])
		sw.selected = g.variant == v[0]
		sw.tier = GrubData.VARIANTS.find(v)
		sw.custom_minimum_size = Vector2(118, 120)
		var vid: String = v[0]
		sw.pressed.connect(func():
			if sw.locked:
				_toast_msg("NEEDS %d%% GRUB BOND" % int(sw.need))
				return
			g.variant = vid
			story.save()
			story.main.player.apply_grub(g)
			MenuScreen.tick()
			_rebuild())
		vrow.add_child(sw)


# ------------------------------------------------------------------ widgets

class MissionCard extends Control:
	var m: Dictionary
	var active := false
	var _t := 0.0

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var done: bool = m.done
		var accent := K.TEAL if done else (K.AMBER if active else K.CYAN)
		K.plate(self, K.cut_rect(r, [14, 4, 14, 4]), Color(0.07, 0.1, 0.14, 0.95), Color(0.03, 0.05, 0.08, 0.95), accent.darkened(0.2), 3.0, 2.0)
		# icon panel
		var ir := Rect2(Vector2(16, 16), Vector2(size.x - 32, 84))
		K.plate(self, K.skew_rect(ir, 10), accent.darkened(0.6), accent.darkened(0.8), accent.darkened(0.3), 2.0, 1.5)
		var c := ir.get_center()
		match m.type:
			"raider":
				K.icon(self, "enemy", c, 56, K.AMBER)
			"targets":
				for k in 4:
					draw_circle(c, 30.0 - k * 7.5, [Color(0.95, 0.9, 0.8), Color(0.9, 0.22, 0.16)][k % 2])
				draw_arc(c, 31, 0, TAU, 32, K.INK, 3.0)
			"rescue":
				K.guppy(self, c + Vector2(0, 6), 0.75, _t)
				for k in 6:
					var x := c.x - 34 + k * 13.6
					draw_line(Vector2(x, c.y - 34), Vector2(x, c.y + 34), K.INK, 5.0)
					draw_line(Vector2(x, c.y - 34), Vector2(x, c.y + 34), Color(0.55, 0.5, 0.45), 3.0)
		if active:
			K.text(self, K.display(), Vector2(size.x - 24, 40), "ACTIVE", 20, K.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, -1, 0.6 + 0.4 * sin(_t * 5.0))
		if done:
			K.text(self, K.display(), Vector2(size.x - 24, 40), "DONE", 20, K.TEAL, HORIZONTAL_ALIGNMENT_RIGHT, -1)


class GrubCard extends Control:
	signal pressed
	var g: Dictionary
	var _h := 0.0
	var _t := 0.0
	var _over := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func(): _over = true)
		mouse_exited.connect(func(): _over = false)

	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			pressed.emit()
			accept_event()

	func _process(dt: float) -> void:
		_t += dt
		_h = move_toward(_h, 1.0 if _over else 0.0, dt * 6.0)
		queue_redraw()

	func _draw() -> void:
		var col := GrubData.variant_color(g)
		var r := Rect2(Vector2(0, -6 * _h), size)
		if _h > 0.01:
			draw_colored_polygon(K.grow(K.cut_rect(r, [16, 4, 16, 4]), 8.0), Color(col, 0.25 * _h))
		K.plate(self, K.cut_rect(r, [16, 4, 16, 4]), Color(0.1, 0.06, 0.16), Color(0.04, 0.02, 0.07), col.lerp(K.WHITE, _h * 0.3), 3.0, 2.5)
		draw_circle(r.position + Vector2(size.x * 0.5, 104), 72, Color(col, 0.12))
		K.guppy(self, r.position + Vector2(size.x * 0.5, 104), 1.6, _t)
		K.text(self, K.display(), r.position + Vector2(size.x * 0.5, 212), GrubData.display_name(g).to_upper(), 30, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1)
		var br := Rect2(r.position + Vector2(20, 230), Vector2(size.x - 40, 12))
		K.cell_bg(self, br, 4.0)
		K.cell_fill(self, br, 4.0, col, float(g.bond) / 100.0)
		K.text(self, K.body(), r.position + Vector2(size.x * 0.5, 264), "GRUB BOND %d%%" % int(g.bond), 13, col.lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER, 3)


## Arsenal read-out beside the Grub card: the bond track with its milestone,
## and the record (jobs, stars, Bond Points, skill ranks).
class BondPath extends Control:
	var g: Dictionary
	var _t := 0.0

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		if size.x < 60.0 or g.is_empty():
			return
		var r := Rect2(Vector2.ZERO, size)
		K.panel(self, K.cut_rect(r, [14, 4, 14, 4]), "card")
		K.grain(self, r.grow(-5), 17)
		var col := GrubData.variant_color(g)
		K.stencil(self, Vector2(20, 26), "BOND PATH  //  " + GrubData.display_name(g).to_upper(), K.ELECTRIC_HI)
		K.rule(self, Vector2(20, 36), Vector2(size.x - 20, 36), K.ELECTRIC.darkened(0.3))
		var bond := float(g.get("bond", 0.0))
		var tr := Rect2(Vector2(24, 86), Vector2(size.x - 48, 16))
		K.cell_bg(self, tr, 5.0)
		K.cell_fill(self, tr, 5.0, col, bond / 100.0)
		# milestone: the power move
		var mx := tr.position.x + tr.size.x * GrubData.BURST_BOND / 100.0
		var got := bond >= GrubData.BURST_BOND
		draw_line(Vector2(mx, tr.position.y - 18), Vector2(mx, tr.end.y + 4), Color(K.VIOLET_HOT if got else K.STEEL, 0.9), 2.0)
		K.lamp(self, Vector2(mx, tr.position.y - 22), 5.0, K.VIOLET_HOT, got, 0.5 + 0.5 * sin(_t * 3.0))
		K.text(self, K.body(), Vector2(mx + 12, tr.position.y - 16), ("OBSIDIAN BURST  UNLOCKED" if got else "OBSIDIAN BURST  AT %d%%" % int(GrubData.BURST_BOND)),
				K.FS_CAPTION, K.VIOLET_HOT if got else K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
		var bx := tr.position.x + tr.size.x * clampf(bond / 100.0, 0.0, 1.0)
		K.inked(self, PackedVector2Array([Vector2(bx, tr.end.y + 4), Vector2(bx + 7, tr.end.y + 14), Vector2(bx - 7, tr.end.y + 14)]), K.WHITE, 2.0)
		K.text(self, K.display(), Vector2(bx, tr.end.y + 36), "%d%%" % int(bond), K.FS_H3, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1)
		# record
		var ranks := 0
		for k: String in (g.get("skills", {}) as Dictionary):
			ranks += int(g.skills[k])
		var cells := [["JOBS DONE", str(int(g.get("missions", 0))), K.TEXT_HI], ["STARS", str(int(g.get("stars", 0))), K.AMBER_HI],
				["BOND POINTS", str(int(g.get("bp", 0))), K.VIOLET_HOT], ["SKILL RANKS", "%d / %d" % [ranks, GrubData.SKILLS.size() * GrubData.MAX_RANK], K.CYAN]]
		var cw := (size.x - 48.0) / cells.size()
		for i in cells.size():
			var x := 24.0 + i * cw
			K.text(self, K.body(), Vector2(x, size.y - 62), cells[i][0], K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
			K.text(self, K.display(), Vector2(x, size.y - 30), cells[i][1], K.FS_H2, cells[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1)
		K.text(self, K.body(), Vector2(24, size.y - 92), "Jobs from TRAINING grow the bond. Spend Bond Points on skills in the Grub's page.",
				K.FS_CAPTION, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)


class BondMeter extends Control:
	var bond := 0.0

	func _draw() -> void:
		K.text(self, K.body(), Vector2(0, 14), "GRUB BOND", 13, K.VIOLET_HOT, HORIZONTAL_ALIGNMENT_LEFT, 3)
		K.text(self, K.display(), Vector2(size.x, 16), "%d%%" % int(bond), 24, K.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, -1)
		var br := Rect2(Vector2(0, 24), Vector2(size.x, 14))
		K.cell_bg(self, br, 4.0)
		K.cell_fill(self, br, 4.0, K.VIOLET, bond / 100.0)
		for mk: float in [50.0, 75.0]:
			var x := size.x * mk / 100.0
			draw_line(Vector2(x, 20), Vector2(x, 42), Color(K.AMBER, 0.9), 2.0)


class StatBar extends Control:
	var label := ""
	var value_text := ""
	var fill := 0.0

	func _draw() -> void:
		K.text(self, K.body(), Vector2(0, 16), label, 14, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
		K.text(self, K.display(), Vector2(size.x, 18), value_text, 22, K.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, -1)
		var n := 20
		var cw := size.x / n - 3.0
		for i in n:
			var cr := Rect2(Vector2(i * (cw + 3.0), 26), Vector2(cw, 14))
			K.cell_bg(self, cr, 4.0)
			var f := clampf(fill * n - i, 0.0, 1.0)
			if f > 0.0:
				K.cell_fill(self, cr, 4.0, K.TEAL.lerp(K.CYAN, float(i) / n), f)


class SkillBranch extends Control:
	var skill: Dictionary
	var rank := 0

	func _draw() -> void:
		var col: Color = skill.color
		var r := Rect2(Vector2.ZERO, size)
		K.plate(self, K.cut_rect(r, [10, 2, 10, 2]), Color(0.06, 0.08, 0.12, 0.9), Color(0.03, 0.04, 0.06, 0.9), col.darkened(0.4), 2.5, 1.5)
		K.text(self, K.display(), Vector2(size.x * 0.5, 30), skill.name, 18, col.lightened(0.2), HORIZONTAL_ALIGNMENT_CENTER, -1)
		# five nodes stacked bottom to top, joined by a line
		var x := size.x * 0.5
		var top := 58.0
		var bot := size.y - 56.0
		draw_line(Vector2(x, top), Vector2(x, bot), Color(K.INK, 0.9), 6.0)
		draw_line(Vector2(x, bot), Vector2(x, lerpf(bot, top, float(rank) / 4.0) if rank > 0 else bot), col, 3.0)
		for i in 5:
			var y := lerpf(bot, top, float(i) / 4.0)
			var on := i < rank
			var hexp := K.ngon(Vector2(x, y), 15.0, 6, PI / 6)
			K.plate(self, hexp, col if on else Color(0.12, 0.13, 0.18), col.darkened(0.5) if on else Color(0.06, 0.07, 0.1), col.lightened(0.3) if on else Color(0.3, 0.3, 0.36), 2.5, 1.5)
			K.text(self, K.display(), Vector2(x + 26, y + 6), "+%d%%" % ((i + 1) * 5), 14, K.WHITE if on else K.TEXT_OFF, HORIZONTAL_ALIGNMENT_LEFT, 3)
		K.text(self, K.body(), Vector2(size.x * 0.5, size.y - 18), "RANK %d / 5" % rank, 12, K.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 3)


class MoveCard extends Control:
	var mv: Dictionary
	var unlocked := false
	var _t := 0.0

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var col := K.VIOLET if unlocked else K.GUNMETAL
		K.plate(self, K.cut_rect(r, [14, 4, 14, 4]), col.darkened(0.55), col.darkened(0.8), col.lightened(0.2), 3.0, 2.0)
		var ic := Vector2(64, size.y * 0.5)
		if unlocked:
			for i in 8:
				var d := Vector2.from_angle(_t * 1.5 + TAU * i / 8.0)
				draw_colored_polygon(PackedVector2Array([ic + d * 26 + Vector2(-d.y, d.x) * 5, ic + d * 44, ic + d * 26 - Vector2(-d.y, d.x) * 5]), K.VIOLET_HOT)
			K.guppy(self, ic, 0.9, _t)
		else:
			draw_circle(ic, 34, Color(0.1, 0.1, 0.14))
			K.text(self, K.display(), ic + Vector2(0, 14), "?", 40, K.TEXT_OFF, HORIZONTAL_ALIGNMENT_CENTER, -1)
		K.text(self, K.display(), Vector2(124, 42), mv.name, 30, K.WHITE if unlocked else K.TEXT_OFF, HORIZONTAL_ALIGNMENT_LEFT, -1)
		var tag := "UNLOCKED" if unlocked else "UNLOCKS AT %d%% GRUB BOND" % int(mv.bond)
		K.text(self, K.body(), Vector2(size.x - 20, 34), tag, 13, K.VIOLET_HOT if unlocked else K.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, 3)
		# wrap the description by hand into two lines
		var words: PackedStringArray = str(mv.desc).split(" ")
		var line := ""
		var y := 72.0
		for w in words:
			if K.text_w(K.body(), line + w, 14) > size.x - 150:
				K.text(self, K.body(), Vector2(124, y), line, 14, K.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 3)
				line = ""
				y += 20.0
			line += w + " "
		K.text(self, K.body(), Vector2(124, y), line, 14, K.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 3)


class Swatch extends Control:
	signal pressed
	var vname := ""
	var col := Color.WHITE
	var need := 0.0
	var locked := false
	var selected := false
	var tier := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			pressed.emit()
			accept_event()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		K.plate(self, K.cut_rect(r, [10, 3, 10, 3]), Color(0.06, 0.06, 0.1), Color(0.03, 0.03, 0.05),
				K.WHITE if selected else (col.darkened(0.3) if not locked else Color(0.3, 0.3, 0.34)), 3.0, 2.5 if selected else 1.5)
		var c := Vector2(size.x * 0.5, 46)
		draw_circle(c, 28, K.INK)
		draw_circle(c, 25, Color(0.06, 0.05, 0.1))
		draw_circle(c, 17, col if not locked else Color(0.25, 0.25, 0.3))
		if locked:
			K.text(self, K.body(), Vector2(size.x * 0.5, 52), "%d%%" % int(need), 14, K.AMBER, HORIZONTAL_ALIGNMENT_CENTER, 3)
		K.text(self, K.display(), Vector2(size.x * 0.5, size.y - 26), vname, 15, K.WHITE if not locked else K.TEXT_OFF, HORIZONTAL_ALIGNMENT_CENTER, 3)
		K.rarity_pips(self, Vector2(size.x * 0.5 - 20.0, size.y - 15), tier, 1.0 if not locked else 0.5)
		K.rarity_gem(self, Vector2(size.x - 14, 14), 6.0, tier, 1.0 if not locked else 0.5)
