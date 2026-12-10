class_name UiKit
extends RefCounted
## Grub Shooter's visual language. Everything on screen is drawn from these
## pieces: chunky outlined plates with cut corners, bolts, skewed energy cells,
## and a small set of hand-built icons.

# ---------------------------------------------------------------- palette
const INK := Color(0.02, 0.015, 0.04)            # heavy outlines
const MIDNIGHT := Color(0.09, 0.05, 0.17)        # deep midnight purple
const MIDNIGHT_HI := Color(0.17, 0.1, 0.29)
const VIOLET := Color(0.66, 0.3, 1.0)            # electric violet
const VIOLET_HOT := Color(0.88, 0.6, 1.0)
const CYAN := Color(0.25, 0.95, 0.95)
const TEAL := Color(0.18, 0.82, 0.7)
const BRASS := Color(0.7, 0.53, 0.28)
const BRASS_DK := Color(0.38, 0.27, 0.14)
const GUNMETAL := Color(0.2, 0.22, 0.27)
const GUNMETAL_DK := Color(0.11, 0.12, 0.16)
const AMBER := Color(1.0, 0.66, 0.2)
const DANGER := Color(1.0, 0.3, 0.22)
const WHITE := Color(0.97, 0.96, 1.0)

# ================================================================ DESIGN SYSTEM
# Every screen pulls from these tokens. See docs/ART_DIRECTION.md.
#
# PRIMARY palette: the identity. Deep purple surfaces, electric violet energy,
# electric blue tech, teal "go / good".
const PURPLE_DEEP := Color(0.06, 0.035, 0.12)     # deepest surface (behind panels)
const ELECTRIC := Color(0.24, 0.56, 1.0)          # electric blue: tech, info, rare
const ELECTRIC_HI := Color(0.6, 0.82, 1.0)
# SECONDARY palette: warmth and industry. Amber = cozy light / reward / call to
# action in the world; steel = neutral hardware for secondary controls.
const STEEL := Color(0.4, 0.44, 0.53)             # muted industrial metal
const STEEL_HI := Color(0.62, 0.66, 0.76)
const AMBER_HI := Color(1.0, 0.82, 0.5)

# Text colors (on dark surfaces). Contrast stays >= 4.5:1 down to TEXT_DIM.
const TEXT_HI := WHITE                            # titles, values
const TEXT := Color(0.88, 0.86, 0.96)             # body copy
const TEXT_DIM := Color(0.7, 0.68, 0.82)          # secondary copy, hints
const TEXT_OFF := Color(0.5, 0.5, 0.58)           # locked / disabled
const TEXT_LABEL := Color(0.95, 0.78, 0.5)        # field labels (warm brass)

# Semantic roles. Buttons and chips take a role, never a raw color.
const ROLE := {
	"primary": TEAL,       # the main forward action (Continue, Resume, Start)
	"accent": VIOLET,      # Grub / power / identity actions
	"secondary": STEEL,    # everything else (Settings, Back, Close)
	"reward": AMBER,       # missions, loot, rewards
	"warning": AMBER,      # needs a second look (restart, overwrite)
	"info": ELECTRIC,      # tech, data, terminals
	"danger": DANGER,      # destructive or hostile
}

static func role(r: String) -> Color:
	return ROLE.get(r, VIOLET)

# Typography hierarchy. DISPLAY face (Bangers) for anything shouted: titles,
# buttons, values. BODY face (Chakra Petch) for anything read: copy, labels.
# Nothing in the game is smaller than FS_MICRO.
const FS_HERO := 64      # logo-scale moments (KO, title cards)
const FS_H1 := 40        # screen titles
const FS_H2 := 30        # section heads, primary buttons
const FS_H3 := 22        # card titles, objective text, values
const FS_BODY := 18      # body copy
const FS_SMALL := 15     # labels, hints
const FS_CAPTION := 13   # tags, sub-lines
const FS_MICRO := 12     # tiny tags on the HUD only

# Rarity. Five tiers, a fixed hue ladder from cool to hot, so the color alone
# reads at a glance: steel, teal-green, electric blue, violet, amber-gold.
const RARITY := [
	{"id": "common", "name": "COMMON", "color": Color(0.7, 0.74, 0.82)},
	{"id": "uncommon", "name": "UNCOMMON", "color": Color(0.34, 0.92, 0.58)},
	{"id": "rare", "name": "RARE", "color": Color(0.3, 0.62, 1.0)},
	{"id": "epic", "name": "EPIC", "color": Color(0.74, 0.38, 1.0)},
	{"id": "legendary", "name": "LEGENDARY", "color": Color(1.0, 0.72, 0.22)},
]

static func rarity_color(tier: int) -> Color:
	return RARITY[clampi(tier, 0, RARITY.size() - 1)].color

static func rarity_name(tier: int) -> String:
	return RARITY[clampi(tier, 0, RARITY.size() - 1)].name

# Motion. Every hover, open and banner uses these timings and curves.
const T_FAST := 0.12     # hover, press feedback
const T_BASE := 0.22     # panels in/out, tab switches
const T_SLOW := 0.45     # banners, reveals
const T_SCENE := 0.8     # fades between places

## Smooth arrival (panels, cards sliding in).
static func ease_out(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)

## A small overshoot for things that "land" (banners, rewards, stamps).
static func ease_back(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	var c := 1.7
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)

# ---------------------------------------------------------------- fonts
static var _display: Font
static var _body: Font


static func display() -> Font:
	if _display == null:
		_display = _load_font("res://fonts/Bangers-Regular.ttf")
	return _display


static func body() -> Font:
	if _body == null:
		_body = _load_font("res://fonts/ChakraPetch-Bold.ttf")
	return _body


static func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		var f := load(path) as Font
		if f:
			return f
	return ThemeDB.fallback_font


# ---------------------------------------------------------------- shapes

