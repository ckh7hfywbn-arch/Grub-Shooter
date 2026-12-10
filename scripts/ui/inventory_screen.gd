class_name InventoryScreen
extends CanvasLayer
## Ryder's pack: the one screen for everything you carry and wear.
##   ITEMS      every category, item cards, details and actions (use, equip, discard)
##   EQUIPMENT  primary / secondary / blaster mods / Grub / capsules / quick use / wearables
##   GRUBS      your Grub's model, bond, stats, abilities and development
##   CRAFTING   bandages anywhere, blaster mods at the lab's upgrade bench
## It never holds items itself: it reads and changes story.inventory, which
## the player's shots, the HUD and the save file all use.

const K := preload("res://scripts/ui/ui_kit.gd")
const TABS := [["items", "ITEMS", "info"], ["equip", "EQUIPMENT", "primary"], ["grubs", "GRUBS", "accent"], ["craft", "CRAFTING", "reward"],
		["profile", "PROFILE", "secondary"]]
const BAG_CATS := ["ammo", "materials", "consumables", "equipment"]
const DISC_ICONS := {"station": "guppy", "marks": "objective", "rack": "blaster", "chest": "chest",
		"pen": "guppy", "capsules": "ammo", "bench": "interact", "train": "enemy"}

signal closed

var story: Story
var at_bench := false
var _root: Control
var _bg: Control
var _content: Control
var _fg: Control
var _tab := "items"
var _cat := "materials"
var _sel := ""                 # selected entry key on the ITEMS tab
var _t := 0.0
var _open_t := 0.0
var _switch_t := 1.0           # tab-switch transition, 0 -> 1
var _tab_btns := {}
var _close_btn: PlateButton
var _toast := ""
var _toast_col := K.AMBER
var _toast_t := 0.0
var _confirm := ""             # discard waiting for a second press
var _new := {}                 # ids picked up since you last looked at them
var _fresh := {}               # id -> time it just arrived (pop animation)
var _cmp := ""                 # mod being compared on the EQUIPMENT tab
var _tip_src: Control          # card the tooltip belongs to
var _tip_t := 0.0
var _model: Node3D
var _area := Rect2()
var _anim := true              # cards play their appear animation on this build
var _detail: DetailPanel
var _acts: VBoxContainer


func _ready() -> void:
	layer = 59
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	_bg = Control.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.draw.connect(_draw_bg)
	_root.add_child(_bg)
	var bar := HBoxContainer.new()
	bar.name = "Tabs"
	bar.add_theme_constant_override("separation", 8)
	_root.add_child(bar)
	for t: Array in TABS:
		var tid: String = t[0]
		var b := PlateButton.new(t[1], func(): switch_tab(tid), K.role(t[2]))
		b.compact = true
		b.custom_minimum_size = Vector2(176, 44)
		bar.add_child(b)
		_tab_btns[tid] = b
	_close_btn = PlateButton.new("CLOSE", close_ui, K.role("secondary"))
	_close_btn.compact = true
	_close_btn.custom_minimum_size = Vector2(120, 44)
	_root.add_child(_close_btn)
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_content)
	_fg = Control.new()
	_fg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fg.draw.connect(_draw_fg)
	_root.add_child(_fg)
	if story:
		_hook()


func _hook() -> void:
	var inv: Inventory = story.inventory
	if not inv.added.is_connected(_on_added):
		inv.added.connect(_on_added)


func _on_added(id: String, _n: int) -> void:
	_new[id] = true
	_fresh[id] = _t


func is_open() -> bool:
	return _root != null and _root.visible


## Opens the pack on a tab (items / equip / grubs / craft), optionally on a
## category. at_bench: opened at the lab's upgrade bench (mod recipes work).
func open(tab: String = "items", cat: String = "", bench: bool = false) -> void:
	_hook()
	at_bench = bench
	_root.visible = true
	_open_t = 0.0
	_confirm = ""
	if cat != "":
		_cat = cat
	elif _entries(_cat).is_empty():
		_cat = _first_cat_with_items()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if story.main and story.main.player:
		story.main.player.release_inputs()
	_tab = ""
	# lay out before the first build, or a page built on open sees a zero-size area
	_layout()
	MenuScreen.ui("open")
	switch_tab(tab)


func close_ui() -> void:
	if not is_open():
		return
	_root.visible = false
	MenuScreen.ui("close")
	_clear_model()
	_free_content()
	_new.clear()
	get_tree().paused = false
	closed.emit()


func switch_tab(tab: String) -> void:
	if tab == _tab:
		return
	_tab = tab
	_switch_t = 0.0
	_confirm = ""
	_cmp = ""
	MenuScreen.ui("tab")
	rebuild()


func _first_cat_with_items() -> String:
	for c: Dictionary in Items.CATS:
		if not _entries(c.id).is_empty():
			return c.id
	return "materials"


func toast(msg: String, col: Color = K.AMBER) -> void:
	_toast = msg
	_toast_col = col
	_toast_t = 2.2


func _input(e: InputEvent) -> void:
	if not is_open():
		return
	var handled := false
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				close_ui()
				handled = true
			KEY_I:
				if _open_t > 0.15:
					close_ui()
				handled = true
			KEY_BRACKETLEFT, KEY_PAGEUP:
				_cycle_tab(-1)
				handled = true
			KEY_BRACKETRIGHT, KEY_PAGEDOWN:
				_cycle_tab(1)
				handled = true
			KEY_1, KEY_2, KEY_3, KEY_4:
				switch_tab(TABS[e.keycode - KEY_1][0])
				handled = true
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_LEFT_SHOULDER:
				_cycle_tab(-1)
				handled = true
			JOY_BUTTON_RIGHT_SHOULDER:
				_cycle_tab(1)
				handled = true
			JOY_BUTTON_B, JOY_BUTTON_BACK:
				close_ui()
				handled = true
	if handled:
		get_viewport().set_input_as_handled()


func _cycle_tab(d: int) -> void:
	var i := 0
	for k in TABS.size():
		if TABS[k][0] == _tab:
			i = k
	switch_tab(TABS[wrapi(i + d, 0, TABS.size())][0])


func _process(dt: float) -> void:
	if not is_open():
		return
	_t += dt
	_open_t += dt
	_switch_t = minf(_switch_t + dt / K.T_BASE, 1.0)
	_toast_t = maxf(_toast_t - dt, 0.0)
	_layout()
	var e := K.ease_out(_switch_t)
	_content.position.y += (1.0 - e) * 14.0
	_content.modulate.a = e
	for k in _tab_btns:
		(_tab_btns[k] as PlateButton).selected = k == _tab
	if _model and is_instance_valid(_model):
		_model.rotation.y += dt * 0.6
	# tooltip: a card hovered for a moment
	var hov := _root.get_viewport().gui_get_hovered_control()
	if hov is ItemCard or hov is SlotBox:
		if hov != _tip_src:
			_tip_src = hov
			_tip_t = 0.0
		_tip_t += dt
	else:
		_tip_src = null
		_tip_t = 0.0
	_bg.queue_redraw()
	_fg.queue_redraw()


func _layout() -> void:
	var vp := _root.get_viewport_rect().size
	_area = _calc_area(vp)
	var bar: Control = _root.get_node("Tabs")
	bar.position = _area.position + Vector2(24, 14)
	_close_btn.position = Vector2(_area.end.x - 144, _area.position.y + 14)
	_close_btn.size = Vector2(120, 44)
	_content.position = _area.position + Vector2(24, 72)
	_content.size = _area.size - Vector2(48, 72 + 40)


func _calc_area(vp: Vector2) -> Rect2:
	var w := minf(vp.x - 24.0, 1280.0)
	var h := minf(vp.y - 16.0, 720.0)
	return Rect2((vp - Vector2(w, h)) * 0.5, Vector2(w, h))


# ------------------------------------------------------------------ frame

