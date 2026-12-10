class_name TitleScreen
extends MenuScreen
## The first thing you see: a slow camera drifting around Ryder's cabin,
## the logo, and Continue / New Game / Settings / Credits / Quit.

signal started(new_game: bool)

var has_save := false
var save_done := false   # the save is past the opening (Continue goes to the cabin)
var cam: Camera3D
var _orbit := 0.0
var _confirm_new := false
var save_info := {}   # place, bond, bp, jobs, stars, name (filled by main from the save)


func _ready() -> void:
	layer = 70
	dim_alpha = 0.0
	super._ready()
	pages = {
		"main": _fill_main,
		"settings": fill_settings,
		"controls": fill_controls,
		"credits": fill_credits,
	}


func begin() -> void:
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.far = 260.0
	main.add_child(cam)
	Look.add_outline(cam)
	cam.make_current()
	_place_cam()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	open_menu("main")


func _fill_main() -> void:
	_confirm_new = false
	set_style("rail")
	if has_save:
		add_button("CONTINUE", func(): _start(false), K.role("primary"),
				"Back to the cabin" if save_done else "Back to the opening, your look is kept")
	var ng := add_button("NEW GAME", func(): pass, K.role("accent"), "Start from the opening")
	ng.pressed.connect(func():
		if has_save and not _confirm_new:
			_confirm_new = true
			ng.text = "START OVER?"
			ng.sub = "Press again. All progress is erased."
			ng.accent = K.DANGER
			ui("error")
			return
		_start(true))
	add_button("SETTINGS", func(): show_page("settings"), K.role("secondary"), "Graphics, audio, controls, accessibility")
	add_button("CONTROLS", func(): show_page("controls"), K.role("secondary"))
	add_button("CREDITS", func(): show_page("credits"), K.role("secondary"))
	if not OS.has_feature("web") and OS.get_name() not in ["iOS", "Android"]:
		var q := add_button("QUIT", func(): get_tree().quit(), K.role("danger"))
		q.sound = "back"


## The save file card next to the rail: where you are and how Guppy is doing.
func side_card_size() -> Vector2:
	return Vector2(300, 232) if has_save and current_page() == "main" else Vector2.ZERO


func draw_side_card(c: Control) -> void:
	var w := c.size.x
	K.stencil(c, Vector2(18, 24), "SAVE FILE  01", K.ELECTRIC_HI)
	K.lamp(c, Vector2(w - 22, 19), 4.0, K.TEAL, true, 0.5 + 0.5 * sin(_t * 2.0))
	K.rule(c, Vector2(18, 34), Vector2(w - 18, 34), K.ELECTRIC.darkened(0.2))
	var place: String = save_info.get("place", "RYDER'S CABIN" if save_done else "THE OPENING")
	K.text(c, K.display(), Vector2(18, 70), place, K.FS_H2, K.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, -1)
	K.text(c, K.body(), Vector2(18, 92), "Continue picks up here" if save_done else "The opening replays, your look is kept",
			K.FS_CAPTION, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
	# Guppy and the bond
	var gp := Rect2(Vector2(14, 108), Vector2(w - 28, 64))
	c.draw_rect(gp, Color(K.INK, 0.45))
	K.guppy(c, gp.position + Vector2(38, 34), 0.62, _t, 0.8)
	var nm: String = save_info.get("name", "GUPPY")
	K.text(c, K.display(), gp.position + Vector2(78, 26), nm.to_upper(), K.FS_H3, K.VIOLET_HOT, HORIZONTAL_ALIGNMENT_LEFT, -1)
	var bond := float(save_info.get("bond", 44.0)) / 100.0
	var br := Rect2(gp.position + Vector2(78, 36), Vector2(gp.size.x - 92, 12))
	K.cell(c, br, 4.0, K.VIOLET, bond)
	K.text(c, K.body(), gp.position + Vector2(78, 62), "BOND %d%%" % int(bond * 100.0), K.FS_MICRO, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 3)
	# jobs and stars
	var jobs := int(save_info.get("jobs", 0))
	var stars := int(save_info.get("stars", 0))
	K.text(c, K.body(), Vector2(18, 198), "JOBS DONE", K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
	K.text(c, K.display(), Vector2(18, 222), str(jobs), K.FS_H3, K.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, -1)
	K.text(c, K.body(), Vector2(118, 198), "STARS", K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
	K.text(c, K.display(), Vector2(118, 222), str(stars), K.FS_H3, K.AMBER_HI, HORIZONTAL_ALIGNMENT_LEFT, -1)
	K.text(c, K.body(), Vector2(196, 198), "BOND PTS", K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
	K.text(c, K.display(), Vector2(196, 222), str(int(save_info.get("bp", 0))), K.FS_H3, K.VIOLET_HOT, HORIZONTAL_ALIGNMENT_LEFT, -1)


func _start(new_game: bool) -> void:
	close_menu()
	started.emit(new_game)
	cam.queue_free()


func _place_cam() -> void:
	var c := Vector3(2.0, 0.0, 3.0)
	var a := -PI * 0.5 + 0.55 + sin(_orbit * 0.12) * 0.55
	var p := c + Vector3(cos(a) * 15.0, 0, sin(a) * 15.0)
	p.y = main.world.height_at(p.x, p.z) + 3.4 + sin(_orbit * 0.2) * 0.5
	cam.position = p
	cam.look_at(c + Vector3(0, 2.6, 0))


func _process(dt: float) -> void:
	if not is_open():
		return
	_orbit += dt
	if cam and is_instance_valid(cam):
		_place_cam()
	var vp := _root.get_viewport_rect().size
	var on_main := _stack.size() <= 1
	var k := clampf(vp.y / 900.0, 0.55, 1.2)
	panel_offset = Vector2(-vp.x * 0.27, 0) if on_main else Vector2.ZERO
	panel_top = (vp.y * 0.2 + 120.0 * k) if on_main else -1.0
	super._process(dt)


func _draw_bg() -> void:
	var vp := _bg.get_viewport_rect().size
	# darker on the left so the menu reads over the scene
	_bg.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(vp.x * 0.62, 0), Vector2(vp.x * 0.45, vp.y), Vector2(0, vp.y)]),
			PackedColorArray([Color(0.01, 0.0, 0.04, 0.78), Color(0.01, 0.0, 0.04, 0.0), Color(0.01, 0.0, 0.04, 0.0), Color(0.01, 0.0, 0.04, 0.85)]))
	_bg.draw_rect(Rect2(0, vp.y - 60, vp.x, 60), Color(0, 0, 0, 0.35))
	var k := clampf(vp.y / 900.0, 0.55, 1.2)
	if _stack.size() <= 1:
		Logo.draw(_bg, Vector2(vp.x * 0.23, vp.y * 0.13), k * 0.85, _t)
	K.text(_bg, K.body(), Vector2(vp.x - 24, vp.y - 22), "EARLY BUILD  /  CREATED BY STEWEY", 13, Color(0.8, 0.78, 0.9, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 3)