## Rectangle with cut corners. cuts = [top-left, top-right, bottom-right, bottom-left]
static func cut_rect(r: Rect2, cuts: Array = [12, 12, 12, 12]) -> PackedVector2Array:
	var a: float = cuts[0]
	var b: float = cuts[1]
	var c: float = cuts[2]
	var d: float = cuts[3]
	var p := PackedVector2Array()
	p.append(r.position + Vector2(a, 0))
	p.append(Vector2(r.end.x - b, r.position.y))
	p.append(Vector2(r.end.x, r.position.y + b))
	p.append(Vector2(r.end.x, r.end.y - c))
	p.append(Vector2(r.end.x - c, r.end.y))
	p.append(Vector2(r.position.x + d, r.end.y))
	p.append(Vector2(r.position.x, r.end.y - d))
	p.append(Vector2(r.position.x, r.position.y + a))
	return _dedupe(p)


## A parallelogram leaning right by `skew` pixels.
static func skew_rect(r: Rect2, skew: float) -> PackedVector2Array:
	return PackedVector2Array([
		r.position + Vector2(skew, 0), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x - skew, r.end.y), Vector2(r.position.x, r.end.y)])


## Regular polygon (octagons, hexes, gears).
static func ngon(c: Vector2, r: float, n: int, rot: float = 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := rot + TAU * float(i) / n
		p.append(c + Vector2(cos(a), sin(a)) * r)
	return p


static func gear(c: Vector2, r_in: float, r_out: float, teeth: int, rot: float = 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	var step := TAU / teeth
	for i in teeth:
		var a := rot + step * i
		p.append(c + Vector2.from_angle(a - step * 0.3) * r_in)
		p.append(c + Vector2.from_angle(a - step * 0.18) * r_out)
		p.append(c + Vector2.from_angle(a + step * 0.18) * r_out)
		p.append(c + Vector2.from_angle(a + step * 0.3) * r_in)
	return p


static func _dedupe(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in p:
		if out.is_empty() or out[out.size() - 1].distance_to(v) > 0.01:
			out.append(v)
	if out.size() > 1 and out[0].distance_to(out[out.size() - 1]) < 0.01:
		out.remove_at(out.size() - 1)
	return out


static func grow(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var res := Geometry2D.offset_polygon(p, d, Geometry2D.JOIN_MITER)
	if res.is_empty():
		return p
	return res[0]


static func move(p: PackedVector2Array, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in p:
		out.append(v + off)
	return out


# ---------------------------------------------------------------- drawing

## Vertical gradient fill.
static func fill_grad(ci: CanvasItem, p: PackedVector2Array, top: Color, bottom: Color) -> void:
	if p.size() < 3:
		return
	var y0 := INF
	var y1 := -INF
	for v in p:
		y0 = minf(y0, v.y)
		y1 = maxf(y1, v.y)
	var cols := PackedColorArray()
	for v in p:
		cols.append(top.lerp(bottom, (v.y - y0) / maxf(y1 - y0, 0.001)))
	ci.draw_polygon(p, cols)


## The signature plate: ink outline, metal rim, gradient body, inner bevel line.
static func plate(ci: CanvasItem, p: PackedVector2Array, body_top: Color, body_bot: Color,
		rim: Color = GUNMETAL, ink_w: float = 4.0, rim_w: float = 2.5, alpha: float = 1.0) -> void:
	var ink := INK
	ink.a = alpha
	var rc := rim
	rc.a *= alpha
	ci.draw_colored_polygon(grow(p, ink_w + rim_w), ink)
	ci.draw_colored_polygon(grow(p, rim_w), rc)
	var bt := body_top
	var bb := body_bot
	bt.a *= alpha
	bb.a *= alpha
	fill_grad(ci, p, bt, bb)
	var inner := grow(p, -3.0)
	if inner.size() > 2:
		var hl := Color(1, 1, 1, 0.09 * alpha)
		var closed := inner.duplicate()
		closed.append(inner[0])
		ci.draw_polyline(closed, hl, 1.5, true)


## A shape with just a thick comic outline (icons, knobs).
static func inked(ci: CanvasItem, p: PackedVector2Array, col: Color, ink_w: float = 3.0,
		alpha: float = 1.0) -> void:
	var ink := INK
	ink.a = alpha
	ci.draw_colored_polygon(grow(p, ink_w), ink)
	var c := col
	c.a *= alpha
	ci.draw_colored_polygon(p, c)


static func bolt(ci: CanvasItem, pos: Vector2, r: float = 3.2, alpha: float = 1.0) -> void:
	ci.draw_circle(pos, r + 1.5, Color(INK, alpha))
	ci.draw_circle(pos, r, Color(BRASS, alpha))
	ci.draw_circle(pos + Vector2(-r * 0.3, -r * 0.3), r * 0.35, Color(1, 0.9, 0.7, 0.6 * alpha))
	ci.draw_line(pos + Vector2(-r * 0.6, r * 0.6), pos + Vector2(r * 0.6, -r * 0.6),
			Color(BRASS_DK, alpha), 1.2)


## A few faint scratches, seeded so they never jump around.
static func scratches(ci: CanvasItem, r: Rect2, seed_val: int, n: int = 5, alpha: float = 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in n:
		var a := Vector2(rng.randf_range(r.position.x + 8, r.end.x - 16), rng.randf_range(r.position.y + 6, r.end.y - 6))
		var b := a + Vector2(rng.randf_range(6, 18), rng.randf_range(-4, 4))
		ci.draw_line(a, b, Color(1, 1, 1, 0.07 * alpha), 1.0, true)


## Brushed-metal grain: faint horizontal streaks, seeded so they hold still.
## Every machined surface (menu plates, terminals, the loading frame) gets it.
static func grain(ci: CanvasItem, r: Rect2, seed_val: int, alpha: float = 1.0) -> void:
	if r.size.x < 30.0 or r.size.y < 12.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var y := r.position.y + 3.0
	while y < r.end.y - 3.0:
		var x0 := rng.randf_range(r.position.x + 6.0, r.end.x - 40.0)
		var ln := rng.randf_range(24.0, minf(r.size.x * 0.6, 260.0))
		var a := rng.randf_range(0.015, 0.045) * alpha
		ci.draw_line(Vector2(x0, y), Vector2(minf(x0 + ln, r.end.x - 6.0), y), Color(1, 1, 1, a), 1.0)
		y += rng.randf_range(2.0, 6.0)


## Corner brackets: the "machined frame" mark. Four L shapes just outside r.
static func brackets(ci: CanvasItem, r: Rect2, ln: float = 16.0, col: Color = BRASS, w: float = 2.5,
		alpha: float = 1.0) -> void:
	var c := Color(col, col.a * alpha)
	var k := Color(INK, alpha)
	for corner in [[r.position, 1.0, 1.0], [Vector2(r.end.x, r.position.y), -1.0, 1.0],
			[Vector2(r.position.x, r.end.y), 1.0, -1.0], [r.end, -1.0, -1.0]]:
		var p: Vector2 = corner[0]
		var sx: float = corner[1]
		var sy: float = corner[2]
		var pts := PackedVector2Array([p + Vector2(sx * ln, 0), p, p + Vector2(0, sy * ln)])
		ci.draw_polyline(pts, k, w + 3.0)
		ci.draw_polyline(pts, c, w)


## Status lamp: a small glass bulb that glows (pulse 0..1 breathes it).
static func lamp(ci: CanvasItem, c: Vector2, r: float, col: Color, on: bool = true, pulse: float = 0.0,
		alpha: float = 1.0) -> void:
	ci.draw_circle(c, r + 2.0, Color(INK, alpha))
	if on:
		var g := 0.75 + 0.25 * pulse
		ci.draw_circle(c, r * 2.6, Color(col, 0.08 * g * alpha))
		ci.draw_circle(c, r * 1.7, Color(col, 0.16 * g * alpha))
		ci.draw_circle(c, r, Color(col.lerp(WHITE, 0.15), alpha))
		ci.draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.38, Color(1, 1, 1, 0.7 * alpha))
	else:
		ci.draw_circle(c, r, Color(col.darkened(0.75), alpha))


## A notched rule: a thin line with a raised notch block at `at` (0..1).
static func rule(ci: CanvasItem, a: Vector2, b: Vector2, col: Color = BRASS, at: float = 0.0,
		alpha: float = 1.0) -> void:
	ci.draw_line(a + Vector2(0, 1), b + Vector2(0, 1), Color(INK, 0.8 * alpha), 3.0)
	ci.draw_line(a, b, Color(col, 0.75 * alpha), 1.5)
	var n := a.lerp(b, at)
	ci.draw_rect(Rect2(n + Vector2(0, -2), Vector2(34, 4)), Color(col, alpha))


## Engraved header: big display title, a notched rule under it, a caption on
## the right end of the rule, and a lamp. Returns the height used.
static func header(ci: CanvasItem, pos: Vector2, w: float, title: String, caption: String = "",
		col: Color = BRASS, lamp_col: Color = TEAL, t: float = 0.0, fs: int = FS_H1) -> float:
	text(ci, display(), pos + Vector2(22, fs * 0.82), title, fs, TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, -1)
	lamp(ci, pos + Vector2(7, fs * 0.5), 4.5, lamp_col, true, 0.5 + 0.5 * sin(t * 2.4))
	var y := pos.y + fs + 8.0
	rule(ci, Vector2(pos.x, y), Vector2(pos.x + w, y), col, 0.0)
	if caption != "":
		text(ci, body(), Vector2(pos.x + w, y - 6.0), caption.to_upper(), FS_CAPTION, TEXT_DIM,
				HORIZONTAL_ALIGNMENT_RIGHT, 3)
	return fs + 16.0


## Tiny stencilled serial text (panel IDs, "RN-04"): the hardware's own labels.
static func stencil(ci: CanvasItem, pos: Vector2, s: String, col: Color = STEEL, alpha: float = 1.0,
		align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	text(ci, body(), pos, s, FS_MICRO, Color(col, 0.75), align, 0, alpha)


static func hazard(ci: CanvasItem, r: Rect2, col: Color = AMBER, stripe: float = 9.0,
		alpha: float = 1.0) -> void:
	ci.draw_rect(r, Color(INK, alpha))
	var x := r.position.x - r.size.y
	while x < r.end.x:
		var p := PackedVector2Array([
			Vector2(x, r.end.y), Vector2(x + stripe, r.end.y),
			Vector2(x + stripe + r.size.y, r.position.y), Vector2(x + r.size.y, r.position.y)])
		var clipped := Geometry2D.intersect_polygons(p, PackedVector2Array([
			r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
		for cp in clipped:
			ci.draw_colored_polygon(cp, Color(col, alpha))
		x += stripe * 2.0


## Skewed energy cell: dark slot + fill.
static func cell(ci: CanvasItem, r: Rect2, skew: float, col: Color, fill: float = 1.0,
		empty_col: Color = Color(0.04, 0.03, 0.08, 0.85)) -> void:
	cell_bg(ci, r, skew, empty_col)
	cell_fill(ci, r, skew, col, fill)


static func cell_bg(ci: CanvasItem, r: Rect2, skew: float,
		empty_col: Color = Color(0.04, 0.03, 0.08, 0.85)) -> void:
	var p := skew_rect(r, skew)
	ci.draw_colored_polygon(grow(p, 2.0), INK)
	ci.draw_colored_polygon(p, empty_col)


static func cell_fill(ci: CanvasItem, r: Rect2, skew: float, col: Color, fill: float) -> void:
	if fill <= 0.001:
		return
	var fr := Rect2(r.position, Vector2(r.size.x * clampf(fill, 0, 1), r.size.y))
	var sk := minf(skew, fr.size.x * 0.5)
	fill_grad(ci, skew_rect(fr, sk), col.lightened(0.35), col.darkened(0.2))
	var gr := Rect2(fr.position, Vector2(fr.size.x, fr.size.y * 0.32))
	ci.draw_colored_polygon(skew_rect(gr, sk * 0.32), Color(1, 1, 1, 0.22 * col.a))


# ---------------------------------------------------------------- panels
## The panel family. One shape language (cut-corner riveted plate), five
## surfaces so every screen reads its purpose before you read a word:
##   menu      deep purple + brass rim: menus, dialogue (identity)
##   terminal  blue-black glass + electric rim: Ryder-Net, data, inventory
##   card      raised purple: cards inside a panel
##   alert     ember red + amber rim: hostile / warnings
##   reward    deep teal + teal rim: results, success
static func panel(ci: CanvasItem, p: PackedVector2Array, kind: String = "menu", alpha: float = 1.0,
		rim_override: Color = Color(0, 0, 0, 0)) -> void:
	var top: Color
	var bot: Color
	var rim: Color
	match kind:
		"terminal":
			top = Color(0.05, 0.08, 0.15, 0.97)
			bot = Color(0.02, 0.03, 0.08, 0.97)
			rim = ELECTRIC.darkened(0.35)
		"card":
			top = Color(0.13, 0.08, 0.22, 0.96)
			bot = Color(0.06, 0.035, 0.11, 0.96)
			rim = STEEL.darkened(0.2)
		"alert":
			top = Color(0.24, 0.07, 0.06, 0.94)
			bot = Color(0.1, 0.03, 0.04, 0.95)
			rim = AMBER.darkened(0.25)
		"reward":
			top = Color(0.04, 0.16, 0.16, 0.96)
			bot = Color(0.02, 0.07, 0.08, 0.97)
			rim = TEAL.darkened(0.2)
		_:
			top = Color(MIDNIGHT_HI, 0.96)
			bot = Color(MIDNIGHT, 0.97)
			rim = BRASS.darkened(0.15)
	if rim_override.a > 0.0:
		rim = rim_override
	plate(ci, p, top, bot, rim, 4.0, 3.0, alpha)


## Soft dark scrim behind free-floating text (subtitles, captions): readable
## over any scene without a hard box. Fades out at both ends.
static func scrim(ci: CanvasItem, r: Rect2, alpha: float = 1.0) -> void:
	var a := 0.62 * alpha
	var fade := minf(r.size.x * 0.18, 90.0)
	var c0 := Color(PURPLE_DEEP, 0.0)
	var c1 := Color(PURPLE_DEEP, a)
	var x0 := r.position.x
	var x1 := r.position.x + fade
	var x2 := r.end.x - fade
	var x3 := r.end.x
	var y0 := r.position.y
	var y1 := r.end.y
	ci.draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]),
			PackedColorArray([c0, c1, c1, c0]))
	ci.draw_rect(Rect2(x1, y0, x2 - x1, y1 - y0), c1)
	ci.draw_polygon(PackedVector2Array([Vector2(x2, y0), Vector2(x3, y0), Vector2(x3, y1), Vector2(x2, y1)]),
			PackedColorArray([c1, c0, c0, c1]))


## A key or button cap: the one way a control is ever shown on screen
## (prompts, the skip hint, the controls page). Returns its width.
static func keycap(ci: CanvasItem, pos: Vector2, key: String, h: float = 30.0, col: Color = AMBER,
		alpha: float = 1.0) -> float:
	var fs := int(h * 0.62)
	var w := keycap_w(key, h)
	var r := Rect2(pos, Vector2(w, h))
	plate(ci, cut_rect(r, [5, 5, 5, 5]), col, col.darkened(0.35), INK, 2.5, 0.0, alpha)
	ci.draw_rect(Rect2(r.position + Vector2(3, h - 5), Vector2(w - 6, 2)), Color(INK, 0.35 * alpha))
	text(ci, display(), Vector2(r.get_center().x, r.position.y + h * 0.5 + fs * 0.36), key, fs, INK,
			HORIZONTAL_ALIGNMENT_CENTER, 0, alpha)
	return w


static func keycap_w(key: String, h: float = 30.0) -> float:
	return maxf(h * 1.15, text_w(display(), key, int(h * 0.62)) + h * 0.7)


## Rarity gem: a small faceted diamond in the tier color with pips for the
## tier number, so rarity never relies on color alone.
static func rarity_gem(ci: CanvasItem, c: Vector2, s: float, tier: int, alpha: float = 1.0) -> void:
	var col := rarity_color(tier)
	var d := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, 0), c + Vector2(0, s), c + Vector2(-s * 0.8, 0)])
	inked(ci, d, col, 2.0, alpha)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, 0), c]), Color(1, 1, 1, 0.35 * alpha))


