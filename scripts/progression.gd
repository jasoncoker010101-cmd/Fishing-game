class_name Progression
extends RefCounted
## Pure, testable progression rules: achievements, daily rewards, upgrades and
## inventory sorting/filtering. Operates on the save-state dictionary only.

const RARITY_ORDER := ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical"]

## stat = key in state["stats"], goal = threshold, reward = coins
const ACHIEVEMENTS := [
	{"id": "first_catch", "title": "First Catch", "desc": "Catch your first fish", "stat": "catches", "goal": 1, "reward": 25},
	{"id": "catch_25", "title": "Dedicated Angler", "desc": "Catch 25 fish", "stat": "catches", "goal": 25, "reward": 150},
	{"id": "catch_100", "title": "Centurion", "desc": "Catch 100 fish", "stat": "catches", "goal": 100, "reward": 600},
	{"id": "big_fish", "title": "Heavy Lifter", "desc": "Land a fish over 20 kg", "stat": "best_weight", "goal": 20.0, "reward": 300},
	{"id": "mutant", "title": "Strange Waters", "desc": "Catch a mutated fish", "stat": "mutated", "goal": 1, "reward": 200},
	{"id": "rich", "title": "Fish Merchant", "desc": "Earn 1,000 coins from sales", "stat": "sold_coins", "goal": 1000, "reward": 250},
	{"id": "traveler", "title": "Island Hopper", "desc": "Travel to 3 different worlds", "stat": "worlds_visited", "goal": 3, "reward": 400},
	{"id": "sailor", "title": "Sea Legs", "desc": "Take the boat out 5 times", "stat": "boat_trips", "goal": 5, "reward": 150},
	{"id": "collector", "title": "Bestiary Scholar", "desc": "Discover 10 species", "stat": "species", "goal": 10, "reward": 500},
	{"id": "rare_find", "title": "Rare Find", "desc": "Catch an Epic or better fish", "stat": "epic_catches", "goal": 1, "reward": 350},
]

## Upgrades with real gameplay effects (see Progression.effect).
## per_level = effect size per level, base_price scales with the next level.
const UPGRADES := {
	"Tackle Box": {"max": 3, "base_price": 300, "desc": "+4 inventory slots per level", "kind": "capacity"},
	"Lucky Charm": {"max": 3, "base_price": 450, "desc": "Fish bite 7% faster per level", "kind": "bite", "per_level": 0.07},
	"Line Reinforcer": {"max": 3, "base_price": 500, "desc": "Line tension builds 10% slower per level", "kind": "tension", "per_level": 0.10},
	"Outboard Motor": {"max": 3, "base_price": 600, "desc": "Boat top speed +15% per level", "kind": "boat", "per_level": 0.15},
}

const BOAT_PAINTS := {
	"Classic": {"price": 0, "color": Color(1, 1, 1)},
	"Ocean Blue": {"price": 150, "color": Color("#4a8fd8")},
	"Sunset Red": {"price": 150, "color": Color("#d8574a")},
	"Mint": {"price": 150, "color": Color("#5fd3a2")},
}

const DAILY_REWARDS := [
	{"coins": 50, "bait": ""},
	{"coins": 80, "bait": "Worm"},
	{"coins": 120, "bait": "Bread"},
	{"coins": 160, "bait": "Corn"},
	{"coins": 220, "bait": "Minnow"},
	{"coins": 300, "bait": "Shrimp"},
	{"coins": 500, "bait": "Golden Bait"},
]

static func default_stats() -> Dictionary:
	return {"catches": 0, "best_weight": 0.0, "mutated": 0, "sold_coins": 0, "worlds_visited": 1,
		"boat_trips": 0, "casts": 0, "species": 0, "epic_catches": 0, "visited": ["Starter Island"]}

static func stat_value(state: Dictionary, stat: String) -> float:
	var stats: Dictionary = state.get("stats", {})
	if stat == "species":
		return float(state.get("bestiary", {}).size())
	return float(stats.get(stat, 0))

static func ensure_state(state: Dictionary) -> void:
	var defaults := default_stats()
	if not state.has("stats") or not (state["stats"] is Dictionary):
		state["stats"] = defaults
	for key in defaults:
		if not state["stats"].has(key):
			state["stats"][key] = defaults[key]
	if not state.has("achievements") or not (state["achievements"] is Array):
		state["achievements"] = []
	if not state.has("upgrades") or not (state["upgrades"] is Dictionary):
		state["upgrades"] = {}
	if not state.has("daily") or not (state["daily"] is Dictionary):
		state["daily"] = {"last_day": -1, "streak": 0}
	if not state.has("boat_paint") or not (state.get("boat_paint") is String):
		state["boat_paint"] = "Classic"
	if not state.has("owned_paints") or not (state["owned_paints"] is Array):
		state["owned_paints"] = ["Classic"]

static func record_catch(state: Dictionary, fish: Dictionary) -> void:
	ensure_state(state)
	var stats: Dictionary = state["stats"]
	stats["catches"] = int(stats["catches"]) + 1
	stats["best_weight"] = maxf(float(stats["best_weight"]), float(fish.get("weight", 0.0)))
	if str(fish.get("mutation", {}).get("name", "None")) != "None":
		stats["mutated"] = int(stats["mutated"]) + 1
	if RARITY_ORDER.find(str(fish.get("rarity", "Common"))) >= 3:
		stats["epic_catches"] = int(stats["epic_catches"]) + 1

