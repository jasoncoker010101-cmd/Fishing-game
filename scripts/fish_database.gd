class_name FishDatabase
extends RefCounted

const RARITIES := {
	"Common": {"chance": 0.60, "value": 1.0, "color": Color("#b8d8de")},
	"Uncommon": {"chance": 0.25, "value": 2.2, "color": Color("#77d895")},
	"Rare": {"chance": 0.10, "value": 5.0, "color": Color("#62a5ff")},
	"Epic": {"chance": 0.04, "value": 12.0, "color": Color("#c47cff")},
	"Legendary": {"chance": 0.009, "value": 35.0, "color": Color("#ffd45a")},
	"Mythical": {"chance": 0.001, "value": 100.0, "color": Color("#ff72d2")}
}

const FISH := [
	{"id":"minnow","name":"Minnow","rarity":"Common","min_weight":0.10,"max_weight":0.80,"base_value":5,"difficulty":0.35,"bait":"Any","location":"Starter Island","bite_time":2.0,"color":Color("#aee1df"),"description":"A tiny silver fish found close to shore."},
	{"id":"bluegill","name":"Bluegill","rarity":"Common","min_weight":0.25,"max_weight":2.20,"base_value":8,"difficulty":0.45,"bait":"Worm","location":"Starter Island","bite_time":2.5,"color":Color("#4d91bd"),"description":"A bright freshwater fish."},
	{"id":"carp","name":"Carp","rarity":"Uncommon","min_weight":1.0,"max_weight":8.0,"base_value":18,"difficulty":0.55,"bait":"Bread","location":"Starter Island","bite_time":3.0,"color":Color("#d3a05d"),"description":"A strong, determined bottom-feeder."},
	{"id":"perch","name":"Sunset Perch","rarity":"Uncommon","min_weight":0.4,"max_weight":3.0,"base_value":24,"difficulty":0.60,"bait":"Corn","location":"Starter Island","bite_time":3.2,"color":Color("#ed8a56"),"description":"A golden perch active near the pier."},
	{"id":"trout","name":"Rainbow Trout","rarity":"Rare","min_weight":1.2,"max_weight":7.5,"base_value":55,"difficulty":0.70,"bait":"Minnow","location":"Starter Island","bite_time":3.8,"color":Color("#dc7c79"),"description":"A quick trout with colorful stripes."},
	{"id":"puffer","name":"Coral Puffer","rarity":"Rare","min_weight":0.8,"max_weight":4.0,"base_value":72,"difficulty":0.68,"bait":"Shrimp","location":"Tropical Paradise","bite_time":4.0,"color":Color("#ffd66b"),"description":"A round tropical fish from warm reefs."},
	{"id":"parrotfish","name":"Parrotfish","rarity":"Uncommon","min_weight":1.0,"max_weight":6.0,"base_value":48,"difficulty":0.59,"bait":"Shrimp","location":"Tropical Paradise","bite_time":3.4,"color":Color("#f27c9c"),"description":"A colorful reef fish with a beak-like mouth."},
	{"id":"reef_shark","name":"Reef Shark","rarity":"Rare","min_weight":6.0,"max_weight":35.0,"base_value":125,"difficulty":0.76,"bait":"Minnow","location":"Tropical Paradise","bite_time":4.6,"color":Color("#8da9bc"),"description":"A swift shark patrolling the warm reef."},
	{"id":"glass_minnow","name":"Glass Minnow","rarity":"Common","min_weight":0.1,"max_weight":0.9,"base_value":7,"difficulty":0.38,"bait":"Worm","location":"Crystal Lake","bite_time":2.4,"color":Color("#abf3ef"),"description":"A nearly transparent lake fish."},
	{"id":"prism_perch","name":"Prism Perch","rarity":"Uncommon","min_weight":0.6,"max_weight":3.6,"base_value":35,"difficulty":0.57,"bait":"Corn","location":"Crystal Lake","bite_time":3.1,"color":Color("#88d0fa"),"description":"Its scales split sunlight into tiny rainbows."},
	{"id":"crystal_bass","name":"Crystal Bass","rarity":"Epic","min_weight":2.0,"max_weight":12.0,"base_value":140,"difficulty":0.78,"bait":"Glow Bait","location":"Crystal Lake","bite_time":4.5,"color":Color("#78e4ff"),"description":"A translucent bass pulsing with lake crystal."},
	{"id":"koi","name":"Golden Koi","rarity":"Epic","min_weight":1.5,"max_weight":9.0,"base_value":180,"difficulty":0.82,"bait":"Golden Bait","location":"Starter Island","bite_time":5.0,"color":Color("#ffd34e"),"description":"A prized koi said to bring good fortune."},
	{"id":"frostfin","name":"Frostfin","rarity":"Epic","min_weight":2.5,"max_weight":15.0,"base_value":220,"difficulty":0.84,"bait":"Shrimp","location":"Frozen Arctic","bite_time":5.2,"color":Color("#a8efff"),"description":"A cold-water fish wrapped in ice."},
	{"id":"ice_minnow","name":"Ice Minnow","rarity":"Common","min_weight":0.1,"max_weight":0.8,"base_value":8,"difficulty":0.4,"bait":"Worm","location":"Frozen Arctic","bite_time":2.8,"color":Color("#c6f4ff"),"description":"A tiny fish that thrives beneath the ice."},
	{"id":"snow_crab","name":"Snow Crab","rarity":"Uncommon","min_weight":0.5,"max_weight":4.5,"base_value":42,"difficulty":0.62,"bait":"Shrimp","location":"Frozen Arctic","bite_time":3.6,"color":Color("#e79b8e"),"description":"A hardy crab from the polar shelf."},
	{"id":"moonfin","name":"Moonfin","rarity":"Legendary","min_weight":5.0,"max_weight":30.0,"base_value":650,"difficulty":0.90,"bait":"Rare Lure","location":"Crystal Lake","bite_time":6.0,"color":Color("#b59cff"),"description":"A celestial fish that swims beneath moonlit water."},
	{"id":"lantern_eel","name":"Lantern Eel","rarity":"Rare","min_weight":2.0,"max_weight":15.0,"base_value":180,"difficulty":0.79,"bait":"Glow Bait","location":"Deep Sea","bite_time":5.0,"color":Color("#68dce2"),"description":"A deep-water eel with a luminous lure."},
	{"id":"abyss_tuna","name":"Abyss Tuna","rarity":"Epic","min_weight":12.0,"max_weight":65.0,"base_value":420,"difficulty":0.88,"bait":"Minnow","location":"Deep Sea","bite_time":6.2,"color":Color("#6481b0"),"description":"A powerful tuna roaming the deep current."},
	{"id":"ruin_carp","name":"Rune Carp","rarity":"Uncommon","min_weight":2.0,"max_weight":12.0,"base_value":95,"difficulty":0.66,"bait":"Bread","location":"Ancient Ruins","bite_time":4.0,"color":Color("#88b98c"),"description":"A carp marked with ancient glowing symbols."},
	{"id":"rune_koi","name":"Runestone Koi","rarity":"Epic","min_weight":3.0,"max_weight":18.0,"base_value":360,"difficulty":0.85,"bait":"Golden Bait","location":"Ancient Ruins","bite_time":5.5,"color":Color("#ddb873"),"description":"An old guardian of the sunken temple."},
	{"id":"ancient_ray","name":"Ancient Ray","rarity":"Legendary","min_weight":8.0,"max_weight":40.0,"base_value":850,"difficulty":0.92,"bait":"Rare Lure","location":"Ancient Ruins","bite_time":6.5,"color":Color("#8fc5a6"),"description":"An ancient ray carved with glowing runes."},
	{"id":"leviathan","name":"Abyssal Leviathan","rarity":"Mythical","min_weight":25.0,"max_weight":120.0,"base_value":2500,"difficulty":0.97,"bait":"Rare Lure","location":"Deep Sea","bite_time":8.0,"color":Color("#ff68d5"),"description":"A titanic mystery from the deepest trench."},
	{"id":"stingray","name":"Sand Stingray","rarity":"Rare","min_weight":3.0,"max_weight":22.0,"base_value":150,"difficulty":0.74,"bait":"Shrimp","location":"Tropical Paradise","bite_time":4.8,"color":Color("#c9b48a"),"description":"A flat, gliding ray that haunts the shallow sand."},
	{"id":"rock_crab","name":"Rock Crab","rarity":"Uncommon","min_weight":0.4,"max_weight":3.5,"base_value":40,"difficulty":0.58,"bait":"Shrimp","location":"Tropical Paradise","bite_time":3.8,"color":Color("#d9674a"),"description":"A stubborn shore crab with powerful claws."},
	{"id":"jellyfish","name":"Moon Jelly","rarity":"Rare","min_weight":0.3,"max_weight":4.0,"base_value":160,"difficulty":0.72,"bait":"Glow Bait","location":"Deep Sea","bite_time":5.0,"color":Color("#c8a6ff"),"description":"A drifting bell that glows softly in the dark water."},
	{"id":"swordfish","name":"Swordfish","rarity":"Epic","min_weight":20.0,"max_weight":90.0,"base_value":520,"difficulty":0.9,"bait":"Minnow","location":"Deep Sea","bite_time":6.4,"color":Color("#5d7fae"),"description":"A fast open-water hunter with a long bill."},
]

