class_name GrubData
extends RefCounted
## Everything about your Grubs that gets saved: Grub Bond, Bond Points,
## skill ranks, nickname and color variant, plus the numbers they give.
## Only Guppy for now; the dictionary is keyed by Grub id so more can join.

const BURST_BOND := 50.0
const MAX_RANK := 5
const PER_RANK := 0.05            # +5% per rank, +25% at max
const RANK_COST := [10, 20, 35, 55, 80]   # Bond Points for ranks 1..5

const SKILLS := [
	{"id": "damage", "name": "DAMAGE", "desc": "Each launch hits harder.", "color": Color(1.0, 0.45, 0.35)},
	{"id": "speed", "name": "SPEED", "desc": "Flies faster, easier to land on a moving target.", "color": Color(0.3, 0.9, 1.0)},
	{"id": "return", "name": "RETURN TIME", "desc": "Gets back to the blaster sooner.", "color": Color(0.35, 1.0, 0.6)},
	{"id": "charge", "name": "POWER CHARGE", "desc": "Fills the Obsidian meter faster.", "color": Color(0.75, 0.4, 1.0)},
]

# Base numbers for Guppy
const BASE := {"damage": 12.0, "speed": 44.0, "return": 0.6, "charge": 1.9, "burst": 45.0}

# Color variants unlock as your bond grows. [id, name, glow color, bond needed]
const VARIANTS := [
	["nightglass", "NIGHTGLASS", Color(0.72, 0.25, 1.0), 0.0],
	["ember", "EMBER", Color(1.0, 0.5, 0.15), 55.0],
	["frostbite", "FROSTBITE", Color(0.35, 0.9, 1.0), 65.0],
	["venom", "VENOM", Color(0.4, 1.0, 0.35), 80.0],
	["gilded", "GILDED", Color(1.0, 0.82, 0.3), 95.0],
]

const POWER_MOVES := [
	{"name": "OBSIDIAN BURST", "bond": 50.0,
		"desc": "Guppy turns to living glass for one launch. Shards, crystal spikes and a shockwave that hits everything nearby."},
	{"name": "???", "bond": 75.0, "desc": "Guppy has more in him. Keep growing your bond."},
]


static func fresh() -> Dictionary:
	return {"guppy": {"name": "Guppy", "nickname": "", "bond": 49.0, "bp": 0,
			"skills": {"damage": 0, "speed": 0, "return": 0, "charge": 0},
			"variant": "nightglass", "missions": 0, "stars": 0}}


static func display_name(g: Dictionary) -> String:
	var n: String = g.get("nickname", "")
	return n if n != "" else str(g.get("name", "Guppy"))


static func rank(g: Dictionary, skill: String) -> int:
	return int(g.get("skills", {}).get(skill, 0))


static func cost(g: Dictionary, skill: String) -> int:
	var r := rank(g, skill)
	return -1 if r >= MAX_RANK else int(RANK_COST[r])


static func can_buy(g: Dictionary, skill: String) -> bool:
	var c := cost(g, skill)
	return c > 0 and int(g.get("bp", 0)) >= c


static func buy(g: Dictionary, skill: String) -> bool:
	if not can_buy(g, skill):
		return false
	g["bp"] = int(g["bp"]) - cost(g, skill)
	g["skills"][skill] = rank(g, skill) + 1
	return true


static func damage(g: Dictionary) -> float:
	return BASE.damage * (1.0 + PER_RANK * rank(g, "damage"))


static func burst_damage(g: Dictionary) -> float:
	return BASE.burst * (1.0 + PER_RANK * rank(g, "damage"))


static func speed(g: Dictionary) -> float:
	return BASE.speed * (1.0 + PER_RANK * rank(g, "speed"))


static func return_time(g: Dictionary) -> float:
	return BASE["return"] * (1.0 - PER_RANK * rank(g, "return"))


static func charge_rate(g: Dictionary) -> float:
	return BASE.charge * (1.0 + PER_RANK * rank(g, "charge"))


static func variant_color(g: Dictionary) -> Color:
	for v in VARIANTS:
		if v[0] == g.get("variant", "nightglass"):
			return v[2]
	return VARIANTS[0][2]


static func burst_unlocked(g: Dictionary) -> bool:
	return float(g.get("bond", 0.0)) >= BURST_BOND