func _draw_bg() -> void:
	if _area.size.x < 100.0:
		return   # first frame, before layout
	var vp := _bg.get_viewport_rect().size
	var a := K.ease_out(minf(_open_t / K.T_BASE, 1.0))
	_bg.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.0, 0.01, 0.03, 0.8 * a))
	var r := _area
	K.panel(_bg, K.cut_rect(r, [22, 6, 22, 6]), "terminal", a)
	K.grain(_bg, r.grow(-8), 63, a)
	K.brackets(_bg, r.grow(6), 22.0, K.ELECTRIC, 2.5, a)
	# angular header strip and a hazard notch, the gear-plate look
	var hdr := Rect2(r.position + Vector2(10, 64), Vector2(r.size.x - 20, 2))
	_bg.draw_rect(hdr, Color(K.ELECTRIC, 0.35 * a))
	K.hazard(_bg, Rect2(r.end.x - 260, r.position.y + 6, 90, 8), K.AMBER, 9.0)
	for c: Vector2 in [r.position + Vector2(14, 14), Vector2(r.end.x - 14, r.position.y + 14),
			Vector2(r.position.x + 14, r.end.y - 14), r.end - Vector2(14, 14)]:
		K.bolt(_bg, c, 3.2, a)
	# footer: capacity on the left, controls on the right
	var fy := r.end.y - 30
	var inv: Inventory = story.inventory
	var used := inv.slots_used()
	K.text(_bg, K.body(), Vector2(r.position.x + 26, fy + 18), "PACK", K.FS_SMALL, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
	var cx := r.position.x + 74
	for i in Items.BAG_SLOTS:
		var cr := Rect2(Vector2(cx + i * 11.0, fy + 6), Vector2(8, 14))
		var full := i < used
		var col := K.AMBER if used >= Items.BAG_SLOTS else (K.ELECTRIC_HI if used >= Items.BAG_SLOTS - 3 else K.TEAL)
		_bg.draw_rect(cr.grow(1), K.INK)
		_bg.draw_rect(cr, col if full else Color(0.16, 0.17, 0.24))
	K.text(_bg, K.display(), Vector2(cx + Items.BAG_SLOTS * 11.0 + 10, fy + 20), "%d / %d SLOTS" % [used, Items.BAG_SLOTS],
			K.FS_BODY, K.AMBER if used >= Items.BAG_SLOTS else K.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, 3)
	if story.main and story.main.pc_mode:
		var x := r.end.x - 26
		for h: Array in [["ESC", "CLOSE"], ["ENTER", "SELECT"], ["[  ]", "TABS"]]:
			var lw := K.text_w(K.body(), h[1], K.FS_SMALL)
			K.text(_bg, K.body(), Vector2(x - lw, fy + 18), h[1], K.FS_SMALL, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
			x -= lw + 8
			var kw := K.keycap_w(h[0], 24)
			K.keycap(_bg, Vector2(x - kw, fy), h[0], 24)
			x -= kw + 22


func _draw_fg() -> void:
	# toast
	if _toast_t > 0.0:
		var a := minf(_toast_t / 0.3, 1.0)
		var fs := K.FS_H3
		var w := K.text_w(K.display(), _toast, fs) + 60
		var r := Rect2(Vector2(_area.get_center().x - w * 0.5, _area.end.y - 96), Vector2(w, 44))
		K.panel(_fg, K.cut_rect(r, [10, 3, 10, 3]), "alert" if _toast_col == K.AMBER or _toast_col == K.DANGER else "reward", a)
		K.text(_fg, K.display(), Vector2(r.get_center().x, r.position.y + 31), _toast, fs, K.TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER, -1, a)
	# tooltip
	if _tip_src and is_instance_valid(_tip_src) and _tip_t > 0.45:
		var lines: Array = _tip_src.call("tip_lines")
		if lines.is_empty():
			return
		var a2 := minf((_tip_t - 0.45) / K.T_FAST, 1.0)
		var w2 := 0.0
		for ln: Array in lines:
			w2 = maxf(w2, K.text_w(K.display() if ln[2] else K.body(), ln[0], ln[1]))
		var h2 := 18.0
		for ln: Array in lines:
			h2 += ln[1] + 8.0
		var m := _fg.get_local_mouse_position() + Vector2(18, 18)
		var vp := _fg.get_viewport_rect().size
		m.x = minf(m.x, vp.x - w2 - 40)
		m.y = minf(m.y, vp.y - h2 - 10)
		var tr := Rect2(m, Vector2(w2 + 28, h2))
		K.panel(_fg, K.cut_rect(tr, [8, 2, 8, 2]), "menu", a2)
		var y := tr.position.y + 10
		for ln: Array in lines:
			y += ln[1] + 4
			K.text(_fg, K.display() if ln[2] else K.body(), Vector2(tr.position.x + 14, y), ln[0], ln[1], ln[3], HORIZONTAL_ALIGNMENT_LEFT, 3, a2)
			y += 4


# ------------------------------------------------------------------ building

## Every node of an inner widget class under the content area
## (find_children can't match inner classes by name).
func find_all(cls: Variant, under: Node = null) -> Array:
	var out: Array = []
	for c in (under if under else _content).get_children():
		if is_instance_of(c, cls):
			out.append(c)
		out.append_array(find_all(cls, c))
	return out


## Focus a control next frame, if it's still on screen by then.
static func focus_later(c: Control) -> void:
	var id := c.get_instance_id()   # by id: the card may be freed by then
	(func() -> void:
		var n := instance_from_id(id) as Control
		if n and n.is_inside_tree() and n.is_visible_in_tree():
			n.grab_focus()).call_deferred()


func _free_content() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()


func rebuild(animate: bool = true) -> void:
	if not is_open():
		return
	_anim = animate
	_clear_model()
	_free_content()
	_tip_src = null
	match _tab:
		"items": _build_items()
		"equip": _build_equip()
		"grubs": _build_grubs()
		"craft": _build_craft()
		"profile": _build_profile()


func _lbl(text: String, fs: int, col: Color, font: Font = null, wrap := false) -> Label:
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


func _vbox(sep: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


func _hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


func _button(text: String, col: Color, cb: Callable, w: float = 0.0) -> PlateButton:
	var b := PlateButton.new(text, cb, col)
	b.compact = true
	b.custom_minimum_size = Vector2(w, 42)
	return b


# ------------------------------------------------------------------ entries
## Everything shown on the ITEMS tab, as plain dictionaries:
##   key, id, n, name, desc, icon, tier, tag, kind (bag / equipped / weapon / grub / pen / quest / disc / unknown)

func _entries(cat: String) -> Array:
	var inv: Inventory = story.inventory
	var out: Array = []
	match cat:
		"weapons":
			for w: String in inv.weapons:
				out.append(_entry("w:" + w, w, 1, "weapon", "EQUIPPED" if inv.equipped.get("primary", "") == w else ""))
		"grubs":
			for gid: String in story.grubs:
				var g: Dictionary = story.grubs[gid]
				out.append({"key": "g:" + gid, "id": gid, "n": 1, "kind": "grub", "icon": "guppy", "tier": 2,
					"name": GrubData.display_name(g), "tag": "CHAMBERED", "important": true,
					"desc": "Obsidian Grit Grub. Rides in the blaster's cradle and comes back after every shot. Grub Bond %d%%." % int(g.bond)})
			if story.pen_guests.size() > 0:
				out.append({"key": "pen", "id": "pen", "n": story.pen_guests.size(), "kind": "pen", "icon": "guppy", "tier": 0,
					"name": "Rescued Grubs", "tag": "IN THE PEN",
					"desc": "Wild Grubs you brought home. They live in the play pen at the lab."})
		"quest":
			for k: String in story.carried:
				var d := Items.def(k)
				out.append({"key": "c:" + k, "id": k, "n": int(story.carried[k]), "kind": "quest", "icon": str(d.get("icon", k)),
					"tier": int(d.get("rarity", 0)), "name": str(d.get("name", k)), "tag": "BRING HOME", "important": true,
					"desc": "Raider loot, still in your arms. Take it to the stash chest by the Grub station to keep it."})
		"collectibles":
			pass
		"discoveries":
			for k: String in Items.DISCOVERIES:
				var dd: Dictionary = Items.DISCOVERIES[k]
				if story.seen.has(k):
					out.append({"key": "d:" + k, "id": k, "n": 1, "kind": "disc", "icon": str(DISC_ICONS.get(k, "objective")),
						"tier": 0, "name": str(dd.name), "tag": "", "desc": str(dd.desc)})
				else:
					out.append({"key": "d:" + k, "id": k, "n": 0, "kind": "unknown", "icon": "objective",
						"tier": 0, "name": "???", "tag": "", "desc": "Not found yet. Look around the lab."})
		_:
			var i := 0
			for s: Dictionary in inv.stacks():
				var d2 := Items.def(s.id)
				if str(d2.get("cat", "")) != cat:
					continue
				var tag := ""
				if inv.equipped.get("quick", "") == s.id:
					tag = "QUICK USE"
				out.append(_entry("s:%s:%d" % [s.id, i], s.id, int(s.n), "bag", tag))
				i += 1
			if cat == "equipment":
				for slot: String in ["mod_barrel", "mod_core", "mod_spring"]:
					var id := str(inv.equipped.get(slot, ""))
					if id != "":
						var e := _entry("e:" + slot, id, 1, "equipped", "EQUIPPED")
						e["slot"] = slot
						out.append(e)
	return out


func _entry(key: String, id: String, n: int, kind: String, tag: String) -> Dictionary:
	var d := Items.def(id)
	return {"key": key, "id": id, "n": n, "kind": kind, "icon": str(d.get("icon", id)), "tier": int(d.get("rarity", 0)),
		"name": str(d.get("name", id)), "desc": str(d.get("desc", "")), "tag": tag, "important": bool(d.get("important", false))}


func _cat_count(cat: String) -> int:
	var n := 0
	for e: Dictionary in _entries(cat):
		if e.kind != "unknown":
			n += int(e.n) if e.kind != "grub" else 1
	return n


# ------------------------------------------------------------------ ITEMS tab

func _build_items() -> void:
	var w := _content.size.x
	var h := _content.size.y
	# category rail
	var rail := _vbox(4)
	rail.position = Vector2.ZERO
	rail.size = Vector2(212, h)
	_content.add_child(rail)
	for c: Dictionary in Items.CATS:
		var cb := CatButton.new()
		cb.scr = self
		cb.cat = c
		cb.count = _cat_count(c.id)
		cb.custom_minimum_size = Vector2(212, (h - 4 * 8) / 9.0)
		rail.add_child(cb)
	# grid
	var gx := 228.0
	var dw := 360.0
	var gw := w - gx - dw - 16
	var title := _lbl(Items.cat_name(_cat), K.FS_H2, K.ELECTRIC_HI, K.display())
	title.position = Vector2(gx, -6)
	_content.add_child(title)
	var ents := _entries(_cat)
	var sub := _cat_sub(_cat, ents)
	var sl := _lbl(sub, K.FS_SMALL, K.TEXT_DIM)
	sl.position = Vector2(gx + 2, 34)
	_content.add_child(sl)
	var sc := ScrollContainer.new()
	sc.position = Vector2(gx, 62)
	sc.size = Vector2(gw, h - 62)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(sc)
	var cols := maxi(int((gw + 10) / 130.0), 2)
	var cw := (gw - 14 - (cols - 1) * 10) / cols
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)
	var found := false
	for e: Dictionary in ents:
		if e.key == _sel:
			found = true
	if not found:
		_sel = ents[0].key if not ents.is_empty() else ""
	var first: Control = null
	var i := 0
	for e: Dictionary in ents:
		var card := ItemCard.new()
		card.scr = self
		card.e = e
		card.born = _t + i * 0.035 if _anim else -10.0
		card.custom_minimum_size = Vector2(cw, cw * 1.22)
		card.selected = e.key == _sel
		grid.add_child(card)
		if first == null or e.key == _sel:
			first = card
		i += 1
	if ents.is_empty():
		var empty := _lbl(_empty_text(_cat), K.FS_BODY, K.TEXT_DIM, null, true)
		empty.custom_minimum_size = Vector2(gw - 20, 0)
		grid.add_child(empty)
	# details
	var dp := DetailPanel.new()
	dp.scr = self
	dp.position = Vector2(w - dw, 0)
	dp.size = Vector2(dw, h)
	_content.add_child(dp)
	_detail = dp
	_acts = _vbox(8)
	_content.add_child(_acts)
	_fill_detail(_sel_entry(ents))
	if first:
		focus_later(first)


## The detail panel and its buttons for one entry (no grid rebuild).
func _fill_detail(e: Dictionary) -> void:
	_detail.e = e
	for c in _acts.get_children():
		_acts.remove_child(c)
		c.queue_free()
	var btns := _actions(e)
	for b: Control in btns:
		_acts.add_child(b)
	# the column's bottom sits on the panel's bottom edge
	_acts.size = Vector2(_detail.size.x - 36, 0)
	_acts.position = _detail.position + Vector2(18, _detail.size.y - 18 - btns.size() * 50 + 8)


func _cat_sub(cat: String, ents: Array) -> String:
	match cat:
		"weapons": return "Weapons you own. The equipped one is in your hands."
		"ammo": return "Capsules: %d / %d on your belt." % [story.inventory.count("capsule"), Items.cap("capsule")]
		"grubs": return "Your Grub team."
		"equipment": return "Blaster mods. Equip them on the EQUIPMENT tab, or here."
		"materials": return "Raider loot and things you gather. Craft with them."
		"consumables": return "Use one now, or set it on the quick-use key."
		"quest": return "Things to take somewhere."
		"collectibles": return "Rare finds to keep."
		"discoveries": return "%d / %d found around the lab." % [ents.filter(func(x: Dictionary) -> bool: return x.kind == "disc").size(), Items.DISCOVERIES.size()]
	return ""


func _empty_text(cat: String) -> String:
	match cat:
		"collectibles": return "Nothing here yet. Collectibles come with later chapters."
		"quest": return "Nothing to deliver right now."
		"consumables": return "No consumables. Pull grass in the woods for fiber, then craft bandages."
		"materials": return "No materials yet. Raiders drop loot; grass gives fiber."
		"equipment": return "No mods yet. Craft them at the lab's upgrade bench."
		"weapons": return "No weapons yet."
		"ammo": return "No capsules. Refill at the capsule wall in the lab."
	return "Nothing here."


func _sel_entry(ents: Array) -> Dictionary:
	for e: Dictionary in ents:
		if e.key == _sel:
			return e
	return {}


func select_cat(cat: String) -> void:
	if cat == _cat:
		return
	_cat = cat
	_sel = ""
	_confirm = ""
	MenuScreen.ui("tab")
	rebuild()


func select_entry(e: Dictionary) -> void:
	_new.erase(e.get("id", ""))
	if e.key == _sel:
		return
	_sel = e.key
	_confirm = ""
	MenuScreen.tick()
	# only the detail side changes; the grid stays as it is
	for c in find_all(ItemCard):
		(c as ItemCard).selected = (c as ItemCard).e.key == _sel
	if _detail and is_instance_valid(_detail):
		_fill_detail(e)


func _refocus(key: String) -> void:
	if key == "":
		return
	for c in find_all(ItemCard):
		if (c as ItemCard).e.key == key:
			focus_later((c as ItemCard))


## Buttons for the selected entry. Every one of them changes the real pack.
func _actions(e: Dictionary) -> Array:
	var out: Array = []
	if e.is_empty():
		return out
	var inv: Inventory = story.inventory
	var id: String = e.id
	var d := Items.def(id)
	match str(e.kind):
		"weapon":
			if inv.equipped.get("primary", "") == id:
				out.append(_button("UNEQUIP", K.role("secondary"), func(): _do_unequip("primary")))
			else:
				out.append(_button("EQUIP", K.role("primary"), func(): _do_equip("primary", id)))
		"equipped":
			out.append(_button("UNEQUIP", K.role("secondary"), func(): _do_unequip(str(e.slot))))
		"bag":
			if d.has("heal"):
				out.append(_button("USE  (+%d HEALTH)" % int(d.heal), K.role("primary"), func(): _do_use(id)))
				if inv.equipped.get("quick", "") != id:
					out.append(_button("SET AS QUICK USE", K.role("info"), func(): _do_equip("quick", id)))
			if str(d.get("slot", "")).begins_with("mod_"):
				var cur := str(inv.equipped.get(d.slot, ""))
				out.append(_button("EQUIP" if cur == "" else "SWAP IN", K.role("primary"), func(): _do_equip(str(d.slot), id)))
			if id != "capsule":
				var key: String = e.key
				var one := _button("DISCARD 1" if _confirm != key + "1" else "PRESS AGAIN TO DISCARD", K.role("danger") if _confirm == key + "1" else K.role("secondary"),
						func(): _do_discard(key + "1", id, 1))
				out.append(one)
				if int(e.n) > 1:
					out.append(_button("DISCARD STACK" if _confirm != key + "all" else "PRESS AGAIN TO DISCARD", K.role("danger") if _confirm == key + "all" else K.role("secondary"),
							func(): _do_discard(key + "all", id, int(e.n))))
		"grub", "pen":
			out.append(_button("VIEW GRUB", K.role("accent"), func(): switch_tab("grubs")))
	return out


func _after_change(msg: String = "", col: Color = K.TEAL) -> void:
	story.save()
	if msg != "":
		toast(msg, col)
	var focus := _root.get_viewport().gui_get_focus_owner()
	var fk := ""
	if focus is ItemCard:
		fk = (focus as ItemCard).e.key
	rebuild(false)
	_refocus(fk)


func _do_equip(slot: String, id: String) -> void:
	var why := story.inventory.equip(slot, id)
	if why != "":
		toast(why)
		MenuScreen.ui("error")
		return
	story.main.sfx.play("lockin", -6.0, 0.0)
	_cmp = ""
	_after_change("%s EQUIPPED" % str(Items.def(id).get("name", id)).to_upper() if slot != "quick" else "SET AS QUICK USE")


func _do_unequip(slot: String) -> void:
	if slot == "primary" and not story.can_put_blaster_away():
		toast("YOU NEED THE BLASTER RIGHT NOW")
		return
	var why := story.inventory.unequip(slot)
	if why != "":
		toast(why)
		return
	MenuScreen.tick()
	_after_change("UNEQUIPPED", K.ELECTRIC_HI)


func _do_use(id: String) -> void:
	var why := story.use_item(id)
	if why != "":
		toast(why)
		return
	_after_change("+%d HEALTH" % int(Items.def(id).get("heal", 0)))


func _do_discard(ckey: String, id: String, n: int) -> void:
	if _confirm != ckey:
		_confirm = ckey
		MenuScreen.ui("error")
		_fill_detail(_detail.e)
		# keep focus on the same button
		for b in _acts.get_children():
			if (b as PlateButton).text.begins_with("PRESS AGAIN"):
				focus_later((b as PlateButton))
		return
	_confirm = ""
	story.inventory.remove(id, n)
	_sel = ""
	_after_change("DISCARDED", K.ELECTRIC_HI)


# ------------------------------------------------------------------ EQUIPMENT tab

func _build_equip() -> void:
	var inv: Inventory = story.inventory
	var w := _content.size.x
	var h := _content.size.y
	var colw := (w - 32) / 3.0
	# --- column A: weapons
	var a := _vbox(10)
	a.position = Vector2.ZERO
	a.size = Vector2(colw, h)
	_content.add_child(a)
	a.add_child(_lbl("WEAPONS", K.FS_H3, K.TEXT_LABEL, K.display()))
	var prim := SlotBox.new()
	prim.scr = self
	prim.slot = "primary"
	prim.big = true
	prim.custom_minimum_size = Vector2(colw, 250)
	a.add_child(prim)
	_add_blaster_preview(prim)
	var sec := SlotBox.new()
	sec.scr = self
	sec.slot = "secondary"
	sec.custom_minimum_size = Vector2(colw, 76)
	a.add_child(sec)
	var wear := WearPanel.new()
	wear.look = story.look
	wear.custom_minimum_size = Vector2(colw, 0)
	wear.size_flags_vertical = Control.SIZE_EXPAND_FILL
	a.add_child(wear)
	# --- column B: mods, stats, Grub
	var b := _vbox(10)
	b.position = Vector2(colw + 16, 0)
	b.size = Vector2(colw, h)
	_content.add_child(b)
	b.add_child(_lbl("BLASTER MODS", K.FS_H3, K.TEXT_LABEL, K.display()))
	var mods := _hbox(8)
	b.add_child(mods)
	for s: String in ["mod_barrel", "mod_core", "mod_spring"]:
		var sb := SlotBox.new()
		sb.scr = self
		sb.slot = s
		sb.custom_minimum_size = Vector2((colw - 16) / 3.0, 112)
		mods.add_child(sb)
	var st := StatsPanel.new()
	st.scr = self
	st.custom_minimum_size = Vector2(colw, 172)
	b.add_child(st)
	var gr := _hbox(8)
	b.add_child(gr)
	for s2: String in ["grub", "capsules"]:
		var sb2 := SlotBox.new()
		sb2.scr = self
		sb2.slot = s2
		sb2.custom_minimum_size = Vector2((colw - 8) / 2.0, 92)
		gr.add_child(sb2)
	# --- column C: the pack's equippables
	var c := _vbox(10)
	c.position = Vector2((colw + 16) * 2, 0)
	c.size = Vector2(colw, h)
	_content.add_child(c)
	c.add_child(_lbl("QUICK USE", K.FS_H3, K.TEXT_LABEL, K.display()))
	var q := SlotBox.new()
	q.scr = self
	q.slot = "quick"
	q.custom_minimum_size = Vector2(colw, 84)
	c.add_child(q)
	c.add_child(_lbl("IN YOUR PACK", K.FS_H3, K.TEXT_LABEL, K.display()))
	var hint_txt := "Drag a mod onto its slot, or select it. Drag an equipped mod back here to take it off." if story.main.pc_mode \
			else "Tap a mod to equip it. Tap an equipped mod to take it off."
	c.add_child(_lbl(hint_txt, K.FS_SMALL, K.TEXT_DIM, null, true))
	var drop := PackDrop.new()
	drop.scr = self
	drop.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(drop)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.position = Vector2(8, 8)
	drop.add_child(grid)
	var cw := (colw - 16 - 16) / 3.0
	var n := 0
	for s3: Dictionary in inv.stacks():
		var d := Items.def(s3.id)
		if not (str(d.get("slot", "")).begins_with("mod_") or d.has("heal")):
			continue
		var card := ItemCard.new()
		card.scr = self
		card.small = true
		card.e = _entry("s:%s:%d" % [s3.id, n], s3.id, int(s3.n), "bag", "QUICK USE" if inv.equipped.get("quick", "") == s3.id else "")
		card.born = _t + n * 0.035 if _anim else -10.0
		card.custom_minimum_size = Vector2(cw, cw * 1.15)
		grid.add_child(card)
		n += 1
	if n == 0:
		var l := _lbl("No mods or bandages in the pack. Craft mods at the lab's upgrade bench; bandages from grass fiber.", K.FS_SMALL, K.TEXT_DIM, null, true)
		l.custom_minimum_size = Vector2(colw - 20, 0)
		grid.add_child(l)
	focus_later(prim)


func _add_blaster_preview(host: Control) -> void:
	if not BlasterArt.available() or not story.inventory.weapons.has("grub_blaster"):
		return
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	svc.position = Vector2(14, 40)
	svc.size = Vector2(host.custom_minimum_size.x - 28, 150)
	host.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	svc.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var pivot := Node3D.new()
	pivot.position = Vector3(0, 0, 0)
	root.add_child(pivot)
	var holder := Node3D.new()
	holder.position = Vector3(0, -0.02, 0.24)
	pivot.add_child(holder)
	BlasterArt.build(holder)
	var cam := Camera3D.new()
	cam.fov = 28.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(1.55, 0.45, 0.0), Vector3(0, 0.02, 0))
	_lights(vp, K.ELECTRIC)
	_model = pivot


## PROFILE: you. A turntable of your character in the look you picked at the
## wardrobe, your vitals and loadout, and the field record (every job on the
## board with its stars). Everything is read from the live game.
func _build_profile() -> void:
	var w := _content.size.x
	var h := _content.size.y
	var left := _vbox(4)
	left.position = Vector2.ZERO
	left.size = Vector2(330, h)
	_content.add_child(left)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(330, maxf(h - 150.0, 220.0))
	left.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	svc.add_child(vp)
	var mroot := Node3D.new()
	vp.add_child(mroot)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.05, 4.6), Vector3(0, 0.95, 0))
	_lights(vp, PlayerLook.jacket_color(PlayerLook.normalize(story.look)))
	var pivot := Node3D.new()
	mroot.add_child(pivot)
	PlayerModel.build(pivot, story.look, true, "pose", 1.6)
	pivot.rotation.y = PI
	_model = pivot
	left.add_child(_lbl("YOU", K.FS_H1, K.TEXT_HI, K.display()))
	left.add_child(_lbl("FIELD PROFILE  ·  " + ("HOME" if story.place != "woods" else "IN THE WOODS"), K.FS_SMALL, K.TEXT_LABEL))
	var card := ProfileCard.new()
	card.story = story
	card.position = Vector2(354, 0)
	card.size = Vector2(w - 354, h)
	_content.add_child(card)


