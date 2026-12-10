class_name Inventory
extends RefCounted
## Ryder's field pack: what you carry, what you own and what you have
## equipped. The only inventory in the game; the save file, the HUD, the
## inventory screen, crafting and the player's shots all go through it.
##
## counts    bag items by id (capsules, materials, consumables, loose mods)
## weapons   weapons you own (not bag items)
## equipped  slot id -> item id ("" = empty)

signal changed
signal added(id: String, n: int)          # for the "item acquired" toast
signal refused(id: String, why: String)   # bag full, at cap...

var counts: Dictionary = {}
var weapons: Array = []
var equipped: Dictionary = {}


func _init() -> void:
	reset()


func reset() -> void:
	counts = {}
	weapons = []
	equipped = {"primary": "", "mod_barrel": "", "mod_core": "", "mod_spring": "", "quick": ""}
	changed.emit()


# ------------------------------------------------------------------ queries

func count(id: String) -> int:
	return int(counts.get(id, 0))


## Owned anywhere: in the bag, equipped, or (weapons) in the armory.
func owned(id: String) -> int:
	if weapons.has(id):
		return 1
	var n := count(id)
	for s: String in equipped:
		if equipped[s] == id and Items.in_bag(id) and s != "quick":
			n += 1
	return n


func has(id: String, n: int = 1) -> bool:
	return count(id) >= n


## Bag slots taken: every started stack counts as one.
func slots_used() -> int:
	var n := 0
	for id: String in counts:
		var c := int(counts[id])
		if c > 0:
			n += int(ceil(float(c) / float(maxi(Items.stack_size(id), 1))))
	return n


func free_slots() -> int:
	return Items.BAG_SLOTS - slots_used()


## How many more of `id` fit right now (stack room + free slots, then any cap).
func room_for(id: String) -> int:
	var st := Items.stack_size(id)
	if st <= 0:
		return 0
	var c := count(id)
	var partial := (st - c % st) % st
	var room := partial + free_slots() * st
	var cp := Items.cap(id)
	if cp > 0:
		room = mini(room, maxi(cp - owned(id), 0))
	return maxi(room, 0)


## The bag as display stacks: [{id, n}], each at most one stack big.
func stacks() -> Array:
	var out: Array = []
	for id: String in counts:
		var c := int(counts[id])
		var st := maxi(Items.stack_size(id), 1)
		while c > 0:
			out.append({"id": id, "n": mini(c, st)})
			c -= st
	return out


func equipped_mods() -> Array:
	var out: Array = []
	for s: String in ["mod_barrel", "mod_core", "mod_spring"]:
		if str(equipped.get(s, "")) != "":
			out.append(equipped[s])
	return out


func weapon_ready() -> bool:
	return str(equipped.get("primary", "")) == "grub_blaster"


# ------------------------------------------------------------------ changes

## Adds up to n; returns how many went in. Never goes past bag space or a cap.
func add(id: String, n: int = 1, announce: bool = true) -> int:
	if not Items.in_bag(id) or n <= 0:
		return 0
	var k := mini(n, room_for(id))
	if k <= 0:
		refused.emit(id, "full" if Items.cap(id) <= 0 or owned(id) < Items.cap(id) else "cap")
		return 0
	counts[id] = count(id) + k
	_auto_quick(id)
	if announce:
		added.emit(id, k)
	changed.emit()
	return k


## The first consumable you get drops into the empty quick-use slot.
func _auto_quick(id: String) -> void:
	if Items.def(id).has("heal") and str(equipped.get("quick", "")) == "":
		equipped["quick"] = id


func remove(id: String, n: int = 1) -> bool:
	if n <= 0 or count(id) < n:
		return false
	counts[id] = count(id) - n
	if int(counts[id]) <= 0:
		counts.erase(id)
		# a quick-use slot pointing at nothing stays assigned, it just reads empty
	changed.emit()
	return true


## Sets a bag count directly (clamped to the cap). Used by old code paths
## such as the capsule wall.
func set_count(id: String, n: int) -> void:
	var cp := Items.cap(id)
	var v := maxi(n, 0)
	if cp > 0:
		v = mini(v, cp)
	if v <= 0:
		counts.erase(id)
	else:
		counts[id] = v
	changed.emit()


func grant_weapon(id: String, equip_now: bool = true) -> void:
	if not weapons.has(id):
		weapons.append(id)
		if equip_now and str(equipped.get("primary", "")) == "":
			equipped["primary"] = id
		added.emit(id, 1)
	changed.emit()