static func record_sale(state: Dictionary, coins: int) -> void:
	ensure_state(state)
	state["stats"]["sold_coins"] = int(state["stats"]["sold_coins"]) + maxi(0, coins)

static func record_visit(state: Dictionary, location: String) -> void:
	ensure_state(state)
	var visited: Array = state["stats"]["visited"]
	if not visited.has(location):
		visited.append(location)
	state["stats"]["worlds_visited"] = visited.size()

## Grants any newly satisfied achievements and returns them.
static func check_achievements(state: Dictionary) -> Array:
	ensure_state(state)
	var unlocked: Array = []
	for a in ACHIEVEMENTS:
		if state["achievements"].has(a["id"]):
			continue
		if stat_value(state, str(a["stat"])) >= float(a["goal"]):
			state["achievements"].append(a["id"])
			state["coins"] = int(state["coins"]) + int(a["reward"])
			unlocked.append(a)
	return unlocked

static func daily_status(state: Dictionary, today: int) -> Dictionary:
	ensure_state(state)
	var last := int(state["daily"]["last_day"])
	var streak := int(state["daily"]["streak"])
	var claimable := last != today
	var next_streak := streak + 1 if last == today - 1 else 1
	if last == today:
		next_streak = streak
	return {"claimable": claimable, "next_streak": next_streak, "streak": streak}

## today = integer day number (unix_seconds / 86400). Returns the reward or {}.
static func claim_daily(state: Dictionary, today: int) -> Dictionary:
	var status := daily_status(state, today)
	if not status["claimable"]:
		return {}
	var streak := int(status["next_streak"])
	var reward: Dictionary = DAILY_REWARDS[(streak - 1) % DAILY_REWARDS.size()].duplicate()
	state["daily"]["last_day"] = today
	state["daily"]["streak"] = streak
	state["coins"] = int(state["coins"]) + int(reward["coins"])
	if str(reward["bait"]) != "":
		state["baits"][reward["bait"]] = int(state["baits"].get(reward["bait"], 0)) + 1
	reward["streak"] = streak
	return reward

static func upgrade_level(state: Dictionary, upgrade: String) -> int:
	return int(state.get("upgrades", {}).get(upgrade, 0))

static func upgrade_price(state: Dictionary, upgrade: String) -> int:
	return int(UPGRADES[upgrade]["base_price"]) * (upgrade_level(state, upgrade) + 1)

## Returns "" on success, otherwise a reason string.
static func buy_upgrade(state: Dictionary, upgrade: String) -> String:
	ensure_state(state)
	if not UPGRADES.has(upgrade):
		return "Unknown upgrade"
	var level := upgrade_level(state, upgrade)
	if level >= int(UPGRADES[upgrade]["max"]):
		return "Already at max level"
	var price := upgrade_price(state, upgrade)
	if int(state["coins"]) < price:
		return "Not enough coins"
	state["coins"] = int(state["coins"]) - price
	state["upgrades"][upgrade] = level + 1
	if UPGRADES[upgrade]["kind"] == "capacity":
		state["inventory_capacity"] = int(state["inventory_capacity"]) + 4
	return ""

## Multiplier/amount for a gameplay system: "bite" (wait multiplier), "tension"
## (gain multiplier), "boat" (speed multiplier).
static func effect(state: Dictionary, kind: String) -> float:
	for name in UPGRADES:
		var u: Dictionary = UPGRADES[name]
		if u["kind"] == kind and u.has("per_level"):
			var lvl := upgrade_level(state, name)
			match kind:
				"bite", "tension":
					return maxf(0.3, 1.0 - float(u["per_level"]) * lvl)
				"boat":
					return 1.0 + float(u["per_level"]) * lvl
	return 1.0

static func buy_paint(state: Dictionary, paint: String) -> String:
	ensure_state(state)
	if not BOAT_PAINTS.has(paint):
		return "Unknown paint"
	if not state["owned_paints"].has(paint):
		var price := int(BOAT_PAINTS[paint]["price"])
		if int(state["coins"]) < price:
			return "Not enough coins"
		state["coins"] = int(state["coins"]) - price
		state["owned_paints"].append(paint)
	state["boat_paint"] = paint
	return ""

## sort: "weight" | "value" | "rarity" | "name"; filter: "All" | rarity name | "Locked" | "Unlocked" | "Mutated"
static func filter_sort(inventory: Array, sort_mode: String, filter_mode: String) -> Array:
	var out: Array = []
	for fish in inventory:
		match filter_mode:
			"All":
				out.append(fish)
			"Locked":
				if bool(fish.get("locked", false)):
					out.append(fish)
			"Unlocked":
				if not bool(fish.get("locked", false)):
					out.append(fish)
			"Mutated":
				if str(fish.get("mutation", {}).get("name", "None")) != "None":
					out.append(fish)
			_:
				if str(fish.get("rarity", "")) == filter_mode:
					out.append(fish)
	match sort_mode:
		"value":
			out.sort_custom(func(a, b): return int(a["value"]) > int(b["value"]))
		"rarity":
			out.sort_custom(func(a, b): return RARITY_ORDER.find(a["rarity"]) > RARITY_ORDER.find(b["rarity"]))
		"name":
			out.sort_custom(func(a, b): return str(a["name"]) < str(b["name"]))
		_:
			out.sort_custom(func(a, b): return float(a["weight"]) > float(b["weight"]))
	return out