func _lights(vp: SubViewport, rim_col: Color) -> void:
	var key := DirectionalLight3D.new()
	key.light_energy = 1.4
	key.rotation_degrees = Vector3(-35, 30, 0)
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_energy = 1.0
	rim.light_color = rim_col
	rim.rotation_degrees = Vector3(-15, 200, 0)
	vp.add_child(rim)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.45, 0.65)
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)


func _clear_model() -> void:
	if _model and is_instance_valid(_model):
		_model.queue_free()
	_model = null


## What a slot holds right now, for SlotBox drawing.
func slot_item(slot: String) -> String:
	var inv: Inventory = story.inventory
	match slot:
		"grub": return "guppy"
		"capsules": return "capsule" if inv.count("capsule") > 0 else ""
		"secondary": return ""
	return str(inv.equipped.get(slot, ""))


## Clicking / Enter on a slot.
func slot_pressed(slot: String) -> void:
	var inv: Inventory = story.inventory
	var cur := slot_item(slot)
	match slot:
		"secondary":
			toast("NO SIDEARM YET")
		"primary":
			if cur != "":
				_do_unequip("primary")
			elif inv.weapons.has("grub_blaster"):
				_do_equip("primary", "grub_blaster")
			else:
				toast("NO WEAPON YET")
		"grub":
			switch_tab("grubs")
		"capsules":
			toast("REFILL AT THE CAPSULE WALL", K.ELECTRIC_HI)
		"quick":
			# cycle through the consumables you have, then empty
			var opts: Array = []
			for id: String in inv.counts:
				if Items.def(id).has("heal"):
					opts.append(id)
			if opts.is_empty():
				if cur != "":
					_do_unequip("quick")
				else:
					toast("NO CONSUMABLES. CRAFT BANDAGES FROM FIBER")
				return
			var i := opts.find(cur)
			if i < 0:
				_do_equip("quick", opts[0])
			elif i + 1 < opts.size():
				_do_equip("quick", opts[i + 1])
			else:
				_do_unequip("quick")
		_:
			if cur != "":
				_do_unequip(slot)
			else:
				# equip the first fitting mod from the pack
				for id2: String in inv.counts:
					if str(Items.def(id2).get("slot", "")) == slot:
						_do_equip(slot, id2)
						return
				toast("NO %s IN THE PACK" % str(Items.slot_def(slot).name))


