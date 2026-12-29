extends Node

const WORLD_W: float = 480.0
const WORLD_H: float = 800.0
const JAR_RECT: Rect2 = Rect2(70.0, 170.0, 340.0, 555.0)
const WALL_T: float = 24.0
const DANGER_Y: float = 230.0 # JAR_RECT.position.y + 60.0
const SPAWN_Y: float = 122.0
const PHASE_TIME: float = 45.0
const SAVE_PATH: String = "user://elemental_merge_arena.cfg"

const COST_SHAKE: int = 15
const COST_BOMB: int = 25
const COST_REROLL: int = 10
const COST_UPGRADE_NEXT: int = 35
const COST_BUFF_ATK: int = 40
const COST_BUFF_HP: int = 40
const COST_EXTRA_TIME: int = 30

const ELEMENT_KEYS: Array[String] = ["fire", "water", "leaf", "spark"]

const ELEMENTS: Dictionary = {
	"fire": {
		"name": "Fire",
		"emoji": "🔥",
		"color": Color("#ff5722"),
		"dark": Color("#b71c1c"),
		"light": Color("#ffab91"),
		"glow": Color("#ff6e40"),
	},
	"water": {
		"name": "Water",
		"emoji": "💧",
		"color": Color("#29b6f6"),
		"dark": Color("#01579b"),
		"light": Color("#b3e5fc"),
		"glow": Color("#40c4ff"),
	},
	"leaf": {
		"name": "Leaf",
		"emoji": "🍃",
		"color": Color("#66bb6a"),
		"dark": Color("#1b5e20"),
		"light": Color("#c8e6c9"),
		"glow": Color("#69f0ae"),
	},
	"spark": {
		"name": "Spark",
		"emoji": "⚡",
		"color": Color("#ffca28"),
		"dark": Color("#f57f17"),
		"light": Color("#fff59d"),
		"glow": Color("#ffe082"),
	},
}

const CHAINS: Array[Dictionary] = [
	{"el": "fire", "tiers": ["Ember", "Tiny Flame", "Fire Fox", "Blaze Lion", "Magma Dragon"]},
	{"el": "water", "tiers": ["Droplet", "Bubble Crab", "Tide Otter", "Storm Whale", "Leviathan"]},
	{"el": "leaf", "tiers": ["Seed", "Sprout Bunny", "Moss Turtle", "Vine Treant", "World Stag"]},
	{"el": "spark", "tiers": ["Zap Ball", "Spark Chick", "Volt Cat", "Thunder Wolf", "Solar Phoenix"]},
]

const BOSS_NAMES: Dictionary = {
	"fire": "Inferno Titan",
	"water": "Abyssal Kraken",
	"leaf": "Elder Behemoth",
	"spark": "Storm Archon",
}

const RADII: Array[float] = [17.0, 23.0, 31.0, 42.0, 56.0]
const HP_BASE: Array[float] = [30.0, 55.0, 95.0, 160.0, 260.0]
const ATK_BASE: Array[float] = [6.0, 10.0, 18.0, 32.0, 55.0]
const SCORE_T: Array[int] = [10, 25, 60, 150, 400]

const BEATS: Dictionary = {
	"fire": ["leaf"],
	"leaf": ["water"],
	"water": ["fire"],
	"spark": ["water"],
}

const META_DEFS: Array[Dictionary] = [
	{"key": "start_coins", "name": "Starter Pouch", "desc": "+15 starting coins/lvl", "max": 5, "base_cost": 5, "step": 3},
	{"key": "base_hp", "name": "Vitality Core", "desc": "+8% squad HP/lvl", "max": 5, "base_cost": 6, "step": 4},
	{"key": "base_atk", "name": "Fury Core", "desc": "+8% squad ATK/lvl", "max": 5, "base_cost": 6, "step": 4},
	{"key": "jar_time", "name": "Chrono Glass", "desc": "+5s jar timer/lvl", "max": 4, "base_cost": 5, "step": 4},
]

var high_score: int = 0
var discovered: Dictionary = {} # key: "el:tier" -> true
var star_shards: int = 0
var meta_levels: Dictionary = {
	"start_coins": 0,
	"base_hp": 0,
	"base_atk": 0,
	"jar_time": 0,
}
var settings: Dictionary = {
	"muted": false,
	"shake": true,
	"battle_speed": 1,
}
var stats: Dictionary = {
	"runs": 0,
	"best_wave": 1,
	"total_merges": 0,
	"mythic_bursts": 0,
}

func _ready() -> void:
	load_persist()
	SfxPlayer.muted = bool(settings.get("muted", false))

