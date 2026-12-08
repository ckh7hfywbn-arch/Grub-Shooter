class_name LoadingScreen
extends CanvasLayer
## Shown while the woods, the cabin and the lab get built.
## Logo, a cell progress bar with Guppy running along it, and a tip.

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
		_c.draw_line(Vector2(x, 0), Vector2(x + vp.y * 0.5, vp.y), Color(K.VIOLET, 0.035), 10.0)
	var k := clampf(vp.y / 900.0, 0.6, 1.3)
	Logo.draw(_c, Vector2(vp.x * 0.5, vp.y * 0.36), k, _t)
	# progress cells
	var w := minf(620.0, vp.x * 0.7)
	var n := 24
	var cw := w / n - 3.0
	var y := vp.y * 0.66
	var x0 := vp.x * 0.5 - w * 0.5
	var pr := Rect2(Vector2(x0 - 16, y - 12), Vector2(w + 26, 42))
	K.plate(_c, K.cut_rect(pr, [10, 4, 10, 4]), Color(K.MIDNIGHT_HI, 0.9), Color(K.MIDNIGHT, 0.9), K.BRASS.darkened(0.2), 3.0, 2.0)
	for i in n:
		var cr := Rect2(Vector2(x0 + i * (cw + 3.0), y), Vector2(cw, 18))
		K.cell_bg(_c, cr, 5.0)
		var f := clampf(_shown * n - i, 0.0, 1.0)
		if f > 0.0:
			K.cell_fill(_c, cr, 5.0, K.VIOLET.lerp(K.CYAN, float(i) / n), f)
	# Guppy running along the bar
	var gx := x0 + w * _shown
	K.guppy(_c, Vector2(gx, y - 26 + absf(sin(_t * 9.0)) * -6.0), 0.7, _t)
	K.text(_c, K.display(), Vector2(vp.x * 0.5, y + 66), label.to_upper() + "...", 26, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1)
	# tip plate
	var touch := not (OS.has_feature("pc") or (OS.has_feature("web") and not DisplayServer.is_touchscreen_available())) or "--touch" in OS.get_cmdline_user_args()
	var tip: String = (TOUCH_TIPS if touch else TIPS)[_tip]
	var tw := K.text_w(K.body(), tip, 15) + 120.0
	var tr := Rect2(Vector2(vp.x * 0.5 - tw * 0.5, vp.y - 92), Vector2(tw, 40))
	K.plate(_c, K.skew_rect(tr, 10.0), Color(K.INK, 0.8), Color(K.INK, 0.8), K.TEAL.darkened(0.3), 2.0, 1.5)
	K.text(_c, K.display(), Vector2(tr.position.x + 30, tr.position.y + 28), "TIP", 22, K.TEAL, HORIZONTAL_ALIGNMENT_LEFT, -1)
	K.text(_c, K.body(), Vector2(tr.position.x + 80, tr.position.y + 26), tip, 15, K.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 3)