func card_pressed(card: ItemCard) -> void:
	if _tab == "items":
		select_entry(card.e)
		return
	# EQUIPMENT tab: a pack card equips straight into its slot
	var d := Items.def(card.e.id)
	if d.has("heal"):
		_do_equip("quick", card.e.id)
	elif str(d.get("slot", "")) != "":
		_do_equip(str(d.slot), card.e.id)


# ------------------------------------------------------------------ GRUBS tab

func _build_grubs() -> void:
	var g: Dictionary = story.grubs.guppy
	var w := _content.size.x
	var h := _content.size.y
	var left := _vbox(4)
	left.position = Vector2.ZERO
	left.size = Vector2(340, h)
	_content.add_child(left)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(340, 250)
	left.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	svc.add_child(vp)
	var mroot := Node3D.new()
	vp.add_child(mroot)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.55, 1.9), Vector3(0, 0.22, 0))
	_lights(vp, GrubData.variant_color(g))
	var rig := GuppyRig.make(mroot, 0.95, "idle", "ground")
	rig.set_variant(GrubData.variant_color(g), g.variant != "nightglass")
	rig.personality = true
	rig.add_shadow()
	_model = rig
	left.add_child(_lbl(GrubData.display_name(g).to_upper(), K.FS_H1, K.TEXT_HI, K.display()))
	left.add_child(_lbl("OBSIDIAN GRIT GRUB  ·  CHAMBERED", K.FS_SMALL, K.VIOLET_HOT))
	var bm := LabComputer.BondMeter.new()
	bm.bond = float(g.bond)
	bm.custom_minimum_size = Vector2(320, 46)
	left.add_child(bm)
	# right side
	var right := _vbox(8)
	right.position = Vector2(364, 0)
	right.size = Vector2(w - 364, h)
	_content.add_child(right)
	var ranks := 0
	for sk: Dictionary in GrubData.SKILLS:
		ranks += GrubData.rank(g, sk.id)
	var chips := ChipRow.new()
	chips.chips = [["BOND LEVEL", "%d" % (int(float(g.bond)) / 10 + 1), K.VIOLET_HOT],
		["BOND POINTS", "%d" % int(g.bp), K.CYAN],
		["SKILL RANKS", "%d / %d" % [ranks, GrubData.SKILLS.size() * GrubData.MAX_RANK], K.TEAL],
		["MISSIONS", "%d" % int(g.missions), K.AMBER],
		["IN THE PEN", "%d" % story.pen_guests.size(), K.ELECTRIC_HI]]
	chips.custom_minimum_size = Vector2(0, 54)
	right.add_child(chips)
	var stats := _hbox(16)
	right.add_child(stats)
	var sc1 := _vbox(2)
	sc1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc2 := _vbox(2)
	sc2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(sc1)
	stats.add_child(sc2)
	var rows := [
		["DAMAGE", GrubData.damage(g), clampf(GrubData.damage(g) / (GrubData.BASE.damage * 1.25), 0, 1), "%.1f"],
		["SPEED", GrubData.speed(g), clampf(GrubData.speed(g) / (GrubData.BASE.speed * 1.25), 0, 1), "%.0f m/s"],
		["RETURN TIME", GrubData.return_time(g), clampf((GrubData.BASE["return"] * 1.25 - GrubData.return_time(g)) / (GrubData.BASE["return"] * 0.5), 0, 1), "%.2f s"],
		["POWER CHARGE", GrubData.charge_rate(g), clampf(GrubData.charge_rate(g) / (GrubData.BASE.charge * 1.25), 0, 1), "x%.2f"],
	]
	var k := 0
	for r: Array in rows:
		var sb := LabComputer.StatBar.new()
		sb.label = r[0]
		sb.value_text = r[3] % r[1]
		sb.fill = r[2]
		sb.custom_minimum_size = Vector2(0, 46)
		(sc1 if k < 2 else sc2).add_child(sb)
		k += 1
	right.add_child(_lbl("DEVELOPMENT", K.FS_H3, K.TEXT_LABEL, K.display()))
	var dev := DevTrack.new()
	dev.bond = float(g.bond)
	dev.custom_minimum_size = Vector2(0, 118)
	right.add_child(dev)
	right.add_child(_lbl("ABILITIES", K.FS_H3, K.TEXT_LABEL, K.display()))
	var ab := AbilityRow.new()
	ab.g = g
	ab.custom_minimum_size = Vector2(0, 74)
	right.add_child(ab)
	right.add_child(_lbl("Spend Bond Points, rename Guppy and pick colors at the lab computer.", K.FS_SMALL, K.TEXT_DIM))


# ------------------------------------------------------------------ CRAFTING tab

func _build_craft() -> void:
	var w := _content.size.x
	var h := _content.size.y
	var head := _lbl("CRAFTING", K.FS_H2, K.AMBER_HI, K.display())
	head.position = Vector2(0, -6)
	_content.add_child(head)
	var where := "AT THE UPGRADE BENCH: every recipe works here." if at_bench \
			else "Bandages craft anywhere. Blaster mods need the upgrade bench in the lab."
	var wl := _lbl(where, K.FS_SMALL, K.TEAL if at_bench else K.TEXT_DIM)
	wl.position = Vector2(2, 34)
	_content.add_child(wl)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.position = Vector2(0, 64)
	_content.add_child(grid)
	var cw := (w - 14) / 2.0
	var ch := (h - 64 - 14) / 2.0
	var first: Control = null
	for r: Dictionary in Items.RECIPES:
		var rc := RecipeCard.new()
		rc.scr = self
		rc.r = r
		rc.custom_minimum_size = Vector2(cw, ch)
		grid.add_child(rc)
		var why := story.inventory.craft_check(r.id, at_bench)
		rc.why = why
		var rid: String = r.id
		var b := _button("CRAFT" if why == "" else why, K.role("reward") if why == "" else K.role("secondary"), func(): _do_craft(rid), 220)
		b.position = Vector2(cw - 236, ch - 58)
		b.size = Vector2(220, 42)
		rc.add_child(b)
		if first == null:
			first = b
	if first:
		focus_later(first)


func _do_craft(rid: String) -> void:
	var why := story.inventory.craft(rid, at_bench)
	if why != "":
		toast(why)
		MenuScreen.ui("error")
		return
	story.main.sfx.play("power_ready", -6.0, 0.0)
	MenuScreen.ui("reward")
	var out: String = Items.recipe(rid).out
	var focus := _root.get_viewport().gui_get_focus_owner()
	var idx := -1
	if focus is PlateButton and focus.get_parent() is RecipeCard:
		idx = Items.RECIPES.find((focus.get_parent() as RecipeCard).r)
	story.save()
	toast("CRAFTED  %s" % str(Items.def(out).name).to_upper(), K.TEAL)
	rebuild(false)
	if idx >= 0:
		var cards := find_all(RecipeCard)
		if idx < cards.size():
			for ch in (cards[idx] as Node).get_children():
				if ch is PlateButton:
					focus_later((ch as PlateButton))