static func rarity_pips(ci: CanvasItem, pos: Vector2, tier: int, alpha: float = 1.0) -> void:
	var col := rarity_color(tier)
	for i in RARITY.size():
		var on := i <= tier
		var r := Rect2(pos + Vector2(i * 9.0, 0), Vector2(6, 6))
		ci.draw_rect(r.grow(1.5), Color(INK, alpha))
		ci.draw_rect(r, Color(col if on else Color(0.2, 0.2, 0.26), alpha))


## Inventory tile: the standard way any item is presented. Rarity shows in
## three places (rim, top band, gem + pips); the icon sits on a radial glow in
## the rarity color; count and name in the type scale.
static func item_tile(ci: CanvasItem, r: Rect2, icon_name: String, item_name: String, count: int,
		tier: int, hover: float = 0.0, t: float = 0.0, alpha: float = 1.0) -> void:
	var col := rarity_color(tier)
	var rr := Rect2(r.position + Vector2(0, -4.0 * hover), r.size)
	var shape := cut_rect(rr, [14, 4, 14, 4])
	if hover > 0.01:
		ci.draw_colored_polygon(grow(shape, 7.0), Color(col, 0.22 * hover * alpha))
	panel(ci, shape, "card", alpha, col.darkened(0.25).lerp(col, hover))
	# tier band across the top
	var band := cut_rect(Rect2(rr.position + Vector2(6, 6), Vector2(rr.size.x - 12, 5)), [3, 0, 0, 0])
	ci.draw_colored_polygon(band, Color(col, 0.9 * alpha))
	# icon on a soft glow
	var ic := rr.position + Vector2(rr.size.x * 0.5, rr.size.y * 0.4)
	for k in 4:
		ci.draw_circle(ic, rr.size.x * (0.34 - k * 0.06), Color(col, (0.05 + k * 0.03) * alpha))
	icon(ci, icon_name, ic + Vector2(0, sin(t * 2.0) * 2.0 * hover), rr.size.x * 0.42, col.lerp(WHITE, 0.2), alpha)
	# count badge
	if count > 1:
		var cs := "x%d" % count
		var cw := text_w(display(), cs, FS_H3) + 16
		var cr := Rect2(Vector2(rr.end.x - cw - 8, rr.position.y + 16), Vector2(cw, 26))
		plate(ci, skew_rect(cr, 6), Color(INK, 0.85), Color(INK, 0.85), col.darkened(0.2), 2.0, 1.5, alpha)
		text(ci, display(), cr.get_center() + Vector2(0, 8), cs, FS_H3 - 2, TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER, 0, alpha)
	text(ci, display(), Vector2(rr.get_center().x, rr.end.y - 38), item_name.to_upper(), FS_H3, TEXT_HI,
			HORIZONTAL_ALIGNMENT_CENTER, -1, alpha)
	var rn := rarity_name(tier)
	var rw := text_w(body(), rn, FS_CAPTION) + 18 + 5 * 9.0
	var rx := rr.get_center().x - rw * 0.5
	text(ci, body(), Vector2(rx, rr.end.y - 14), rn, FS_CAPTION, col.lightened(0.15), HORIZONTAL_ALIGNMENT_LEFT, 3, alpha)
	rarity_pips(ci, Vector2(rx + text_w(body(), rn, FS_CAPTION) + 10, rr.end.y - 22), tier, alpha)


