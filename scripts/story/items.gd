class_name Items
extends RefCounted
## Every item in the game, in one table. The inventory, the save file, the
## HUD, crafting and the equipment screen all read from here, so an item is
## added in exactly one place.
##
## Fields:
##   name, desc      shown on cards and in the detail panel
##   cat             category id (see CATS)
##   rarity          UiKit.RARITY tier, 0 common .. 4 legendary
##   icon            UiKit icon name
##   stack           how many fit in one bag slot (0 = not a bag item)
##   cap             hard cap on how many you can own (0 = no cap beyond bag space)
##   slot            equipment slot it goes in, if any
##   mods            for blaster mods: stat -> multiplier
##   heal            for consumables
##   important       draws the "key item" treatment

## Inventory categories, in tab order. "info" = shown, not carried in the bag.
const CATS := [
	{"id": "weapons", "name": "WEAPONS", "icon": "blaster"},
	{"id": "ammo", "name": "AMMUNITION", "icon": "ammo"},
	{"id": "grubs", "name": "GRUBS", "icon": "guppy"},
	{"id": "equipment", "name": "EQUIPMENT", "icon": "interact"},
	{"id": "materials", "name": "MATERIALS", "icon": "scrap"},
	{"id": "consumables", "name": "CONSUMABLES", "icon": "health"},
	{"id": "quest", "name": "QUEST ITEMS", "icon": "objective"},
	{"id": "collectibles", "name": "COLLECTIBLES", "icon": "shard"},
	{"id": "discoveries", "name": "DISCOVERIES", "icon": "chest"},
]

const DEFS := {
	# ---- weapons
	"grub_blaster": {"name": "Grub Blaster", "cat": "weapons", "rarity": 2, "icon": "blaster", "stack": 0, "slot": "primary",
		"important": true,
		"desc": "Ryder's gift. Launches your chambered Grub, and the Grub rides back after every shot."},
	# ---- ammunition
	"capsule": {"name": "Grub Capsule", "cat": "ammo", "rarity": 0, "icon": "ammo", "stack": 9, "cap": 9,
		"desc": "Capsules. Wild Grubs ride home in these. Refill at the capsule wall in the lab."},
	# ---- materials (Raider loot and things you gather)
	"scrap": {"name": "Scrap Bundle", "cat": "materials", "rarity": 0, "icon": "scrap", "stack": 10,
		"desc": "Bent plates and a stripped gear. The upgrade bench eats these."},
	"lock": {"name": "Cage Lock", "cat": "materials", "rarity": 1, "icon": "lock", "stack": 10,
		"desc": "A Grub Grabber cage lock. The spring inside is worth more than the lock."},
	"shard": {"name": "Glow Shard", "cat": "materials", "rarity": 2, "icon": "shard", "stack": 10,
		"desc": "A splinter of glowing crystal. Still warm."},
	"fiber": {"name": "Grass Fiber", "cat": "materials", "rarity": 0, "icon": "fiber", "stack": 20,
		"desc": "Tough grass pulled from the woods. Three twist into a bandage."},
	# ---- consumables
	"bandage": {"name": "Bandage", "cat": "consumables", "rarity": 1, "icon": "bandage", "stack": 5, "heal": 35.0,
		"desc": "Woven grass fiber. Patches you up for 35 health."},
	# ---- blaster mods (crafted at the lab's upgrade bench)
	"mod_barrel": {"name": "Scrap Barrel", "cat": "equipment", "rarity": 1, "icon": "mod_barrel", "stack": 1, "slot": "mod_barrel",
		"mods": {"damage": 1.15},
		"desc": "A heavier barrel sleeve. Every launch hits harder."},
	"mod_focus": {"name": "Shard Focus", "cat": "equipment", "rarity": 2, "icon": "mod_focus", "stack": 1, "slot": "mod_core",
		"mods": {"charge": 1.3},
		"desc": "A Glow Shard set in the chamber. The Obsidian meter fills faster."},
	"mod_spring": {"name": "Lock Spring", "cat": "equipment", "rarity": 1, "icon": "mod_spring", "stack": 1, "slot": "mod_spring",
		"mods": {"return": 0.8},
		"desc": "A cage-lock spring in the cradle. Your Grub snaps back sooner."},
}

