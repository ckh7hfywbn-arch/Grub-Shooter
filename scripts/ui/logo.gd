class_name Logo
extends RefCounted
## The GRUB SHOOTER wordmark: chunky extruded GRUB, SHOOTER on a skewed
## brass-rimmed plate, Guppy peeking over the top. Drawn, not an image,
## so it stays sharp at any size.

const K := preload("res://scripts/ui/ui_kit.gd")


static func draw(ci: CanvasItem, c: Vector2, k: float, t: float, alpha: float = 1.0) -> void:
	var f := K.display()
	var big := int(132 * k)
	var mid := int(60 * k)
	var gw := K.text_w(f, "GRUB", big)
	var sw := K.text_w(f, "SHOOTER", mid)
	# glow behind
	for i in 3:
		ci.draw_circle(c + Vector2(0, -10 * k), (150.0 + i * 40.0) * k, Color(K.VIOLET, 0.05 * alpha))
	# SHOOTER plate
	var pr := Rect2(c + Vector2(-sw * 0.5 - 34 * k, 18 * k), Vector2(sw + 68 * k, 74 * k))
	var plate := K.skew_rect(pr, 18 * k)
	K.plate(ci, plate, K.VIOLET.darkened(0.1), K.VIOLET.darkened(0.6), K.VIOLET_HOT, 5.0, 3.0, alpha)
	K.hazard(ci, Rect2(pr.position + Vector2(30 * k, pr.size.y - 12 * k), Vector2(pr.size.x - 60 * k, 6 * k)), K.AMBER, 7.0, alpha * 0.8)
	K.text(ci, f, Vector2(c.x, pr.position.y + 56 * k), "SHOOTER", mid, K.WHITE, HORIZONTAL_ALIGNMENT_CENTER, int(6 * k), alpha)
	# GRUB with a stepped extrusion
	var gp := Vector2(c.x - gw * 0.5, c.y + 20 * k)
	for d in range(7, 0, -1):
		var off := Vector2(d, d) * 1.6 * k
		ci.draw_string_outline(f, gp + off, "GRUB", HORIZONTAL_ALIGNMENT_LEFT, -1, big, int(12 * k), Color(K.INK, alpha))
		ci.draw_string(f, gp + off, "GRUB", HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(K.VIOLET.darkened(0.55 - d * 0.03), alpha))
	ci.draw_string_outline(f, gp, "GRUB", HORIZONTAL_ALIGNMENT_LEFT, -1, big, int(12 * k), Color(K.INK, alpha))
	ci.draw_string(f, gp, "GRUB", HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(K.WHITE, alpha))
	# a shine stripe across the letters
	var sweep := fmod(t * 0.35, 1.6) - 0.3
	var sx := gp.x + gw * sweep
	if sweep > 0.05 and sweep < 0.95:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(sx, gp.y - big * 0.75), Vector2(sx + 22 * k, gp.y - big * 0.75),
			Vector2(sx - 8 * k, gp.y + 4 * k), Vector2(sx - 30 * k, gp.y + 4 * k)]), Color(1, 1, 1, 0.12 * alpha))
	# Guppy riding the B
	K.guppy(ci, Vector2(gp.x + gw + 34 * k, gp.y - big * 0.86), 1.35 * k, t, 1.0, alpha)