# ---------------------------------------------------------------- text

static func text(ci: CanvasItem, font: Font, pos: Vector2, s: String, fs: int, col: Color,
		align: int = HORIZONTAL_ALIGNMENT_LEFT, outline: int = -1, alpha: float = 1.0) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := pos
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		p.x -= w * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		p.x -= w
	var o := outline if outline >= 0 else maxi(4, fs / 5)
	var c := col
	c.a *= alpha
	if o > 0:
		# drop shadow + outline for the comic look
		ci.draw_string_outline(font, p + Vector2(2, 3), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, o, Color(INK, 0.6 * alpha))
		ci.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, o, Color(INK, alpha))
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)


static func text_w(font: Font, s: String, fs: int) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


# ---------------------------------------------------------------- icons
## Original icon set. All drawn around `c`, fitting roughly in a box of size `s`.

static func icon(ci: CanvasItem, name: String, c: Vector2, s: float, col: Color,
		alpha: float = 1.0) -> void:
	match name:
		"health": _icon_health(ci, c, s, col, alpha)
		"blaster": _icon_blaster(ci, c, s, col, alpha)
		"power": _icon_power(ci, c, s, col, alpha)
		"enemy": _icon_enemy(ci, c, s, col, alpha)
		"ammo": _icon_ammo(ci, c, s, col, alpha)
		"interact": _icon_interact(ci, c, s, col, alpha)
		"objective": _icon_objective(ci, c, s, col, alpha)
		"jump": _icon_jump(ci, c, s, col, alpha)
		"guppy": guppy(ci, c, s / 46.0, 0.0, 1.0, alpha)
		"scrap": _icon_scrap(ci, c, s, col, alpha)
		"shard": _icon_shard(ci, c, s, col, alpha)
		"lock": _icon_lock(ci, c, s, col, alpha)
		"chest": _icon_chest(ci, c, s, col, alpha)
		"fiber": _icon_fiber(ci, c, s, col, alpha)
		"bandage": _icon_bandage(ci, c, s, col, alpha)
		"mod_barrel": _icon_mod_barrel(ci, c, s, col, alpha)
		"mod_focus": _icon_mod_focus(ci, c, s, col, alpha)
		"mod_spring": _icon_mod_spring(ci, c, s, col, alpha)
		"lockpad": _icon_lockpad(ci, c, s, col, alpha)


