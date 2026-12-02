class_name UiLayout
extends RefCounted
## One place that decides where everything sits, so the HUD and the touch
## buttons never fight over space. Respects the iPhone notch / home bar.

## Safe-area insets in canvas units: x = left, y = top, z = right, w = bottom.
static func insets(size: Vector2) -> Vector4:
	var base := Vector4(22, 14, 22, 12)
	if OS.get_name() in ["iOS", "Android"]:
		var safe := DisplayServer.get_display_safe_area()
		var win := DisplayServer.window_get_size()
		if safe.size.x > 0 and win.x > 0:
			var sx := size.x / float(win.x)
			var sy := size.y / float(win.y)
			var l := safe.position.x * sx
			var t := safe.position.y * sy
			var r := (win.x - safe.end.x) * sx
			var b := (win.y - safe.end.y) * sy
			base.x = clampf(maxf(base.x, l), 0, size.x * 0.08)
			base.y = clampf(maxf(base.y, t), 0, size.y * 0.08)
			base.z = clampf(maxf(base.z, r), 0, size.x * 0.08)
			base.w = clampf(maxf(base.w, b), 0, size.y * 0.08)
	return base


static func fire_pos(size: Vector2) -> Vector2:
	var i := insets(size)
	return Vector2(size.x - i.z - 110, size.y - i.w - 118)


static func power_pos(size: Vector2) -> Vector2:
	var i := insets(size)
	return Vector2(size.x - i.z - 62, size.y - i.w - 262)


static func jump_pos(size: Vector2) -> Vector2:
	var i := insets(size)
	return Vector2(size.x - i.z - 244, size.y - i.w - 54)


static func joy_home(size: Vector2) -> Vector2:
	var i := insets(size)
	return Vector2(i.x + 140, size.y - i.w - 130)


## The bottom-center rig: Guppy chamber + reactor.
static func rig_rect(size: Vector2) -> Rect2:
	var i := insets(size)
	var w := 410.0
	return Rect2(size.x * 0.5 - w * 0.5 - 20, size.y - i.w - 74, w, 66)


static func holster_pos(size: Vector2) -> Vector2:
	var i := insets(size)
	return Vector2(size.x - i.z - 200, size.y - i.w - 240)


## First / third person toggle, just above the holster button.
static func view_pos(size: Vector2) -> Vector2:
	return holster_pos(size) + Vector2(0, -110)


static func drop_pos(size: Vector2) -> Vector2:
	var i := insets(size)
	return Vector2(size.x - i.z - 290, size.y - i.w - 160)
