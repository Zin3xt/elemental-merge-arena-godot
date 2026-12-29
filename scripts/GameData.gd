extends Node

const WORLD_W: float = 480.0
const WORLD_H: float = 800.0
const JAR_RECT: Rect2 = Rect2(70.0, 170.0, 340.0, 590.0)
const WALL_T: float = 24.0
const DANGER_Y: float = 230.0 # JAR_RECT.position.y + 60.0
const SPAWN_Y: float = 120.0
const PHASE_TIME: float = 45.0
const SAVE_PATH: String = "user://elemental_merge_arena.cfg"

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

var high_score: int = 0
var discovered: Dictionary = {} # key: "el:tier" -> true

func _ready() -> void:
	load_persist()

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

func save_persist() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "high_score", high_score)
	cfg.set_value("save", "discovered", discovered.keys())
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