static func _icon_health(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	# A heart riveted into a hex plate
	var hex := ngon(c, s * 0.5, 6, PI / 6)
	inked(ci, hex, GUNMETAL_DK, 2.5, a)
	var h := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		h.append(c + Vector2(x, y) * s * 0.018 + Vector2(0, s * 0.02))
	inked(ci, h, col, 2.0, a)
	ci.draw_circle(c + Vector2(-s * 0.12, -s * 0.1), s * 0.06, Color(1, 1, 1, 0.55 * a))


static func _icon_blaster(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	var u := s / 40.0
	var body := PackedVector2Array([c + Vector2(-16, -6) * u, c + Vector2(10, -6) * u,
		c + Vector2(14, -2) * u, c + Vector2(14, 4) * u, c + Vector2(-4, 4) * u,
		c + Vector2(-8, 14) * u, c + Vector2(-15, 14) * u, c + Vector2(-12, 4) * u, c + Vector2(-16, 2) * u])
	inked(ci, body, col, 2.5, a)
	var barrel := PackedVector2Array([c + Vector2(14, -4) * u, c + Vector2(20, -4) * u,
		c + Vector2(20, 2) * u, c + Vector2(14, 2) * u])
	inked(ci, barrel, BRASS, 2.0, a)
	ci.draw_circle(c + Vector2(-2, -1) * u, 3.2 * u, Color(VIOLET_HOT, a))


static func _icon_power(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	var u := s / 40.0
	var b := PackedVector2Array([c + Vector2(4, -18) * u, c + Vector2(-10, 3) * u, c + Vector2(-1, 3) * u,
		c + Vector2(-5, 18) * u, c + Vector2(10, -4) * u, c + Vector2(1, -4) * u])
	inked(ci, b, col, 2.5, a)


static func _icon_enemy(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	# Targeting reticle with a mean eye
	var r := s * 0.45
	ci.draw_arc(c, r, 0, TAU, 32, Color(INK, a), 6.0, true)
	ci.draw_arc(c, r, 0, TAU, 32, Color(col, a), 3.0, true)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2)
		ci.draw_line(c + d * r * 0.7, c + d * r * 1.25, Color(INK, a), 6.0)
		ci.draw_line(c + d * r * 0.72, c + d * r * 1.2, Color(col, a), 3.0)
	var eye := PackedVector2Array()
	for i in 16:
		var t := TAU * i / 16.0
		eye.append(c + Vector2(cos(t) * r * 0.55, sin(t) * r * 0.3 - (r * 0.12 if sin(t) < 0 else 0.0)))
	inked(ci, eye, WHITE, 2.0, a)
	ci.draw_circle(c, r * 0.18, Color(DANGER, a))
	ci.draw_line(c + Vector2(-r * 0.6, -r * 0.42), c + Vector2(r * 0.1, -r * 0.2), Color(INK, a), 3.0)


static func _icon_ammo(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	# Grub shell casing
	var u := s / 40.0
	var shell := cut_rect(Rect2(c + Vector2(-7, -10) * u, Vector2(14, 24) * u), [6 * u, 6 * u, 0, 0])
	inked(ci, shell, col, 2.5, a)
	ci.draw_rect(Rect2(c + Vector2(-8, 10) * u, Vector2(16, 5) * u), Color(BRASS, a))
	ci.draw_circle(c + Vector2(0, -2) * u, 3.5 * u, Color(VIOLET_HOT, a))


static func _icon_interact(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	# Pointing hand in a cog
	inked(ci, gear(c, s * 0.38, s * 0.48, 8), GUNMETAL, 2.5, a)
	var u := s / 40.0
	var hand := PackedVector2Array([c + Vector2(-2, -12) * u, c + Vector2(2, -12) * u, c + Vector2(2, -2) * u,
		c + Vector2(9, -1) * u, c + Vector2(9, 9) * u, c + Vector2(-6, 9) * u, c + Vector2(-8, 1) * u,
		c + Vector2(-2, 1) * u])
	inked(ci, hand, col, 2.0, a)


static func _icon_objective(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	# Diamond waypoint with a notch
	var r := s * 0.42
	var d := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.75, 0), c + Vector2(0, r), c + Vector2(-r * 0.75, 0)])
	inked(ci, d, col, 2.5, a)
	ci.draw_circle(c, r * 0.22, Color(INK, a))


static func _icon_jump(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	var u := s / 40.0
	for k in 2:
		var o := Vector2(0, (k * 10 - 4) * u)
		var ch := PackedVector2Array([c + o + Vector2(0, -10) * u, c + o + Vector2(12, 2) * u,
			c + o + Vector2(7, 6) * u, c + o + Vector2(0, -1) * u, c + o + Vector2(-7, 6) * u,
			c + o + Vector2(-12, 2) * u])
		inked(ci, ch, col if k == 0 else Color(col, 0.55), 2.0, a)


## Item icons follow the same rules as the HUD icons: a chunky silhouette with
## a 2-3 px ink outline, one accent color, one white glint, and brass for
## anything mechanical.
static func _icon_scrap(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	var u := s / 40.0
	inked(ci, gear(c + Vector2(-5, 3) * u, 8 * u, 12 * u, 7, 0.3), BRASS, 2.5, a)
	ci.draw_circle(c + Vector2(-5, 3) * u, 3.5 * u, Color(INK, a))
	var plate_p := PackedVector2Array([c + Vector2(2, -14) * u, c + Vector2(16, -10) * u, c + Vector2(13, 6) * u, c + Vector2(0, 2) * u])
	inked(ci, plate_p, STEEL_HI, 2.5, a)
	ci.draw_circle(c + Vector2(8, -6) * u, 1.8 * u, Color(INK, a))
	var strap := PackedVector2Array([c + Vector2(-16, 9) * u, c + Vector2(16, 3) * u, c + Vector2(17, 7) * u, c + Vector2(-15, 13) * u])
	inked(ci, strap, col, 2.0, a)


static func _icon_shard(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	var u := s / 40.0
	for k in 3:
		var o: Vector2 = [Vector2(0, 0), Vector2(-9, 5), Vector2(9, 6)][k]
		var h: float = [18.0, 11.0, 10.0][k]
		var w: float = [6.0, 4.5, 4.5][k]
		var tilt: float = [0.0, -0.4, 0.45][k]
		var base := c + o * u + Vector2(0, 10) * u
		var tip := base + Vector2(sin(tilt), -cos(tilt)) * h * 1.6 * u
		var side := Vector2(cos(tilt), sin(tilt)) * w * u
		var p := PackedVector2Array([base - side, base - side * 0.9 + (tip - base) * 0.7, tip, base + side * 0.9 + (tip - base) * 0.7, base + side])
		inked(ci, p, col if k == 0 else col.darkened(0.2), 2.2, a)
		ci.draw_line(base + (tip - base) * 0.2, base + (tip - base) * 0.75, Color(1, 1, 1, 0.55 * a), 1.6 * u)
	ci.draw_circle(c + Vector2(0, -12) * u, 2.0 * u, Color(1, 1, 1, 0.8 * a))


static func _icon_lock(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	var u := s / 40.0
	ci.draw_arc(c + Vector2(0, -4) * u, 8.5 * u, PI, TAU, 16, Color(INK, a), 9.0 * u)
	ci.draw_arc(c + Vector2(0, -4) * u, 8.5 * u, PI, TAU, 16, Color(STEEL_HI, a), 4.5 * u)
	var body_p := cut_rect(Rect2(c + Vector2(-13, -5) * u, Vector2(26, 21) * u), [4 * u, 4 * u, 4 * u, 4 * u])
	inked(ci, body_p, col, 2.5, a)
	ci.draw_circle(c + Vector2(0, 3) * u, 3.4 * u, Color(INK, a))
	ci.draw_rect(Rect2(c + Vector2(-1.4, 4) * u, Vector2(2.8, 7) * u), Color(INK, a))
	ci.draw_line(c + Vector2(-10, -2) * u, c + Vector2(-10, 12) * u, Color(1, 1, 1, 0.35 * a), 1.5 * u)


static func _icon_chest(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	var u := s / 40.0
	var lid := cut_rect(Rect2(c + Vector2(-16, -12) * u, Vector2(32, 10) * u), [6 * u, 6 * u, 0, 0])
	inked(ci, lid, col, 2.5, a)
	var box := Rect2(c + Vector2(-16, -2) * u, Vector2(32, 16) * u)
	inked(ci, cut_rect(box, [0, 0, 3 * u, 3 * u]), col.darkened(0.25), 2.5, a)
	ci.draw_rect(Rect2(c + Vector2(-16, -3) * u, Vector2(32, 3) * u), Color(BRASS, a))
	inked(ci, cut_rect(Rect2(c + Vector2(-4, -5) * u, Vector2(8, 9) * u), [2 * u, 2 * u, 2 * u, 2 * u]), BRASS, 1.5, a)


static func _icon_fiber(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	# a twisted bundle of grass blades with a brass-wire tie
	var u := s / 40.0
	var green := Color(0.46, 0.82, 0.36)
	for k in 5:
		var x := (k - 2) * 4.5
		var tip := c + Vector2(x * 1.6 + (k - 2) * 2.0, -17) * u
		var p := PackedVector2Array([c + Vector2(x - 2.2, 14) * u, c + Vector2(x + 2.2, 14) * u, tip])
		inked(ci, p, green.lerp(col, 0.25).darkened(0.1 * (k % 2)), 2.0, a)
	inked(ci, cut_rect(Rect2(c + Vector2(-11, 2) * u, Vector2(22, 5) * u), [1.5 * u, 1.5 * u, 1.5 * u, 1.5 * u]), BRASS, 1.8, a)


static func _icon_bandage(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	# a rolled bandage with a teal cross
	var u := s / 40.0
	var roll := cut_rect(Rect2(c + Vector2(-15, -11) * u, Vector2(30, 22) * u), [9 * u, 9 * u, 9 * u, 9 * u])
	inked(ci, roll, Color(0.93, 0.9, 0.8), 2.5, a)
	ci.draw_arc(c + Vector2(-8, 0) * u, 7 * u, -PI * 0.5, PI * 0.5, 10, Color(0.75, 0.7, 0.6, a), 1.6 * u)
	var tail := PackedVector2Array([c + Vector2(8, 4) * u, c + Vector2(19, 12) * u, c + Vector2(16, 16) * u, c + Vector2(5, 9) * u])
	inked(ci, tail, Color(0.88, 0.85, 0.74), 2.0, a)
	ci.draw_rect(Rect2(c + Vector2(2, -6) * u, Vector2(4, 12) * u), Color(col, a))
	ci.draw_rect(Rect2(c + Vector2(-2, -2) * u, Vector2(12, 4) * u), Color(col, a))


static func _icon_mod_barrel(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	var u := s / 40.0
	var body_p := cut_rect(Rect2(c + Vector2(-17, -7) * u, Vector2(30, 14) * u), [3.0 * u, 0, 0, 3.0 * u])
	inked(ci, body_p, STEEL_HI, 2.5, a)
	for k in 3:
		ci.draw_rect(Rect2(c + Vector2(-12 + k * 8, -7) * u, Vector2(3, 14) * u), Color(STEEL.darkened(0.3), a))
	inked(ci, cut_rect(Rect2(c + Vector2(13, -9) * u, Vector2(6, 18) * u), [2.0 * u, 2.0 * u, 2.0 * u, 2.0 * u]), BRASS, 2.0, a)
	ci.draw_circle(c + Vector2(19, 0) * u, 3.0 * u, Color(col, a))


static func _icon_mod_focus(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	var u := s / 40.0
	inked(ci, ngon(c, 16 * u, 6, PI / 6), GUNMETAL, 2.5, a)
	inked(ci, ngon(c, 12 * u, 6, PI / 6), BRASS_DK, 1.5, a)
	var gem := PackedVector2Array([c + Vector2(0, -10) * u, c + Vector2(6, 0) * u, c + Vector2(0, 10) * u, c + Vector2(-6, 0) * u])
	inked(ci, gem, col, 1.8, a)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10) * u, c + Vector2(6, 0) * u, c]), Color(1, 1, 1, 0.4 * a))


static func _icon_mod_spring(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	var u := s / 40.0
	var pts := PackedVector2Array()
	for k in 25:
		var t := float(k) / 24.0
		pts.append(c + Vector2(-15 + t * 30, sin(t * TAU * 3.0) * 8) * u)
	ci.draw_polyline(pts, Color(INK, a), 6.0 * u, true)
	ci.draw_polyline(pts, Color(col, a), 3.0 * u, true)
	for sx: float in [-1.0, 1.0]:
		inked(ci, cut_rect(Rect2(c + Vector2(sx * 17 - 3, -10) * u, Vector2(6, 20) * u), [2, 2, 2, 2]), BRASS, 1.8, a)


static func _icon_lockpad(ci: CanvasItem, c: Vector2, s: float, col: Color, a: float) -> void:
	_icon_lock(ci, c, s, col, a)


# ---------------------------------------------------------------- Guppy

## Guppy, side-on: obsidian body, glowing purple trim rings, big eyes.
## glow 0..1 brightens the trim. Size ~ 46*k wide.
static func guppy(ci: CanvasItem, c: Vector2, k: float, t: float, glow: float = 1.0,
		alpha: float = 1.0) -> void:
	## Guppy the Crystal Newt, side view facing right (matches models/guppy.glb).
	var bob := sin(t * 3.0) * 1.2 * k
	var obs := Color(0.1, 0.085, 0.15)
	var belly := Color(0.3, 0.62, 0.95)
	var ember := Color(1.0, 0.52, 0.16)
	var water := Color(0.5, 0.85, 1.0)
	var purp := VIOLET.lerp(VIOLET_HOT, glow * 0.35)
	var wag := sin(t * 4.0) * 2.0 * k
	var o := c + Vector2(0, bob)
	# tail and its three-blade crystal club
	var tail := PackedVector2Array([o + Vector2(-10, -3) * k, o + Vector2(-24, -4) * k + Vector2(0, wag * 0.5),
			o + Vector2(-31, -7) * k + Vector2(0, wag), o + Vector2(-30, -3) * k + Vector2(0, wag),
			o + Vector2(-22, 2) * k + Vector2(0, wag * 0.5), o + Vector2(-9, 6) * k])
	inked(ci, tail, obs, 2.2 * k, alpha)
	var club := o + Vector2(-31, -6) * k + Vector2(0, wag)
	inked(ci, PackedVector2Array([club, club + Vector2(-4, -11) * k, club + Vector2(-8, -3) * k]), purp, 1.6 * k, alpha)
	inked(ci, PackedVector2Array([club, club + Vector2(-10, -1) * k, club + Vector2(-6, 4) * k]), ember, 1.6 * k, alpha)
	inked(ci, PackedVector2Array([club, club + Vector2(-8, 6) * k, club + Vector2(-2, 5) * k]), water, 1.6 * k, alpha)
	# legs
	for lx: float in [-8.0, 6.0]:
		ci.draw_circle(o + Vector2(lx, 9) * k, 3.6 * k, Color(INK, alpha))
		ci.draw_circle(o + Vector2(lx, 9) * k, 2.6 * k, Color(obs, alpha))
	# back plates
	for p: Vector2 in [Vector2(-7, -6), Vector2(-1, -8), Vector2(5, -9)]:
		var b := o + p * k
		inked(ci, PackedVector2Array([b + Vector2(-3, 1) * k, b + Vector2(3, 0) * k, b + Vector2(-3, -7) * k]), purp, 1.5 * k, alpha)
	# body and head with the water belly
	var body := PackedVector2Array()
	var bel := PackedVector2Array()
	for a in 20:
		var ang := TAU * a / 20.0
		body.append(o + Vector2(-2 + cos(ang) * 14, 1 + sin(ang) * 8.5) * k)
		if sin(ang) > 0.1:
			bel.append(o + Vector2(-2 + cos(ang) * 12.5, 2.5 + sin(ang) * 7.0) * k)
	inked(ci, body, obs, 2.4 * k, alpha)
	var head := o + Vector2(11, -3) * k
	ci.draw_circle(head, 11.5 * k, Color(INK, alpha))
	ci.draw_circle(head, 9.5 * k, Color(obs, alpha))
	ci.draw_colored_polygon(bel, Color(belly, alpha))
	ci.draw_arc(head + Vector2(1, 2) * k, 8.5 * k, 0.15, 2.4, 10, Color(belly, alpha), 4.0 * k)
	# ember stripes and the purple seam
	for sx: float in [-9.0, -3.0, 3.0]:
		ci.draw_line(o + Vector2(sx, -6) * k, o + Vector2(sx - 2, -1) * k, Color(ember, alpha), 1.6 * k)
	ci.draw_arc(o + Vector2(-2, -1) * k, 12.0 * k, 0.35, 2.75, 10, Color(purp, alpha), 1.2 * k)
	# temple fins: water, ember, purple, swept back
	var root := head + Vector2(-5, -5) * k
	inked(ci, PackedVector2Array([root, root + Vector2(-6, -12) * k, root + Vector2(2, -4) * k]), water, 1.5 * k, alpha)
	inked(ci, PackedVector2Array([root, root + Vector2(-13, -5) * k, root + Vector2(0, -1) * k]), ember, 1.5 * k, alpha)
	inked(ci, PackedVector2Array([root, root + Vector2(-10, 3) * k, root + Vector2(1, 2) * k]), purp, 1.5 * k, alpha)
	# big purple eye
	var eye := head + Vector2(4, -3) * k
	ci.draw_circle(eye, 5.6 * k, Color(INK, alpha))
	ci.draw_circle(eye, 4.6 * k, Color(WHITE, alpha))
	ci.draw_circle(eye + Vector2(1.0, 0.3) * k, 3.1 * k, Color(purp.darkened(0.2), alpha))
	ci.draw_circle(eye + Vector2(1.3, 0.3) * k, 1.6 * k, Color(INK, alpha))
	ci.draw_circle(eye + Vector2(0.0, -1.3) * k, 1.0 * k, Color(1, 1, 1, alpha))
	# ember blush and a small smile
	ci.draw_circle(head + Vector2(5, 3) * k, 1.6 * k, Color(ember, 0.9 * alpha))
	ci.draw_arc(head + Vector2(7, 3) * k, 2.6 * k, 0.3, 1.7, 6, Color(INK, alpha), 1.3 * k)