const MUTATIONS := [
	{"id":"none","name":"None","chance":0.78,"multiplier":1.0,"color":Color.WHITE},
	{"id":"golden","name":"Golden","chance":0.08,"multiplier":2.0,"color":Color("#ffd454")},
	{"id":"shiny","name":"Shiny","chance":0.055,"multiplier":1.8,"color":Color("#dfefff")},
	{"id":"glowing","name":"Glowing","chance":0.035,"multiplier":2.5,"color":Color("#79ffff")},
	{"id":"crystal","name":"Crystal","chance":0.025,"multiplier":3.0,"color":Color("#a8aaff")},
	{"id":"shadow","name":"Shadow","chance":0.018,"multiplier":3.5,"color":Color("#4c4266")},
	{"id":"rainbow","name":"Rainbow","chance":0.012,"multiplier":5.0,"color":Color("#ff89b5")},
	{"id":"frozen","name":"Frozen","chance":0.01,"multiplier":4.0,"color":Color("#aeefff")},
	{"id":"electric","name":"Electric","chance":0.008,"multiplier":5.5,"color":Color("#f3f75b")},
	{"id":"ancient","name":"Ancient","chance":0.009,"multiplier":6.0,"color":Color("#78b989")}
]

static func roll_fish(rng: RandomNumberGenerator) -> Dictionary:
	var roll := rng.randf()
	var cumulative := 0.0
	for rarity in ["Common","Uncommon","Rare","Epic","Legendary","Mythical"]:
		cumulative += RARITIES[rarity]["chance"]
		if roll <= cumulative:
			var pool: Array = FISH.filter(func(f): return f.rarity == rarity)
			if not pool.is_empty():
				var data: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
				var result := data.duplicate(true)
				result["weight"] = snapped(rng.randf_range(float(result["min_weight"]), float(result["max_weight"])), 0.01)
				result["mutation"] = roll_mutation(rng)
				result["value"] = calculate_value(result)
				return result
	return FISH[0].duplicate(true)