# ================================================================== widgets

## Draws an item icon; Grubs get the Guppy drawing.
static func draw_icon(ci: CanvasItem, name: String, c: Vector2, s: float, col: Color, t: float, alpha: float = 1.0) -> void:
	if name == "guppy":
		K.guppy(ci, c, s / 42.0, t, alpha)
	else:
		K.icon(ci, name, c, s, col, alpha)


## The biggest font size (down to `lo`) that fits `s` into `w`.
static func fit_fs(font: Font, s: String, w: float, hi: int, lo: int = K.FS_CAPTION) -> int:
	var fs := hi
	while fs > lo and K.text_w(font, s, fs) > w:
		fs -= 1
	return fs


## Word-wraps text into `w`; returns the y after the last line.
static func wrap_text(ci: CanvasItem, font: Font, pos: Vector2, s: String, fs: int, col: Color, w: float, max_lines: int = 99) -> float:
	var words: PackedStringArray = s.split(" ")
	var line := ""
	var y := pos.y
	var lines := 0
	for wd in words:
		if line != "" and K.text_w(font, line + wd, fs) > w:
			K.text(ci, font, Vector2(pos.x, y), line.strip_edges(), fs, col, HORIZONTAL_ALIGNMENT_LEFT, 3)
			lines += 1
			y += fs + 7
			line = ""
			if lines >= max_lines:
				return y
		line += wd + " "
	if line.strip_edges() != "":
		K.text(ci, font, Vector2(pos.x, y), line.strip_edges(), fs, col, HORIZONTAL_ALIGNMENT_LEFT, 3)
		y += fs + 7
	return y


class CatButton extends Control:
	var scr: InventoryScreen
	var cat: Dictionary
	var count := 0
	var _h := 0.0
	var _over := false

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func(): _over = true)
		mouse_exited.connect(func(): _over = false)

	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) \
				or (e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("ui_accept"):
			scr.select_cat(cat.id)
			accept_event()

	func _process(dt: float) -> void:
		_h = move_toward(_h, 1.0 if (_over or has_focus()) else 0.0, dt / K.T_FAST)
		queue_redraw()

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var on: bool = scr._cat == cat.id
		var r := Rect2(Vector2(_h * 4.0, 0), size)
		var col := K.ELECTRIC_HI if on else K.STEEL_HI
		var body := Color(0.1, 0.16, 0.3, 0.95) if on else Color(0.07, 0.08, 0.14, 0.9).lerp(Color(0.1, 0.12, 0.2, 0.95), _h)
		K.plate(self, K.skew_rect(r, 8.0), body, body.darkened(0.3), col.darkened(0.3) if not on else K.ELECTRIC, 2.5, 1.5)
		if on:
			draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(4, r.size.y - 12)), K.ELECTRIC_HI)
		InventoryScreen.draw_icon(self, str(cat.icon), r.position + Vector2(30, r.size.y * 0.5), minf(r.size.y * 0.62, 28.0),
				col if count > 0 else K.TEXT_OFF, 0.0)
		var fs := InventoryScreen.fit_fs(K.display(), str(cat.name), r.size.x - 100, K.FS_BODY)
		K.text(self, K.display(), r.position + Vector2(54, r.size.y * 0.5 + fs * 0.36), str(cat.name), fs,
				K.TEXT_HI if count > 0 or on else K.TEXT_OFF, HORIZONTAL_ALIGNMENT_LEFT, 3)
		if count > 0:
			K.text(self, K.display(), r.position + Vector2(r.size.x - 14, r.size.y * 0.5 + 7), str(count), K.FS_BODY,
					K.AMBER_HI, HORIZONTAL_ALIGNMENT_RIGHT, 3)


## An item card. Focusable, hover lifts it, selected gets the bright rim,
## arrivals pop, important items get a moving sheen. Bag mods and bandages
## can be dragged onto equipment slots.
class ItemCard extends Control:
	var scr: InventoryScreen
	var e: Dictionary
	var selected := false
	var small := false
	var born := 0.0
	var _h := 0.0
	var _over := false

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func():
			_over = true
			_hovered(true))
		mouse_exited.connect(func():
			_over = false
			_hovered(false))
		focus_entered.connect(func():
			_hovered(true)
			if scr._tab == "items" and not selected:
				scr.select_entry.call_deferred(e))
		focus_exited.connect(func(): _hovered(false))

	func _hovered(on: bool) -> void:
		if scr == null or scr._tab != "equip":
			return
		var d := Items.def(str(e.get("id", "")))
		if str(d.get("slot", "")).begins_with("mod_"):
			if on:
				scr._cmp = str(e.id)
			elif scr._cmp == str(e.id):
				scr._cmp = ""

	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed and not ev.double_click) \
				or ev.is_action_pressed("ui_accept"):
			if scr._tab == "items" and selected and ev.is_action_pressed("ui_accept"):
				# Enter on a selected card jumps to its first action
				if scr._acts and scr._acts.get_child_count() > 0:
					(scr._acts.get_child(0) as Control).grab_focus()
			else:
				scr.card_pressed(self)
			accept_event()
		elif ev is InputEventScreenTouch and ev.pressed:
			scr.card_pressed(self)
			accept_event()

	func _get_drag_data(_at: Vector2) -> Variant:
		if str(e.get("kind", "")) not in ["bag", "equipped"]:
			return null
		var d := Items.def(str(e.id))
		if not (str(d.get("slot", "")).begins_with("mod_") or d.has("heal")):
			return null
		var p := ItemCard.new()
		p.scr = scr
		p.e = e
		p.small = true
		p.size = Vector2(90, 104)
		p.modulate.a = 0.85
		var holder := Control.new()
		holder.add_child(p)
		p.position = -p.size * 0.5
		set_drag_preview(holder)
		return {"pack_item": str(e.id), "from": str(e.get("slot", ""))}

	func _process(dt: float) -> void:
		_h = move_toward(_h, 1.0 if (_over or has_focus()) else 0.0, dt / K.T_FAST)
		queue_redraw()

	func tip_lines() -> Array:
		if str(e.get("kind", "")) == "unknown":
			return []
		var d := Items.def(str(e.id))
		var t := int(e.get("tier", 0))
		var out: Array = [[str(e.name).to_upper(), K.FS_H3, true, K.TEXT_HI],
			["%s  ·  %s" % [K.rarity_name(t), Items.cat_name(str(d.get("cat", "")))] if not d.is_empty() else K.rarity_name(t), K.FS_SMALL, false, K.rarity_color(t).lightened(0.2)]]
		if d.has("heal"):
			out.append(["Restores %d health" % int(d.heal), K.FS_SMALL, false, K.TEAL])
		for k: String in d.get("mods", {}):
			out.append([InventoryScreen.mod_text(k, float(d.mods[k])), K.FS_SMALL, false, K.TEAL])
		if Items.stack_size(str(e.id)) > 1:
			out.append(["Stacks to %d" % Items.stack_size(str(e.id)), K.FS_SMALL, false, K.TEXT_DIM])
		return out

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var tier := int(e.get("tier", 0))
		var col := K.rarity_color(tier)
		var age := scr._t - born
		var a := clampf(age / K.T_BASE, 0.0, 1.0)
		if a <= 0.0:
			return
		var pop := 0.0
		var fresh_t: float = scr._fresh.get(str(e.get("id", "")), -10.0)
		if scr._t - fresh_t < 0.6:
			pop = 1.0 - (scr._t - fresh_t) / 0.6
		var lift := 4.0 * _h + (1.0 - K.ease_out(a)) * 10.0
		var r := Rect2(Vector2(0, -lift), size)
		if pop > 0.0:
			r = r.grow(pop * 5.0)
		var shape := K.cut_rect(r, [12, 3, 12, 3])
		var unknown: bool = str(e.get("kind", "")) == "unknown"
		if unknown:
			K.panel(self, shape, "card", 0.6 * a, K.STEEL.darkened(0.3))
			K.text(self, K.display(), Vector2(r.get_center().x, r.position.y + r.size.y * 0.48), "?", K.FS_H1, K.TEXT_OFF, HORIZONTAL_ALIGNMENT_CENTER, -1, a)
			K.text(self, K.body(), Vector2(r.get_center().x, r.end.y - 14), "NOT FOUND", K.FS_CAPTION, K.TEXT_OFF, HORIZONTAL_ALIGNMENT_CENTER, 3, a)
			return
		var glow := maxf(_h, 1.0 if selected else 0.0)
		if glow > 0.01 or pop > 0.0:
			draw_colored_polygon(K.grow(shape, 6.0), Color(col.lerp(K.WHITE, pop), (0.22 * glow + 0.5 * pop) * a))
		var rim := col.darkened(0.25).lerp(col, _h)
		if selected:
			rim = K.WHITE
		K.panel(self, shape, "card", a, rim)
		draw_colored_polygon(K.cut_rect(Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, 4)), [3, 0, 0, 0]), Color(col, 0.9 * a))
		var ic := r.position + Vector2(r.size.x * 0.5, r.size.y * (0.4 if not small else 0.38))
		for k in 3:
			draw_circle(ic, r.size.x * (0.32 - k * 0.07), Color(col, (0.05 + k * 0.03) * a))
		InventoryScreen.draw_icon(self, str(e.icon), ic + Vector2(0, sin(scr._t * 2.0) * 2.0 * _h), r.size.x * 0.4, col.lerp(K.WHITE, 0.2), scr._t, a)
		# important items: a slow sheen across the card
		if bool(e.get("important", false)):
			var sx := fposmod(scr._t * 70.0, r.size.x * 2.6) - r.size.x * 0.6
			var p0 := r.position + Vector2(sx, 8)
			draw_colored_polygon(PackedVector2Array([p0, p0 + Vector2(14, 0), p0 + Vector2(-16, r.size.y - 16), p0 + Vector2(-30, r.size.y - 16)]), Color(1, 1, 1, 0.07 * a))
			K.rarity_gem(self, r.position + Vector2(16, 24), 6.0, 3, a)
		var n := int(e.get("n", 1))
		if n > 1:
			var cs := "x%d" % n
			var fs_c := K.FS_BODY
			var cw := K.text_w(K.display(), cs, fs_c) + 14
			var cr := Rect2(Vector2(r.end.x - cw - 6, r.position.y + 14), Vector2(cw, 24))
			K.plate(self, K.skew_rect(cr, 5), Color(K.INK, 0.85), Color(K.INK, 0.85), col.darkened(0.2), 2.0, 1.5, a)
			K.text(self, K.display(), cr.get_center() + Vector2(0, 7), cs, fs_c, K.TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER, 0, a)
		var nm := str(e.name).to_upper()
		var fs := InventoryScreen.fit_fs(K.display(), nm, r.size.x - 12, K.FS_BODY if not small else K.FS_SMALL + 1)
		K.text(self, K.display(), Vector2(r.get_center().x, r.end.y - (30 if not small else 24)), nm, fs, K.TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER, 3, a)
		var tag := str(e.get("tag", ""))
		if scr._new.has(str(e.get("id", ""))) and tag == "":
			tag = "NEW"
		if tag != "":
			var tc := K.TEAL if tag in ["EQUIPPED", "CHAMBERED", "QUICK USE"] else (K.AMBER if tag != "NEW" else K.ELECTRIC_HI)
			var tw := K.text_w(K.body(), tag, K.FS_CAPTION) + 12
			var tr := Rect2(Vector2(r.position.x + 6, r.end.y - 20), Vector2(tw, 16)) if small \
					else Rect2(Vector2(r.get_center().x - tw * 0.5, r.end.y - 22), Vector2(tw, 17))
			if small:
				tr.position = Vector2(r.get_center().x - tw * 0.5, r.position.y + r.size.y * 0.62)
			draw_rect(tr, Color(tc.darkened(0.55), 0.95 * a))
			K.text(self, K.body(), Vector2(tr.get_center().x, tr.end.y - 3), tag, K.FS_CAPTION, tc.lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER, 0, a)
		elif not small:
			K.rarity_pips(self, Vector2(r.get_center().x - 21, r.end.y - 16), tier, a)