## Puts `id` in `slot`. Returns "" on success, or a short reason.
func equip(slot: String, id: String) -> String:
	var sd := Items.slot_def(slot)
	if sd.is_empty():
		return "NO SUCH SLOT"
	if sd.has("locked"):
		return str(sd.locked).to_upper()
	var d := Items.def(id)
	match str(sd.kind):
		"weapon":
			if not weapons.has(id) or str(d.get("slot", "")) != slot:
				return "CAN'T EQUIP THAT HERE"
			equipped[slot] = id
		"mod":
			if str(d.get("slot", "")) != slot:
				return "WRONG MOD SLOT"
			if not has(id):
				return "NOT IN YOUR BAG"
			var old := str(equipped.get(slot, ""))
			counts[id] = count(id) - 1
			if int(counts[id]) <= 0:
				counts.erase(id)
			if old != "":
				counts[old] = count(old) + 1
			equipped[slot] = id
		"quick":
			if not d.has("heal"):
				return "ONLY CONSUMABLES GO HERE"
			equipped[slot] = id
		_:
			return "THAT SLOT IS FIXED"
	changed.emit()
	return ""


func unequip(slot: String) -> String:
	var sd := Items.slot_def(slot)
	var cur := str(equipped.get(slot, ""))
	if sd.is_empty() or cur == "":
		return "NOTHING EQUIPPED"
	match str(sd.kind):
		"mod":
			if room_for(cur) <= 0:
				return "BAG FULL"
			counts[cur] = count(cur) + 1
		"weapon", "quick":
			pass
		_:
			return "THAT SLOT IS FIXED"
	equipped[slot] = ""
	changed.emit()
	return ""


## "" if the recipe can be made here, else the reason.
func craft_check(rid: String, at_bench: bool) -> String:
	var r := Items.recipe(rid)
	if r.is_empty():
		return "UNKNOWN RECIPE"
	if str(r.station) == "bench" and not at_bench:
		return "NEEDS THE UPGRADE BENCH"
	for k: String in r.cost:
		if count(k) < int(r.cost[k]):
			return "NEED %d %s" % [int(r.cost[k]) - count(k), str(Items.def(k).name).to_upper()]
	# the ingredients free space as they go, so check what's left after
	var used := 0
	for k: String in r.cost:
		var st := maxi(Items.stack_size(k), 1)
		var before := int(ceil(float(count(k)) / st))
		var after := int(ceil(float(count(k) - int(r.cost[k])) / st))
		used += after - before
	var out: String = r.out
	var st_o := maxi(Items.stack_size(out), 1)
	var c := count(out)
	var need := int(ceil(float(c + int(r.n)) / st_o)) - int(ceil(float(c) / st_o))
	if slots_used() + used + need > Items.BAG_SLOTS:
		return "BAG FULL"
	var cp := Items.cap(out)
	if cp > 0 and owned(out) + int(r.n) > cp:
		return "CAN'T CARRY MORE"
	return ""


func craft(rid: String, at_bench: bool) -> String:
	var why := craft_check(rid, at_bench)
	if why != "":
		return why
	var r := Items.recipe(rid)
	for k: String in r.cost:
		counts[k] = count(k) - int(r.cost[k])
		if int(counts[k]) <= 0:
			counts.erase(k)
	counts[r.out] = count(r.out) + int(r.n)
	_auto_quick(r.out)
	added.emit(r.out, int(r.n))
	changed.emit()
	return ""


# ------------------------------------------------------------------ save

func to_dict() -> Dictionary:
	return {"counts": counts.duplicate(), "weapons": weapons.duplicate(), "equipped": equipped.duplicate()}


## Loads a saved pack. Unknown ids are dropped, counts clamped, slots checked,
## so a hand-edited or older save can't put the pack in a bad state.
func from_dict(d: Dictionary) -> void:
	reset()
	var c: Variant = d.get("counts", {})
	if c is Dictionary:
		for id: Variant in c:
			var sid := str(id)
			if Items.in_bag(sid):
				var n := int(c[id])
				if n > 0:
					counts[sid] = n
	var w: Variant = d.get("weapons", [])
	if w is Array:
		for id: Variant in w:
			if Items.exists(str(id)) and str(Items.def(str(id)).cat) == "weapons" and not weapons.has(str(id)):
				weapons.append(str(id))
	var e: Variant = d.get("equipped", {})
	if e is Dictionary:
		for slot: String in equipped:
			var id := str(e.get(slot, ""))
			if id == "":
				continue
			var dd := Items.def(id)
			if dd.is_empty():
				continue
			if slot == "quick":
				if dd.has("heal"):
					equipped[slot] = id
			elif slot == "primary":
				if weapons.has(id):
					equipped[slot] = id
			elif str(dd.get("slot", "")) == slot:
				equipped[slot] = id
	# caps and bag space
	for id: String in counts.keys():
		var cp := Items.cap(id)
		if cp > 0 and owned(id) > cp:
			counts[id] = maxi(cp - (owned(id) - count(id)), 0)
	while slots_used() > Items.BAG_SLOTS:
		var biggest := ""
		for id: String in counts:
			if biggest == "" or int(counts[id]) > int(counts[biggest]):
				biggest = id
		counts[biggest] = int(counts[biggest]) - 1
		if int(counts[biggest]) <= 0:
			counts.erase(biggest)
	changed.emit()