static func roll_fish_for_location(rng: RandomNumberGenerator, location: String) -> Dictionary:
	var pool: Array = FISH.filter(func(f): return f["location"] == location)
	if pool.is_empty():
		pool = FISH.filter(func(f): return f["location"] == "Starter Island")
	if pool.is_empty():
		pool = FISH
	var allowed_rarities: Array[String] = []
	for fish in pool:
		if not allowed_rarities.has(fish["rarity"]):
			allowed_rarities.append(fish["rarity"])
	var rarity_roll := rng.randf()
	var rarity := "Common"
	var cumulative := 0.0
	for tier in ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical"]:
		cumulative += float(RARITIES[tier]["chance"])
		if rarity_roll <= cumulative:
			rarity = tier
			break
	if not allowed_rarities.has(rarity):
		# Fall back to the nearest lower rarity this location offers so the
		# overall odds are not skewed towards rarer fish.
		var order := ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical"]
		var idx := order.find(rarity)
		while idx > 0 and not allowed_rarities.has(order[idx]):
			idx -= 1
		rarity = order[idx] if allowed_rarities.has(order[idx]) else allowed_rarities[0]
	var rarity_pool: Array = pool.filter(func(f): return f["rarity"] == rarity)
	var result: Dictionary = rarity_pool[rng.randi_range(0, rarity_pool.size() - 1)].duplicate(true)
	result["weight"] = snapped(rng.randf_range(float(result["min_weight"]), float(result["max_weight"])), 0.01)
	result["mutation"] = roll_mutation(rng)
	result["value"] = calculate_value(result)
	return result

static func roll_mutation(rng: RandomNumberGenerator) -> Dictionary:
	var roll := rng.randf()
	var cumulative := 0.0
	for mutation in MUTATIONS:
		cumulative += float(mutation["chance"])
		if roll <= cumulative:
			return mutation.duplicate(true)
	return MUTATIONS[0].duplicate(true)

static func calculate_value(fish: Dictionary) -> int:
	var rarity_info: Dictionary = RARITIES.get(fish["rarity"], RARITIES["Common"])
	var weight_factor := 1.0 + (float(fish["weight"]) / 10.0)
	var mutation_multiplier := float(fish["mutation"]["multiplier"]) if fish.has("mutation") else 1.0
	return maxi(1, int(round(float(fish["base_value"]) * weight_factor * rarity_info["value"] * mutation_multiplier)))