## Equipment slots on Ryder, in screen order.
##   kind: weapon / mod / grub / quick / wear
const SLOTS := [
	{"id": "primary", "name": "PRIMARY", "kind": "weapon"},
	{"id": "secondary", "name": "SECONDARY", "kind": "weapon", "locked": "No sidearm yet"},
	{"id": "mod_barrel", "name": "BARREL MOD", "kind": "mod"},
	{"id": "mod_core", "name": "CORE MOD", "kind": "mod"},
	{"id": "mod_spring", "name": "CRADLE MOD", "kind": "mod"},
	{"id": "grub", "name": "CHAMBERED GRUB", "kind": "grub"},
	{"id": "capsules", "name": "CAPSULE BELT", "kind": "grub"},
	{"id": "quick", "name": "QUICK USE", "kind": "quick"},
]

## Recipes. station "" = anywhere, "bench" = the lab's upgrade bench.
const RECIPES := [
	{"id": "bandage", "out": "bandage", "n": 1, "cost": {"fiber": 3}, "station": ""},
	{"id": "mod_barrel", "out": "mod_barrel", "n": 1, "cost": {"scrap": 2, "lock": 1}, "station": "bench"},
	{"id": "mod_spring", "out": "mod_spring", "n": 1, "cost": {"lock": 2, "scrap": 1}, "station": "bench"},
	{"id": "mod_focus", "out": "mod_focus", "n": 1, "cost": {"shard": 2, "scrap": 1}, "station": "bench"},
]

## Bag size: each stack (up to its "stack" size) takes one slot.
const BAG_SLOTS := 20

## Things you found and looked at. Shown under Discoveries; the text is the
## line the kid says when you first look (story.gd _act).
const DISCOVERIES := {
	"station": {"name": "Guppy's Tank", "desc": "Guppy's tank. The warm rock still has his shape pressed into it."},
	"marks": {"name": "Doorframe Marks", "desc": "Ryder's marks on the doorframe. Eight, ten, fourteen... and one tiny smudge at the bottom for Guppy."},
	"rack": {"name": "Ryder's Old Blaster", "desc": "Ryder's old blaster. Ten years and he's never let me touch it."},
	"chest": {"name": "The Stash Chest", "desc": "Our stash. Anything worth keeping goes in here."},
	"pen": {"name": "The Play Pen", "desc": "The play pen. Room for a lot more Grubs than just Guppy."},
	"capsules": {"name": "Capsule Wall", "desc": "Capsules. Wild Grubs ride home in these."},
	"bench": {"name": "Upgrade Bench", "desc": "Upgrade bench. Damage, speed, glow... once Ryder finds the parts."},
	"train": {"name": "Training Ring", "desc": "The training ring. Targets pop out of the floor when the jobs call for it."},
}


static func def(id: String) -> Dictionary:
	return DEFS.get(id, {})


static func exists(id: String) -> bool:
	return DEFS.has(id)


static func stack_size(id: String) -> int:
	return int(def(id).get("stack", 0))


static func cap(id: String) -> int:
	return int(def(id).get("cap", 0))


static func in_bag(id: String) -> bool:
	return stack_size(id) > 0


static func cat_name(cat: String) -> String:
	for c: Dictionary in CATS:
		if c.id == cat:
			return c.name
	return cat.to_upper()


static func slot_def(slot: String) -> Dictionary:
	for s: Dictionary in SLOTS:
		if s.id == slot:
			return s
	return {}


static func recipe(id: String) -> Dictionary:
	for r: Dictionary in RECIPES:
		if r.id == id:
			return r
	return {}


## The blaster's numbers for a Grub with a set of equipped mods. The player
## fires with exactly these, and the equipment screen shows exactly these.
static func blaster_stats(g: Dictionary, mod_ids: Array) -> Dictionary:
	var m := {"damage": 1.0, "speed": 1.0, "return": 1.0, "charge": 1.0}
	for id: String in mod_ids:
		var mm: Dictionary = def(id).get("mods", {})
		for k: String in mm:
			m[k] = float(m.get(k, 1.0)) * float(mm[k])
	return {
		"damage": GrubData.damage(g) * m.damage,
		"burst": GrubData.burst_damage(g) * m.damage,
		"speed": GrubData.speed(g) * m.speed,
		"return": GrubData.return_time(g) * m["return"],
		"charge": GrubData.charge_rate(g) * m.charge,
	}


## Rows for stat panels: [key, label, format, higher_is_better]
const STAT_ROWS := [
	["damage", "DAMAGE", "%.1f", true],
	["burst", "BURST DAMAGE", "%.0f", true],
	["speed", "LAUNCH SPEED", "%.0f m/s", true],
	["return", "RETURN TIME", "%.2f s", false],
	["charge", "OBSIDIAN CHARGE", "x%.2f", true],
]