static func mod_text(stat: String, mult: float) -> String:
	var pct := int(round((mult - 1.0) * 100.0))
	match stat:
		"damage": return "Damage +%d%%" % pct
		"charge": return "Obsidian charge +%d%%" % pct
		"return": return "Return time %d%%" % pct
		"speed": return "Launch speed +%d%%" % pct
	return "%s x%.2f" % [stat, mult]


class DetailPanel extends Control:
	var scr: InventoryScreen
	var e: Dictionary

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var r := Rect2(Vector2.ZERO, size)
		if e.is_empty() or str(e.get("kind", "")) == "unknown":
			K.panel(self, K.cut_rect(r, [18, 4, 18, 4]), "card", 0.7)
			K.text(self, K.body(), Vector2(size.x * 0.5, size.y * 0.45), "Select an item" if e.is_empty() else "Not found yet",
					K.FS_BODY, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, 3)
			return
		var tier := int(e.get("tier", 0))
		var col := K.rarity_color(tier)
		K.panel(self, K.cut_rect(r, [18, 4, 18, 4]), "card", 1.0, col.darkened(0.2))
		# header art on a rarity glow
		var art := Rect2(Vector2(14, 14), Vector2(size.x - 28, 120))
		K.fill_grad(self, K.cut_rect(art, [10, 2, 10, 2]), Color(col, 0.28), Color(K.PURPLE_DEEP, 0.6))
		for k in 4:
			draw_circle(art.get_center(), 56 - k * 10, Color(col, 0.05 + k * 0.03))
		InventoryScreen.draw_icon(self, str(e.icon), art.get_center() + Vector2(0, sin(scr._t * 1.6) * 3.0), 92, col.lerp(K.WHITE, 0.25), scr._t)
		K.rarity_gem(self, art.position + Vector2(art.size.x - 18, 18), 9.0, tier)
		var y := art.end.y + 34
		var nm := str(e.name).to_upper()
		var fs := InventoryScreen.fit_fs(K.display(), nm, size.x - 36, K.FS_H2, K.FS_H3)
		K.text(self, K.display(), Vector2(18, y), nm, fs, K.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, -1)
		y += 24
		var d := Items.def(str(e.id))
		var sub := K.rarity_name(tier)
		if not d.is_empty():
			sub += "  ·  " + Items.cat_name(str(d.cat))
		K.text(self, K.body(), Vector2(18, y), sub, K.FS_SMALL, col.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, 3)
		K.rarity_pips(self, Vector2(size.x - 62, y - 10), tier)
		y += 26
		y = InventoryScreen.wrap_text(self, K.body(), Vector2(18, y), str(e.desc), K.FS_BODY - 1, K.TEXT, size.x - 36, 4)
		y += 4
		# numbers
		var rows: Array = []
		var n := int(e.get("n", 1))
		var kind := str(e.get("kind", ""))
		if kind == "bag" or kind == "quest":
			var st := Items.stack_size(str(e.id))
			var total := scr.story.inventory.count(str(e.id)) if kind == "bag" else n
			rows.append(["QUANTITY", "%d" % total + ("  (stack %d / %d)" % [n, st] if st > 1 and kind == "bag" else "")])
			if Items.cap(str(e.id)) > 0:
				rows.append(["CARRY LIMIT", "%d" % Items.cap(str(e.id))])
		if d.has("heal"):
			rows.append(["HEALS", "+%d" % int(d.heal)])
		for k: String in d.get("mods", {}):
			rows.append(["EFFECT", InventoryScreen.mod_text(k, float(d.mods[k]))])
		if str(d.get("slot", "")) != "":
			rows.append(["SLOT", str(Items.slot_def(str(d.slot)).get("name", d.slot))])
		if kind == "weapon":
			var g: Dictionary = scr.story.grubs.guppy
			var bs := Items.blaster_stats(g, scr.story.inventory.equipped_mods())
			rows.append(["DAMAGE", "%.1f" % bs.damage])
			rows.append(["RETURN TIME", "%.2f s" % bs["return"]])
		for row: Array in rows:
			if y > size.y - 150:
				break
			K.text(self, K.body(), Vector2(18, y + 12), row[0], K.FS_SMALL, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
			K.text(self, K.display(), Vector2(size.x - 18, y + 13), row[1], K.FS_BODY, K.TEXT_HI, HORIZONTAL_ALIGNMENT_RIGHT, 3)
			y += 26


## One equipment slot. Accepts drops of the right item; equipped mods can be
## dragged back to the pack.
class SlotBox extends Control:
	var scr: InventoryScreen
	var slot := ""
	var big := false
	var _h := 0.0
	var _over := false
	var _drop_ok := 0.0

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func(): _over = true)
		mouse_exited.connect(func(): _over = false)

	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) \
				or (e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("ui_accept"):
			scr.slot_pressed(slot)
			accept_event()

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		if not (data is Dictionary and data.has("pack_item")):
			return false
		var d := Items.def(str(data.pack_item))
		var ok := str(d.get("slot", "")) == slot or (slot == "quick" and d.has("heal"))
		_drop_ok = 1.0 if ok else -1.0
		return ok and str(data.get("from", "")) != slot

	func _drop_data(_at: Vector2, data: Variant) -> void:
		scr._do_equip(slot, str(data.pack_item))

	func _get_drag_data(_at: Vector2) -> Variant:
		var cur := scr.slot_item(slot)
		if cur == "" or not slot.begins_with("mod_"):
			return null
		var p := Label.new()
		p.text = str(Items.def(cur).name).to_upper()
		p.add_theme_font_override("font", K.display())
		p.add_theme_font_size_override("font_size", K.FS_H3)
		set_drag_preview(p)
		return {"pack_item": cur, "from": slot}

	func _process(dt: float) -> void:
		_h = move_toward(_h, 1.0 if (_over or has_focus()) else 0.0, dt / K.T_FAST)
		_drop_ok = move_toward(_drop_ok, 0.0, dt * 4.0)
		queue_redraw()

	func tip_lines() -> Array:
		var sd := Items.slot_def(slot)
		var cur := scr.slot_item(slot)
		var out: Array = [[str(sd.get("name", slot)), K.FS_H3, true, K.TEXT_HI]]
		if sd.has("locked"):
			out.append([str(sd.locked), K.FS_SMALL, false, K.AMBER])
		elif cur != "" and Items.exists(cur):
			out.append([str(Items.def(cur).name), K.FS_SMALL, false, K.TEXT])
			for k: String in Items.def(cur).get("mods", {}):
				out.append([InventoryScreen.mod_text(k, float(Items.def(cur).mods[k])), K.FS_SMALL, false, K.TEAL])
		else:
			out.append(["Empty", K.FS_SMALL, false, K.TEXT_DIM])
		return out

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var sd := Items.slot_def(slot)
		var r := Rect2(Vector2(0, -3.0 * _h), size)
		var shape := K.cut_rect(r, [12, 3, 12, 3])
		var cur := scr.slot_item(slot)
		var locked := sd.has("locked")
		var tier := 0
		var icon := ""
		var nm := ""
		if slot == "grub":
			var g: Dictionary = scr.story.grubs.guppy
			icon = "guppy"
			nm = GrubData.display_name(g).to_upper()
			tier = 2
		elif cur != "":
			var d := Items.def(cur)
			icon = str(d.get("icon", cur))
			nm = str(d.get("name", cur)).to_upper()
			tier = int(d.get("rarity", 0))
		var col := K.rarity_color(tier) if cur != "" or slot == "grub" else K.STEEL
		var rim := col.lerp(K.WHITE, _h * 0.4)
		if _drop_ok > 0.0:
			rim = K.TEAL
		elif _drop_ok < 0.0:
			rim = K.DANGER
		if _h > 0.01:
			draw_colored_polygon(K.grow(shape, 6.0), Color(col, 0.2 * _h))
		K.panel(self, shape, "card", 1.0 if not locked else 0.55, rim)
		K.text(self, K.body(), r.position + Vector2(12, 22), str(sd.get("name", slot)), K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
		if locked:
			K.icon(self, "lockpad", r.position + Vector2(r.size.x - 34, r.size.y * 0.5), 34, K.TEXT_OFF)
			K.text(self, K.display(), r.position + Vector2(14, r.size.y - 18), str(sd.locked).to_upper(), K.FS_BODY, K.TEXT_OFF, HORIZONTAL_ALIGNMENT_LEFT, 3)
			return
		if big:
			# the 3D blaster preview sits in the middle; name + status below
			if cur == "":
				K.icon(self, "blaster", r.get_center() + Vector2(0, -10), 110, Color(0.25, 0.26, 0.34))
				K.text(self, K.display(), Vector2(r.get_center().x, r.end.y - 22), "EMPTY HANDS", K.FS_H3, K.TEXT_OFF, HORIZONTAL_ALIGNMENT_CENTER, 3)
			else:
				if not BlasterArt.available():
					K.icon(self, icon, r.get_center() + Vector2(0, -10), 110, col.lerp(K.WHITE, 0.2))
				K.text(self, K.display(), Vector2(r.position.x + 16, r.end.y - 20), nm, K.FS_H3, K.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, 3)
				K.text(self, K.body(), Vector2(r.end.x - 16, r.end.y - 22), "EQUIPPED", K.FS_SMALL, K.TEAL, HORIZONTAL_ALIGNMENT_RIGHT, 3)
				K.rarity_gem(self, Vector2(r.end.x - 20, r.position.y + 18), 8.0, tier)
			return
		var ic := Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + 2) if r.size.x < 160 \
				else Vector2(r.position.x + 44, r.position.y + r.size.y * 0.58)
		var isz := minf(r.size.y * 0.42, 46.0)
		if cur == "" and slot != "grub":
			draw_arc(ic, isz * 0.5, 0, TAU, 24, Color(K.STEEL, 0.5), 2.0)
			draw_line(ic - Vector2(8, 0), ic + Vector2(8, 0), Color(K.STEEL, 0.6), 2.0)
			draw_line(ic - Vector2(0, 8), ic + Vector2(0, 8), Color(K.STEEL, 0.6), 2.0)
		else:
			InventoryScreen.draw_icon(self, icon, ic, isz, col.lerp(K.WHITE, 0.2), scr._t)
		if r.size.x < 160:
			var label := nm if cur != "" else "EMPTY"
			var fs := InventoryScreen.fit_fs(K.display(), label, r.size.x - 12, K.FS_SMALL + 1)
			K.text(self, K.display(), Vector2(r.get_center().x, r.end.y - 10), label, fs, K.TEXT_HI if cur != "" else K.TEXT_OFF, HORIZONTAL_ALIGNMENT_CENTER, 3)
		else:
			var tx := r.position.x + 84
			var label2 := nm if (cur != "" or slot == "grub") else "EMPTY"
			var fs2 := InventoryScreen.fit_fs(K.display(), label2, r.end.x - tx - 12, K.FS_H3)
			K.text(self, K.display(), Vector2(tx, r.position.y + r.size.y * 0.5 + 4), label2, fs2, K.TEXT_HI if label2 != "EMPTY" else K.TEXT_OFF, HORIZONTAL_ALIGNMENT_LEFT, 3)
			var sub := ""
			match slot:
				"capsules":
					sub = "%d / %d ON BELT" % [scr.story.inventory.count("capsule"), Items.cap("capsule")]
				"grub":
					sub = "BOND %d%%" % int(scr.story.grubs.guppy.bond)
				"quick":
					if cur != "":
						sub = "%d LEFT" % scr.story.inventory.count(cur)
						if scr.story.main.pc_mode:
							K.keycap(self, Vector2(r.end.x - 46, r.position.y + 10), "X", 28)
			if sub != "":
				var fs3 := InventoryScreen.fit_fs(K.body(), sub, r.end.x - tx - 10, K.FS_SMALL)
				K.text(self, K.body(), Vector2(tx, r.position.y + r.size.y * 0.5 + 26), sub, fs3, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)


## Drop an equipped mod here to put it back in the pack.
class PackDrop extends Control:
	var scr: InventoryScreen
	var _hot := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		var ok: bool = data is Dictionary and str(data.get("from", "")).begins_with("mod_")
		if ok:
			_hot = 1.0
		return ok

	func _drop_data(_at: Vector2, data: Variant) -> void:
		scr._do_unequip(str(data.from))

	func _process(dt: float) -> void:
		_hot = move_toward(_hot, 0.0, dt * 4.0)
		queue_redraw()

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var r := Rect2(Vector2.ZERO, size)
		K.fill_grad(self, K.cut_rect(r, [10, 2, 10, 2]), Color(0.05, 0.08, 0.15, 0.7), Color(0.02, 0.03, 0.08, 0.7))
		draw_polyline(K.cut_rect(r, [10, 2, 10, 2]) + PackedVector2Array([K.cut_rect(r, [10, 2, 10, 2])[0]]),
				Color(K.TEAL if _hot > 0.0 else K.ELECTRIC.darkened(0.4), 0.5 + 0.5 * _hot), 2.0)


## The current blaster numbers; with a mod under the cursor, what it would change.
class StatsPanel extends Control:
	var scr: InventoryScreen

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var r := Rect2(Vector2.ZERO, size)
		K.panel(self, K.cut_rect(r, [12, 3, 12, 3]), "terminal")
		var inv: Inventory = scr.story.inventory
		var g: Dictionary = scr.story.grubs.guppy
		var mods := inv.equipped_mods()
		var cur := Items.blaster_stats(g, mods)
		var cmp := {}
		var title := "BLASTER STATS"
		if scr._cmp != "":
			var d := Items.def(scr._cmp)
			var slot := str(d.get("slot", ""))
			var m2: Array = []
			for s: String in ["mod_barrel", "mod_core", "mod_spring"]:
				var id := scr._cmp if s == slot else str(inv.equipped.get(s, ""))
				if id != "":
					m2.append(id)
			cmp = Items.blaster_stats(g, m2)
			title = "WITH %s" % str(d.name).to_upper()
		K.text(self, K.body(), Vector2(14, 22), title, K.FS_SMALL, K.ELECTRIC_HI if cmp.is_empty() else K.TEAL, HORIZONTAL_ALIGNMENT_LEFT, 3)
		if not inv.weapon_ready():
			K.text(self, K.body(), Vector2(size.x - 14, 22), "NOT EQUIPPED", K.FS_SMALL, K.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, 3)
		var y := 48.0
		var rh := (size.y - 54.0) / Items.STAT_ROWS.size()
		for row: Array in Items.STAT_ROWS:
			var k: String = row[0]
			K.text(self, K.body(), Vector2(14, y + 6), row[1], K.FS_SMALL, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
			var v: float = cmp.get(k, cur[k])
			var vx := size.x - 14
			if not cmp.is_empty() and absf(float(cmp[k]) - float(cur[k])) > 0.0001:
				var better: bool = (float(cmp[k]) > float(cur[k])) == bool(row[3])
				var dv := float(cmp[k]) - float(cur[k])
				var ds := ("+" if dv > 0 else "") + (row[2] as String).replace("x", "").replace(" m/s", "").replace(" s", "") % dv
				K.text(self, K.display(), Vector2(vx, y + 7), ds, K.FS_BODY, K.TEAL if better else K.DANGER, HORIZONTAL_ALIGNMENT_RIGHT, 3)
				vx -= K.text_w(K.display(), ds, K.FS_BODY) + 12
			K.text(self, K.display(), Vector2(vx, y + 7), row[2] % v, K.FS_BODY, K.TEXT_HI, HORIZONTAL_ALIGNMENT_RIGHT, 3)
			y += rh


## Ryder's outfit, read from the wardrobe look (changed at the wardrobe).
class WearPanel extends Control:
	var look: Dictionary

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var r := Rect2(Vector2.ZERO, size)
		K.panel(self, K.cut_rect(r, [12, 3, 12, 3]), "card", 0.9)
		K.text(self, K.body(), Vector2(14, 22), "WEARING", K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
		K.text(self, K.body(), Vector2(size.x - 14, 22), "CHANGE AT THE WARDROBE", K.FS_CAPTION, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, 3)
		var slots: Array = PlayerLook.SLOT_ORDER
		var colw := (size.x - 28) / 2.0
		var rows := int(ceil(slots.size() / 2.0))
		var rh := minf((size.y - 34) / rows, 26.0)
		for i in slots.size():
			var s: String = slots[i]
			var x := 14 + (i % 2) * colw
			var y := 34 + (i / 2) * rh + rh * 0.7
			var nm := str(PlayerLook.SLOT_NAMES.get(s, s))
			K.text(self, K.body(), Vector2(x, y), nm, K.FS_CAPTION, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
			var v := PlayerLook.option_name(s, str(look.get(s, "")))
			var vx := K.text_w(K.body(), "GOGGLES", K.FS_CAPTION) + 10
			var fs := InventoryScreen.fit_fs(K.body(), v, colw - vx - 10, K.FS_SMALL)
			if K.text_w(K.body(), v, fs) > colw - vx - 10:
				v = v.split(" + ")[0]   # still too long: first part only
			K.text(self, K.body(), Vector2(x + vx, y), v, fs, K.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 3)


## The right side of PROFILE: vitals, loadout and the field record.
class ProfileCard extends Control:
	var story: Story
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		if size.x < 200.0 or size.y < 200.0 or story == null:
			return
		var p: Player = story.main.player
		var colw := (size.x - 20.0) * 0.5
		# --- vitals + loadout
		var a := Rect2(Vector2.ZERO, Vector2(colw, size.y))
		K.panel(self, K.cut_rect(a, [14, 4, 14, 4]), "card")
		K.grain(self, a.grow(-5), 7)
		K.header(self, Vector2(18, 12), colw - 36, "VITALS", "", K.BRASS, K.TEAL, _t, K.FS_H3)
		var hp := clampf(p.health / 100.0, 0.0, 1.0) if p else 1.0
		K.icon(self, "health", Vector2(30, 72), 22, K.TEAL if hp > 0.3 else K.DANGER)
		K.cell(self, Rect2(Vector2(50, 63), Vector2(colw - 170, 16)), 5.0, K.TEAL if hp > 0.3 else K.DANGER, hp)
		K.text(self, K.display(), Vector2(colw - 18, 80), "%d / 100" % int(round(hp * 100.0)), K.FS_H3, K.TEXT_HI, HORIZONTAL_ALIGNMENT_RIGHT, -1)
		var inv: Inventory = story.inventory
		var bandages := inv.count("bandage")
		K.text(self, K.body(), Vector2(50, 104), "%d BANDAGE%s  ·  HEAL 35 EACH" % [bandages, "" if bandages == 1 else "S"], K.FS_CAPTION, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
		K.header(self, Vector2(18, 124), colw - 36, "LOADOUT", "", K.BRASS, K.ELECTRIC, _t, K.FS_H3)
		var rows := []
		var wpn := str(inv.equipped.get("primary", ""))
		rows.append(["blaster", "WEAPON", (str(Items.def(wpn).name) if wpn != "" else "Nothing equipped").to_upper(),
				("HOLSTERED" if p and not p.drawn else "DRAWN") if wpn != "" else ""])
		var g: Dictionary = story.grubs.get("guppy", {})
		rows.append(["guppy", "CHAMBERED", GrubData.display_name(g).to_upper(), "BOND %d%%" % int(float(g.get("bond", 0.0)))])
		var mods := inv.equipped_mods()
		rows.append(["mod_barrel", "MODS", "%d / 3 FITTED" % mods.size(), ""])
		rows.append(["ammo", "CAPSULES", "%d / 9" % inv.count("capsule"), ""])
		var y := 182.0
		for r in rows:
			if y > size.y - 30.0:
				break
			if r[0] == "guppy":
				K.guppy(self, Vector2(32, y), 0.42, _t, 0.8)
			else:
				K.icon(self, r[0], Vector2(32, y), 24, K.ELECTRIC_HI)
			K.text(self, K.body(), Vector2(56, y - 6), r[1], K.FS_MICRO, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
			K.text(self, K.display(), Vector2(56, y + 16), r[2], K.FS_H3 - 2, K.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, -1)
			if r[3] != "":
				K.text(self, K.body(), Vector2(colw - 18, y + 12), r[3], K.FS_CAPTION, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, 3)
			y += 50.0
		# --- field record
		var b := Rect2(Vector2(colw + 20.0, 0), Vector2(colw, size.y))
		K.panel(self, K.cut_rect(b, [14, 4, 14, 4]), "card")
		K.grain(self, b.grow(-5), 8)
		var jobs := 0
		var stars := 0
		var list: Array = story.missions.list if story.missions else []
		for m in list:
			jobs += int(bool(m.get("done", false)))
			stars += int(m.get("stars", 0))
		K.header(self, b.position + Vector2(18, 12), colw - 36, "FIELD RECORD", "THIS BOARD", K.BRASS, K.AMBER, _t, K.FS_H3)
		var yy := b.position.y + 74.0
		if list.is_empty():
			K.text(self, K.body(), b.position + Vector2(20, 80), "No jobs posted yet. Check the lab computer.", K.FS_SMALL, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
		for m in list:
			var done := bool(m.get("done", false))
			var row := Rect2(Vector2(b.position.x + 14, yy), Vector2(colw - 28, 46))
			draw_rect(row, Color(K.INK, 0.35))
			draw_rect(Rect2(row.position, Vector2(3, row.size.y)), K.TEAL if done else K.STEEL)
			K.text(self, K.display(), row.position + Vector2(14, 29), str(m.get("title", "JOB")), K.FS_H3 - 2, K.TEXT_HI if done else K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1)
			for k in 3:
				var sc := Vector2(row.end.x - 70 + k * 22, row.get_center().y)
				_star(sc, 8.0, k < int(m.get("stars", 0)))
			yy += 54.0
		var cells := [["JOBS DONE", str(maxi(jobs, int(g.get("missions", 0)))), K.TEXT_HI], ["STARS", str(maxi(stars, int(g.get("stars", 0)))), K.AMBER_HI],
				["IN THE PEN", str(story.pen_guests.size()), K.ELECTRIC_HI]]
		var cw := (colw - 36.0) / 3.0
		for i in 3:
			var x := b.position.x + 18 + i * cw
			K.text(self, K.body(), Vector2(x, size.y - 50), cells[i][0], K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
			K.text(self, K.display(), Vector2(x, size.y - 18), cells[i][1], K.FS_H2, cells[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1)

	func _star(c: Vector2, r: float, on: bool) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var rr := r if i % 2 == 0 else r * 0.45
			pts.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * rr)
		draw_colored_polygon(pts, K.AMBER if on else Color(0.16, 0.15, 0.22))
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, K.INK, 2.0, true)


class ChipRow extends Control:
	var chips: Array = []

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var n := chips.size()
		var w := (size.x - (n - 1) * 8.0) / n
		for i in n:
			var c: Array = chips[i]
			var r := Rect2(Vector2(i * (w + 8.0), 0), Vector2(w, size.y))
			K.panel(self, K.cut_rect(r, [8, 2, 8, 2]), "card", 0.95, (c[2] as Color).darkened(0.3))
			K.text(self, K.body(), r.position + Vector2(10, 18), c[0], K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
			K.text(self, K.display(), r.position + Vector2(10, 44), c[1], K.FS_H3, c[2], HORIZONTAL_ALIGNMENT_LEFT, 3)


## Bond 0..100 with every milestone on it: power moves and color variants.
class DevTrack extends Control:
	var bond := 0.0

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var marks: Array = []
		for mv: Dictionary in GrubData.POWER_MOVES:
			marks.append([float(mv.bond), str(mv.name), K.VIOLET_HOT])
		for v: Array in GrubData.VARIANTS:
			if float(v[3]) > 0.0:
				marks.append([float(v[3]), str(v[1]), v[2]])
		var x0 := 12.0
		var x1 := size.x - 12.0
		var y := 46.0
		var br := Rect2(Vector2(x0, y - 7), Vector2(x1 - x0, 14))
		K.cell_bg(self, br, 4.0)
		K.cell_fill(self, br, 4.0, K.VIOLET, bond / 100.0)
		marks.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var i := 0
		for m: Array in marks:
			var x := lerpf(x0, x1, float(m[0]) / 100.0)
			var got := bond >= float(m[0])
			var c: Color = m[2] if got else K.TEXT_OFF
			draw_colored_polygon(K.ngon(Vector2(x, y), 9.0, 4, 0.0), K.INK)
			draw_colored_polygon(K.ngon(Vector2(x, y), 6.5, 4, 0.0), c)
			# four label lanes (two above, two below) so close milestones don't collide
			var ty: float = [y - 16.0, y + 30.0, y - 34.0, y + 48.0][i % 4]
			draw_line(Vector2(x, y), Vector2(x, ty - (5.0 if ty > y else -4.0)), Color(c, 0.35), 1.0)
			var lbl := "%s %d%%" % [m[1], int(m[0])]
			var al := HORIZONTAL_ALIGNMENT_CENTER
			var tx := x
			if x + K.text_w(K.body(), lbl, K.FS_CAPTION) * 0.5 > size.x:
				al = HORIZONTAL_ALIGNMENT_RIGHT
				tx = size.x
			K.text(self, K.body(), Vector2(tx, ty), lbl, K.FS_CAPTION, c.lightened(0.2) if got else K.TEXT_OFF, al, 3)
			i += 1
		K.text(self, K.body(), Vector2(x0, size.y - 4), "Bond grows with missions, fights and time together.", K.FS_CAPTION, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)


class AbilityRow extends Control:
	var g: Dictionary

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var w := (size.x - 10) / 2.0
		var burst := GrubData.burst_unlocked(g)
		var items := [
			["LAUNCH", "Fire Guppy at a target. He rides back to the blaster.", true, "%.0f damage" % GrubData.damage(g)],
			["OBSIDIAN BURST", "Living-glass launch: shards and a shockwave.", burst, ("%.0f damage" % GrubData.burst_damage(g)) if burst else "AT %d%% BOND" % int(GrubData.BURST_BOND)],
		]
		for i in 2:
			var it: Array = items[i]
			var r := Rect2(Vector2(i * (w + 10), 0), Vector2(w, size.y))
			var on: bool = it[2]
			K.panel(self, K.cut_rect(r, [10, 2, 10, 2]), "card", 0.95, K.VIOLET if on else K.STEEL.darkened(0.3))
			K.text(self, K.display(), r.position + Vector2(14, 28), it[0], K.FS_H3, K.TEXT_HI if on else K.TEXT_OFF, HORIZONTAL_ALIGNMENT_LEFT, 3)
			K.text(self, K.body(), r.position + Vector2(r.size.x - 14, 26), it[3], K.FS_SMALL, K.TEAL if on else K.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, 3)
			var fs := InventoryScreen.fit_fs(K.body(), it[1], r.size.x - 28, K.FS_SMALL)
			K.text(self, K.body(), r.position + Vector2(14, 56), it[1], fs, K.TEXT if on else K.TEXT_OFF, HORIZONTAL_ALIGNMENT_LEFT, 3)


class RecipeCard extends Control:
	var scr: InventoryScreen
	var r: Dictionary
	var why := ""

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		var out: String = r.out
		var d := Items.def(out)
		var tier := int(d.get("rarity", 0))
		var col := K.rarity_color(tier)
		var ok := why == ""
		var rr := Rect2(Vector2.ZERO, size)
		K.panel(self, K.cut_rect(rr, [14, 3, 14, 3]), "card", 1.0, col if ok else col.darkened(0.45))
		var art := Rect2(Vector2(14, 14), Vector2(110, size.y - 28))
		K.fill_grad(self, K.cut_rect(art, [10, 2, 10, 2]), Color(col, 0.25), Color(K.PURPLE_DEEP, 0.6))
		InventoryScreen.draw_icon(self, str(d.get("icon", out)), art.get_center(), 70, col.lerp(K.WHITE, 0.2), scr._t)
		K.rarity_gem(self, art.position + Vector2(art.size.x - 14, 14), 7.0, tier)
		var x := 140.0
		K.text(self, K.display(), Vector2(x, 38), str(d.name).to_upper(), K.FS_H3, K.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, 3)
		var st := "ANYWHERE" if str(r.station) == "" else "UPGRADE BENCH"
		var stc := K.TEAL if str(r.station) == "" or scr.at_bench else K.AMBER
		K.text(self, K.body(), Vector2(size.x - 16, 34), st, K.FS_CAPTION, stc, HORIZONTAL_ALIGNMENT_RIGHT, 3)
		var eff := ""
		if d.has("heal"):
			eff = "Heals %d" % int(d.heal)
		for k: String in d.get("mods", {}):
			eff = InventoryScreen.mod_text(k, float(d.mods[k]))
		K.text(self, K.body(), Vector2(x, 62), eff, K.FS_SMALL, K.TEAL, HORIZONTAL_ALIGNMENT_LEFT, 3)
		# cost chips: have / need
		var cx := x
		var cy := 80.0
		for k2: String in r.cost:
			var need := int(r.cost[k2])
			var have := scr.story.inventory.count(k2)
			var enough := have >= need
			var cw := 104.0
			var cr := Rect2(Vector2(cx, cy), Vector2(cw, 44))
			K.plate(self, K.cut_rect(cr, [6, 2, 6, 2]), Color(0.06, 0.06, 0.12), Color(0.03, 0.03, 0.07), K.TEAL.darkened(0.2) if enough else K.DANGER.darkened(0.2), 2.0, 1.5)
			K.icon(self, str(Items.def(k2).get("icon", k2)), cr.position + Vector2(22, 22), 28, K.rarity_color(int(Items.def(k2).get("rarity", 0))).lerp(K.WHITE, 0.2))
			K.text(self, K.display(), cr.position + Vector2(cw - 10, 30), "%d/%d" % [have, need], K.FS_BODY, K.TEXT_HI if enough else K.DANGER.lightened(0.3), HORIZONTAL_ALIGNMENT_RIGHT, 3)
			cx += cw + 8
		if cy + 44 + 18 < size.y - 58:
			K.text(self, K.body(), Vector2(x, cy + 64), "MAKES  %d" % int(r.n) + ("   ·   YOU HAVE %d" % scr.story.inventory.owned(out)), K.FS_CAPTION, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
