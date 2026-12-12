extends SceneTree

var failures: Array[String] = []

func check(c: bool, m: String) -> void:
	if not c:
		failures.append(m)
		printerr("FAIL: " + m)

func fish(rarity: String, weight: float, value: int, mutation: String = "None", name: String = "F") -> Dictionary:
	return {"name": name, "rarity": rarity, "weight": weight, "value": value, "locked": false, "mutation": {"name": mutation}}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# --- achievements ---
	var st := SaveManager.default_state()
	Progression.ensure_state(st)
	check(Progression.check_achievements(st).is_empty(), "No achievements at the start")
	Progression.record_catch(st, fish("Common", 1.0, 5))
	var coins_before: int = st["coins"]
	var got := Progression.check_achievements(st)
	check(got.size() == 1 and got[0]["id"] == "first_catch", "First catch unlocks exactly one achievement")
	check(st["coins"] == coins_before + 25, "Achievement pays its coin reward")
	check(Progression.check_achievements(st).is_empty(), "Achievements are not granted twice")
	Progression.record_catch(st, fish("Epic", 25.0, 300, "Golden"))
	var ids: Array = []
	for a in Progression.check_achievements(st):
		ids.append(a["id"])
	check(ids.has("big_fish") and ids.has("mutant") and ids.has("rare_find"), "Heavy, mutated and Epic catches unlock their achievements: %s" % [ids])
	Progression.record_visit(st, "Crystal Lake")
	Progression.record_visit(st, "Crystal Lake")
	check(st["stats"]["worlds_visited"] == 2, "Visiting the same world twice counts once")

	# --- daily reward ---
	var d := SaveManager.default_state()
	Progression.ensure_state(d)
	check(Progression.daily_status(d, 100)["claimable"], "Daily reward is claimable at first")
	var coins0: int = d["coins"]
	var r1 := Progression.claim_daily(d, 100)
	check(r1["streak"] == 1 and d["coins"] == coins0 + 50, "Day 1 gives 50 coins")
	check(Progression.claim_daily(d, 100).is_empty(), "Cannot claim twice on the same day")
	var r2 := Progression.claim_daily(d, 101)
	check(r2["streak"] == 2, "Consecutive day extends the streak")
	check(d["baits"]["Worm"] == 6, "Day 2 grants a Worm")
	var r3 := Progression.claim_daily(d, 105)
	check(r3["streak"] == 1, "Missing days resets the streak")
	var d2 := SaveManager.default_state()
	Progression.ensure_state(d2)
	for day in range(200, 208):
		Progression.claim_daily(d2, day)
	check(d2["daily"]["streak"] == 8, "Streak keeps counting past the reward cycle")

	# --- upgrades with real effects ---
	var u := SaveManager.default_state()
	Progression.ensure_state(u)
	check(Progression.buy_upgrade(u, "Lucky Charm") == "Not enough coins", "Cannot buy without coins")
	u["coins"] = 100000
	var cap0: int = u["inventory_capacity"]
	check(Progression.effect(u, "bite") == 1.0, "No bite bonus before upgrades")
	check(Progression.buy_upgrade(u, "Lucky Charm") == "", "Buy Lucky Charm")
	check(absf(Progression.effect(u, "bite") - 0.93) < 0.001, "Lucky Charm level 1 shortens bites by 7%")
	Progression.buy_upgrade(u, "Lucky Charm")
	Progression.buy_upgrade(u, "Lucky Charm")
	check(Progression.buy_upgrade(u, "Lucky Charm") == "Already at max level", "Upgrades cap at max level")
	check(Progression.buy_upgrade(u, "Tackle Box") == "" and u["inventory_capacity"] == cap0 + 4, "Tackle Box adds 4 inventory slots")
	Progression.buy_upgrade(u, "Line Reinforcer")
	check(absf(Progression.effect(u, "tension") - 0.9) < 0.001, "Line Reinforcer slows tension 10%")
	Progression.buy_upgrade(u, "Outboard Motor")
	check(absf(Progression.effect(u, "boat") - 1.15) < 0.001, "Outboard Motor adds 15% speed")
	var price_before := Progression.upgrade_price(u, "Outboard Motor")
	check(price_before == 1200, "Second level costs double (got %d)" % price_before)
	check(Progression.buy_paint(u, "Ocean Blue") == "" and u["boat_paint"] == "Ocean Blue", "Buy and apply boat paint")
	var coins_after_paint: int = u["coins"]
	check(Progression.buy_paint(u, "Ocean Blue") == "" and u["coins"] == coins_after_paint, "Re-applying an owned paint is free")

	# --- inventory sort / filter ---
	var inv := [fish("Common", 1.0, 10, "None", "Bass"), fish("Rare", 5.0, 100, "Golden", "Trout"), fish("Epic", 3.0, 50, "None", "Ray")]
	inv[0]["locked"] = true
	check(Progression.filter_sort(inv, "weight", "All")[0]["name"] == "Trout", "Sort by weight puts the heaviest first")
	check(Progression.filter_sort(inv, "value", "All")[1]["name"] == "Ray", "Sort by value")
	check(Progression.filter_sort(inv, "rarity", "All")[0]["name"] == "Ray", "Sort by rarity puts Epic first")
	check(Progression.filter_sort(inv, "name", "All")[0]["name"] == "Bass", "Sort by name")
	check(Progression.filter_sort(inv, "weight", "Locked").size() == 1, "Locked filter")
	check(Progression.filter_sort(inv, "weight", "Unlocked").size() == 2, "Unlocked filter")
	check(Progression.filter_sort(inv, "weight", "Mutated").size() == 1, "Mutated filter")
	check(Progression.filter_sort(inv, "weight", "Epic").size() == 1, "Rarity filter")
	check(Progression.filter_sort(inv, "weight", "Mythical").is_empty(), "Empty filter result")

	# --- old saves without the new fields load safely ---
	var old := {"coins": 5, "baits": {}, "inventory_capacity": 12, "bestiary": {}}
	Progression.ensure_state(old)
	check(old["stats"]["catches"] == 0 and old["daily"]["streak"] == 0, "Old saves are upgraded in place")

	if failures.is_empty():
		print("Progression tests passed.")
		quit(0)
	else:
		printerr("%d progression checks failed." % failures.size())
		quit(1)
