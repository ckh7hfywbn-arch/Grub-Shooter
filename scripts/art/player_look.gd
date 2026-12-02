class_name PlayerLook
extends RefCounted
## The player's look, one choice per wardrobe slot. Saved in story.json as
## "look"; "color" is the old outfit id, so older saves load unchanged.
##
## To add an item later: add an entry to SLOTS (and, for a new piece of
## geometry, a mesh to tools/blender/build_player.py), then map it in
## tints() / shown(). Nothing else needs to change.

const SLOT_ORDER := ["color", "hair", "pants", "boots", "gloves", "goggles", "armor", "gear"]
const SLOT_NAMES := {"color": "JACKET", "hair": "HAIR", "pants": "PANTS", "boots": "BOOTS",
		"gloves": "GLOVES", "goggles": "GOGGLES", "armor": "ARMOR", "gear": "GEAR"}

const BLACK := Color(0.1, 0.09, 0.11)
const WHITE := Color(0.84, 0.84, 0.86)   # a touch under pure white so the toon shading shows the clumps

## Every option per slot: id, display name, and what it sets.
const SLOTS := {
	"hair": [
		{"id": "classic", "name": "CLASSIC SPLIT", "a": BLACK, "b": WHITE},
		{"id": "flip", "name": "FLIPPED SPLIT", "a": WHITE, "b": BLACK},
		{"id": "frost", "name": "FROST SPLIT", "a": BLACK, "b": Color(0.56, 0.84, 1.0)},
		{"id": "night", "name": "NIGHT SPLIT", "a": BLACK, "b": Color(0.72, 0.46, 1.0)},
		{"id": "ember", "name": "EMBER SPLIT", "a": BLACK, "b": Color(1.0, 0.56, 0.22)},
	],
	"pants": [
		{"id": "charcoal", "name": "CHARCOAL", "c": Color(0.17, 0.16, 0.17)},
		{"id": "olive", "name": "OLIVE DRAB", "c": Color(0.29, 0.31, 0.19)},
		{"id": "sand", "name": "WASTELAND SAND", "c": Color(0.55, 0.47, 0.34)},
		{"id": "navy", "name": "DEEP NAVY", "c": Color(0.13, 0.16, 0.27)},
	],
	"boots": [
		{"id": "tan", "name": "WORN TAN", "c": Color(0.52, 0.46, 0.38)},
		{"id": "coal", "name": "COAL", "c": Color(0.21, 0.2, 0.21)},
		{"id": "oxblood", "name": "OXBLOOD", "c": Color(0.42, 0.15, 0.12)},
		{"id": "bone", "name": "BONE", "c": Color(0.82, 0.79, 0.72)},
	],
	"gloves": [
		{"id": "black", "name": "BLACK", "c": Color(0.17, 0.16, 0.18)},
		{"id": "leather", "name": "BROWN LEATHER", "c": Color(0.42, 0.27, 0.16)},
		{"id": "olive", "name": "OLIVE", "c": Color(0.3, 0.32, 0.2)},
	],
	"goggles": [
		{"id": "on", "name": "GOGGLES UP"},
		{"id": "off", "name": "NO GOGGLES"},
	],
	"armor": [
		{"id": "full", "name": "PLATE + KNEES"},
		{"id": "plate", "name": "SHOULDER PLATE"},
		{"id": "knees", "name": "KNEE PLATES"},
		{"id": "none", "name": "NO ARMOR"},
	],
	"gear": [
		{"id": "full", "name": "BANDOLIER + HIP BAG"},
		{"id": "bandolier", "name": "BANDOLIER"},
		{"id": "bag", "name": "HIP BAG"},
		{"id": "none", "name": "TRAVEL LIGHT"},
	],
}


static func defaults() -> Dictionary:
	return {"color": "default", "hair": "classic", "pants": "charcoal", "boots": "tan",
			"gloves": "black", "goggles": "on", "armor": "full", "gear": "full"}


## Fills missing or unknown choices with defaults (old saves, removed items).
static func normalize(look: Variant) -> Dictionary:
	var out := defaults()
	if look is String:
		look = {"color": look}
	if look is Dictionary:
		for k in out.keys():
			var v := str((look as Dictionary).get(k, out[k]))
			if ids(k).has(v):
				out[k] = v
	return out


## The option ids for a slot, in order.
static func ids(slot: String) -> Array:
	if slot == "color":
		return PlayerArt.OUTFIT_ORDER.duplicate()
	var out := []
	for o: Dictionary in SLOTS.get(slot, []):
		out.append(o.id)
	return out


static func option_name(slot: String, id: String) -> String:
	if slot == "color":
		return PlayerArt.OUTFIT_NAMES.get(id, id.to_upper())
	return str(_opt(slot, id).get("name", id.to_upper()))


static func _opt(slot: String, id: String) -> Dictionary:
	for o: Dictionary in SLOTS.get(slot, []):
		if o.id == id:
			return o
	var list: Array = SLOTS.get(slot, [])
	return list[0] if list.size() > 0 else {}


static func jacket_color(look: Dictionary) -> Color:
	var pal: Dictionary = PlayerArt.PALETTES.get(look.get("color", "default"), PlayerArt.PALETTES["default"])
	var c: Color = pal.get("hoodie", Color(0.15, 0.15, 0.17))
	# very dark dyes get lifted a touch so seams and pockets still read
	if c.get_luminance() < 0.18:
		return c.lerp(Color(0.24, 0.24, 0.27), 0.45)
	return c


## Mesh name -> tint color for every tinted piece.
static func tints(look: Dictionary) -> Dictionary:
	var hair := _opt("hair", look.get("hair", "classic"))
	return {
		"Jacket": jacket_color(look),
		"HairA": hair.get("a", BLACK),
		"HairB": hair.get("b", WHITE),
		"Pants": _opt("pants", look.get("pants", "charcoal")).get("c", Color(0.17, 0.16, 0.17)),
		"Boots": _opt("boots", look.get("boots", "tan")).get("c", Color(0.52, 0.46, 0.38)),
		"Gloves": _opt("gloves", look.get("gloves", "black")).get("c", Color(0.17, 0.16, 0.18)),
	}


## Mesh name -> shown? for every piece that can be switched off.
static func shown(look: Dictionary) -> Dictionary:
	var armor: String = look.get("armor", "full")
	var gear: String = look.get("gear", "full")
	return {
		"Goggles": look.get("goggles", "on") == "on",
		"Shoulder": armor in ["full", "plate"],
		"Knees": armor in ["full", "knees"],
		"Bandolier": gear in ["full", "bandolier"],
		"Bag": gear in ["full", "bag"],
	}
