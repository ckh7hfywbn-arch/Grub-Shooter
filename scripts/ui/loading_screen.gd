class_name LoadingScreen
extends CanvasLayer
## Shown while the woods, the cabin and the lab get built.
## Logo over a boot console: a machined terminal plate that logs each build
## step (done steps tick off), a cell bar with Guppy running along it and the
## percent, and a FIELD NOTE card with a tip.

const K := preload("res://scripts/ui/ui_kit.gd")
const TIPS := [
	"Land hits with Guppy to fill the Obsidian meter, then right click for a Burst.",
	"Guppy comes back to the blaster on his own after every launch.",
	"Press H to put the blaster away. Guppy rides on your shoulder.",
	"Press E to pick things up. Click to throw them. G drops them.",
	"Ryder's lab is under the cabin. Look for the hatch in the floor.",
	"Bring loot home and stash it in the chest by the Grub station.",
	"Raiders strafe. Lead your shots a little.",
]
const TOUCH_TIPS := [
	"Land hits with Guppy to fill the Obsidian meter, then tap POWER for a Burst.",
	"Guppy comes back to the blaster on his own after every launch.",
	"Tap HOLSTER to put the blaster away. Guppy rides on your shoulder.",
	"Walk up to things and tap the prompt to use them.",
	"Ryder's lab is under the cabin. Look for the hatch in the floor.",
	"Bring loot home and stash it in the chest by the Grub station.",
	"Raiders strafe. Lead your shots a little.",
]

var progress := 0.0
var label := "Building the woods"
var _shown := 0.0
var _t := 0.0
var _tip := 0
var _c: Control
var _fade := 1.0
var _log: Array[String] = []   # finished steps, newest last


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tip = randi() % TIPS.size()
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_STOP
	_c.draw.connect(_draw_it)
	add_child(_c)


func step(p: float, what: String) -> void:
	if what != label and label != "":
		_log.append(label)
		if _log.size() > 3:
			_log.pop_front()
	progress = p
	label = what
	_shown = progress   # frames are sparse while building, so snap
	_c.queue_redraw()


func finish() -> void:
	progress = 1.0
	_shown = 1.0
	var tw := create_tween()
	tw.tween_property(self, "_fade", 0.0, 0.5)
	await tw.finished
	queue_free()


func _process(dt: float) -> void:
	_t += dt
	if fmod(_t, 4.0) < dt:
		_tip = (_tip + 1) % TIPS.size()
	_c.modulate.a = _fade
	_c.queue_redraw()


func _draw_it() -> void:
	var vp := _c.get_viewport_rect().size
	K.fill_grad(_c, PackedVector2Array([Vector2.ZERO, Vector2(vp.x, 0), vp, Vector2(0, vp.y)]),
			Color(0.07, 0.03, 0.14), Color(0.01, 0.01, 0.03))
	for i in int(vp.x / 30.0) + 30:
		var x := i * 30.0 - vp.y * 0.5 + fmod(_t * 18.0, 30.0)
		_c.draw_line(Vector2(x, 0), Vector2(x + vp.y * 0.5, vp.y), Color(K.VIOLET, 0.025), 10.0)
	var sy := fmod(_t * 18.0, 6.0)
	while sy < vp.y:
		_c.draw_line(Vector2(0, sy), Vector2(vp.x, sy), Color(0, 0, 0, 0.08), 1.0)
		sy += 6.0
	var k := clampf(vp.y / 900.0, 0.6, 1.3)
	Logo.draw(_c, Vector2(vp.x * 0.5, vp.y * 0.28), k, _t)
	# boot console
	var w := minf(640.0, vp.x * 0.74)
	var ph := 150.0
	var pr := Rect2(Vector2(vp.x * 0.5 - w * 0.5, vp.y * 0.5), Vector2(w, ph))
	K.panel(_c, K.cut_rect(pr, [16, 4, 16, 4]), "terminal")
	K.grain(_c, pr.grow(-6), 5)
	K.brackets(_c, pr.grow(6), 16.0, K.ELECTRIC, 2.0)
	K.lamp(_c, pr.position + Vector2(20, 20), 4.0, K.TEAL, true, 0.5 + 0.5 * sin(_t * 6.0))
	K.stencil(_c, pr.position + Vector2(34, 25), "RYDER-NET  //  FIELD BOOT", K.ELECTRIC_HI)
	K.text(_c, K.display(), Vector2(pr.end.x - 18, pr.position.y + 30), "%d%%" % int(_shown * 100.0), K.FS_H3, K.CYAN, HORIZONTAL_ALIGNMENT_RIGHT, -1)
	K.rule(_c, pr.position + Vector2(16, 38), Vector2(pr.end.x - 16, pr.position.y + 38), K.ELECTRIC.darkened(0.3))
	# step log: finished steps tick off, the current one blinks a cursor
	K.text(_c, K.body(), Vector2(pr.position.x + 22, pr.position.y + 60), "STEP %02d" % (_log.size() + 1), K.FS_CAPTION, K.TEAL, HORIZONTAL_ALIGNMENT_LEFT, 3)
	var cur := label.to_upper() + ("_" if fmod(_t, 0.8) < 0.45 else "")
	K.text(_c, K.display(), Vector2(pr.position.x + 22, pr.position.y + 88), cur, 26, K.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1)
	if not _log.is_empty():
		K.text(_c, K.body(), Vector2(pr.end.x - 18, pr.position.y + 60), "DONE  " + _log[-1].to_upper(), K.FS_CAPTION, K.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, 3)
	# progress cells
	var n := 24
	var bw := w - 44.0
	var cw := bw / n - 3.0
	var y := pr.end.y - 36.0
	var x0 := pr.position.x + 22.0
	for i in n:
		var cr := Rect2(Vector2(x0 + i * (cw + 3.0), y), Vector2(cw, 16))
		K.cell_bg(_c, cr, 5.0)
		var f := clampf(_shown * n - i, 0.0, 1.0)
		if f > 0.0:
			K.cell_fill(_c, cr, 5.0, K.VIOLET.lerp(K.CYAN, float(i) / n), f)
	# Guppy running along the bar
	var gx := x0 + bw * _shown
	K.guppy(_c, Vector2(gx, y - 14 + absf(sin(_t * 9.0)) * -5.0), 0.55, _t)
	# field note
	var touch := not (OS.has_feature("pc") or (OS.has_feature("web") and not DisplayServer.is_touchscreen_available())) or "--touch" in OS.get_cmdline_user_args()
	var tip: String = (TOUCH_TIPS if touch else TIPS)[_tip]
	var tw := maxf(K.text_w(K.body(), tip, 15) + 60.0, 320.0)
	var tr := Rect2(Vector2(vp.x * 0.5 - tw * 0.5, vp.y - 104), Vector2(tw, 62))
	K.panel(_c, K.cut_rect(tr, [10, 2, 10, 2]), "card")
	_c.draw_rect(Rect2(tr.position + Vector2(5, 8), Vector2(3, tr.size.y - 16)), K.TEAL)
	K.text(_c, K.body(), tr.position + Vector2(24, 22), "FIELD NOTE", K.FS_CAPTION, K.TEXT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, 3)
	K.text(_c, K.body(), tr.position + Vector2(24, 46), tip, 15, K.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 3)
