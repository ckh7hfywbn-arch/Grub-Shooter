class_name Wardrobe
extends CanvasLayer
## Your look, one slot at a time: jacket colorway, hair, pants, boots,
## gloves, goggles, armor and gear. A turntable shows the result live.
## Left/Right (or the arrows) change the item, Up/Down or the tabs change
## the slot, Enter or Done saves it.

const K := preload("res://scripts/ui/ui_kit.gd")

signal closed(outfit: String)

var outfit := "default"
var look := PlayerLook.defaults()
var _slot := 0
var _tabs: Array[Button] = []
var _slot_label: Label
var _vp: SubViewport
var _model_root: Node3D
var _model: Node3D
var _name: Label
var _spin := 0.0
var _root: Control


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


## `current` is a PlayerLook dictionary (or an old outfit id).
func open(current: Variant) -> void:
	look = PlayerLook.normalize(current)
	outfit = look.color
	_slot = 0
	if _model:
		_model.queue_free()
	_model = PlayerModel.build(_model_root, look, true, "pose", 1.3)
	_show_outfit()
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	closed.emit(outfit)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var title := Label.new()
	title.text = "WARDROBE"
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.offset_top = 36
	title.add_theme_font_override("font", K.display())
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", K.VIOLET_HOT)
	title.add_theme_color_override("font_outline_color", K.INK)
	title.add_theme_constant_override("outline_size", 8)
	_root.add_child(title)

	var tabs := HBoxContainer.new()
	tabs.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tabs.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tabs.offset_top = 104
	tabs.add_theme_constant_override("separation", 8)
	_root.add_child(tabs)
	for i in PlayerLook.SLOT_ORDER.size():
		var slot: String = PlayerLook.SLOT_ORDER[i]
		var tb := _btn(PlayerLook.SLOT_NAMES[slot], func(): _pick_slot(i), 0)
		tb.custom_minimum_size = Vector2(0, 40)
		tb.add_theme_font_size_override("font_size", 20)
		tabs.add_child(tb)
		_tabs.append(tb)

	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_CENTER)
	svc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	svc.grow_vertical = Control.GROW_DIRECTION_BOTH
	svc.offset_left = -260
	svc.offset_right = 260
	svc.offset_top = -240
	svc.offset_bottom = 230
	_root.add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.size = Vector2i(520, 500)
	_vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(_vp)
	_model_root = Node3D.new()
	_vp.add_child(_model_root)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.05, 3.5)
	cam.fov = 38.0
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.0, 3.6), Vector3(0, 0.92, 0))
	var key := DirectionalLight3D.new()
	key.light_energy = 1.6
	key.light_color = Color(1.0, 0.9, 0.85)
	key.rotation_degrees = Vector3(-30, 30, 0)
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_energy = 1.0
	rim.light_color = Color(0.6, 0.5, 1.0)
	rim.rotation_degrees = Vector3(-20, 200, 0)
	_vp.add_child(rim)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.4, 0.6)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	_name = Label.new()
	_name.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_name.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_name.offset_top = -170
	_name.offset_left = -300
	_name.offset_right = 300
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_override("font", K.display())
	_name.add_theme_font_size_override("font_size", 40)
	_name.add_theme_color_override("font_color", K.WHITE)
	_name.add_theme_color_override("font_outline_color", K.INK)
	_name.add_theme_constant_override("outline_size", 7)
	_root.add_child(_name)
	_slot_label = Label.new()
	_slot_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_slot_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_slot_label.offset_top = -196
	_slot_label.offset_left = -300
	_slot_label.offset_right = 300
	_slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slot_label.add_theme_font_override("font", K.display())
	_slot_label.add_theme_font_size_override("font_size", 20)
	_slot_label.add_theme_color_override("font_color", K.VIOLET_HOT)
	_root.add_child(_slot_label)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.offset_top = -100
	row.offset_bottom = -40
	row.add_theme_constant_override("separation", 20)
	_root.add_child(row)
	row.add_child(_btn("<", func(): _step(-1), 70))
	row.add_child(_btn("DONE", func(): close(), 200))
	row.add_child(_btn(">", func(): _step(1), 70))


func _btn(text: String, cb: Callable, w: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 58)
	b.add_theme_font_override("font", K.display())
	b.add_theme_font_size_override("font_size", 28)
	for st: String in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": K.MIDNIGHT_HI, "hover": K.VIOLET, "pressed": K.VIOLET_HOT}[st]
		sb.border_color = K.VIOLET_HOT
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(5)
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	return b


## Next / previous item in the current slot.
func _step(d: int) -> void:
	var slot: String = PlayerLook.SLOT_ORDER[_slot]
	var opts := PlayerLook.ids(slot)
	var i := maxi(opts.find(look[slot]), 0)
	look[slot] = opts[(i + d + opts.size()) % opts.size()]
	outfit = look.color
	_show_outfit()


func _pick_slot(i: int) -> void:
	_slot = (i + PlayerLook.SLOT_ORDER.size()) % PlayerLook.SLOT_ORDER.size()
	_show_outfit()


func _show_outfit() -> void:
	var slot: String = PlayerLook.SLOT_ORDER[_slot]
	var opts := PlayerLook.ids(slot)
	_name.text = PlayerLook.option_name(slot, look[slot])
	_slot_label.text = "%s   %d / %d" % [PlayerLook.SLOT_NAMES[slot], opts.find(look[slot]) + 1, opts.size()]
	for i in _tabs.size():
		_tabs[i].modulate = Color(1, 1, 1) if i == _slot else Color(0.6, 0.6, 0.7)
	if _model:
		PlayerModel.apply_look(_model, look)


func _process(dt: float) -> void:
	if visible and _model:
		_spin += dt * 0.7
		_model.rotation.y = PI + sin(_spin) * 0.9


func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_LEFT, KEY_A:
			_step(-1)
		KEY_RIGHT, KEY_D:
			_step(1)
		KEY_UP, KEY_W:
			_pick_slot(_slot - 1)
		KEY_DOWN, KEY_S, KEY_TAB:
			_pick_slot(_slot + 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_ESCAPE:
			close()
	get_viewport().set_input_as_handled()