func creature_stats(tier: int) -> Dictionary:
	var t := clampi(tier, 0, 4)
	return {
		"hp": HP_BASE[t],
		"atk": ATK_BASE[t],
		"r": RADII[t],
		"score": SCORE_T[t],
	}

func rand_spawn() -> Dictionary:
	var tier := 0 if randf() < 0.75 else 1
	var el := ELEMENT_KEYS[randi() % ELEMENT_KEYS.size()]
	return {"el": el, "tier": tier}

func is_super(atk_el: String, def_el: String) -> bool:
	var list: Array = BEATS.get(atk_el, [])
	return def_el in list

func compute_synergies(units: Array[Dictionary]) -> Dictionary:
	var counts: Dictionary = {"fire": 0, "water": 0, "leaf": 0, "spark": 0}
	for u in units:
		var el: String = str(u.get("el", ""))
		if counts.has(el):
			counts[el] = int(counts[el]) + 1
	var tiers: Dictionary = {}
	for el in ELEMENT_KEYS:
		var c := int(counts[el])
		tiers[el] = 2 if c >= 4 else (1 if c >= 2 else 0)
	return {"counts": counts, "tiers": tiers}

func get_meta_level(key: String) -> int:
	return int(meta_levels.get(key, 0))

func get_meta_cost(def: Dictionary) -> int:
	var lvl := get_meta_level(str(def["key"]))
	return int(def["base_cost"]) + lvl * int(def["step"])

func buy_meta_upgrade(key: String) -> bool:
	for def in META_DEFS:
		if str(def["key"]) == key:
			var lvl := get_meta_level(key)
			if lvl >= int(def["max"]):
				return false
			var cost := get_meta_cost(def)
			if star_shards < cost:
				return false
			star_shards -= cost
			meta_levels[key] = lvl + 1
			save_persist()
			return true
	return false

func get_starting_coins() -> int:
	return get_meta_level("start_coins") * 15

func get_meta_hp_mul() -> float:
	return 1.0 + float(get_meta_level("base_hp")) * 0.08

func get_meta_atk_mul() -> float:
	return 1.0 + float(get_meta_level("base_atk")) * 0.08

func get_phase_time() -> float:
	return PHASE_TIME + float(get_meta_level("jar_time")) * 5.0

func is_discovered(el: String, tier: int) -> bool:
	return discovered.has("%s:%d" % [el, tier])

func mark_discovered(el: String, tier: int) -> void:
	var key := "%s:%d" % [el, tier]
	if not discovered.has(key):
		discovered[key] = true
		save_persist()

func update_high_score(score: int) -> void:
	if score > high_score:
		high_score = score
		save_persist()

func record_merge(is_mythic: bool = false) -> void:
	if is_mythic:
		stats["mythic_bursts"] = int(stats.get("mythic_bursts", 0)) + 1
	else:
		stats["total_merges"] = int(stats.get("total_merges", 0)) + 1
	save_persist()

func record_run_end(wave_reached: int, score_val: int) -> int:
	stats["runs"] = int(stats.get("runs", 0)) + 1
	stats["best_wave"] = maxi(int(stats.get("best_wave", 1)), wave_reached)
	var earned := maxi(1, wave_reached * 2 + int(score_val / 500))
	star_shards += earned
	update_high_score(score_val)
	save_persist()
	return earned

func save_persist() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "high_score", high_score)
	cfg.set_value("save", "discovered", discovered.keys())
	cfg.set_value("save", "star_shards", star_shards)
	cfg.set_value("save", "meta_levels", meta_levels)
	cfg.set_value("save", "settings", settings)
	cfg.set_value("save", "stats", stats)
	cfg.save(SAVE_PATH)

func load_persist() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	high_score = int(cfg.get_value("save", "high_score", 0))
	var arr: Array = cfg.get_value("save", "discovered", [])
	discovered.clear()
	for k in arr:
		discovered[str(k)] = true
	star_shards = int(cfg.get_value("save", "star_shards", 0))
	var saved_meta: Dictionary = cfg.get_value("save", "meta_levels", {})
	for k in meta_levels.keys():
		if saved_meta.has(k):
			meta_levels[k] = int(saved_meta[k])
	var saved_set: Dictionary = cfg.get_value("save", "settings", {})
	for k in settings.keys():
		if saved_set.has(k):
			settings[k] = saved_set[k]
	var saved_stats: Dictionary = cfg.get_value("save", "stats", {})
	for k in stats.keys():
		if saved_stats.has(k):
			stats[k] = int(saved_stats[k])
