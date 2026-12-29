extends Node2D

enum Phase { JAR, BATTLE, TRANSITION, OVER }

var phase: int = Phase.JAR
var score: int = 0
var coins: int = 0
var wave: int = 1
var time_left: float = GameData.PHASE_TIME

var next_spawn: Dictionary = {}
var preview_spawn: Dictionary = {}
var held_spawn: Dictionary = {}
var hold_used_this_drop: bool = false
var bomb_mode: bool = false
var wave_atk_buff: float = 0.0
var wave_hp_buff: float = 0.0

var spawn_x: float = GameData.WORLD_W * 0.5
var pointer_down: bool = false

var combo: int = 0
var last_merge_t: float = 0.0
var danger_timer: float = 0.0

var battle_units: Array[Dictionary] = []
var enemy_units: Array[Dictionary] = []
var player_synergies: Dictionary = {}
var enemy_synergies: Dictionary = {}
var projectiles: Array[Dictionary] = []
var floaters: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var confetti: Array[Dictionary] = []

var shake: float = 0.0
var flash: float = 0.0
var battle_timer: float = 0.0
var post_battle_t: float = 0.0

@onready var arena_canvas: ArenaCanvas = $ArenaCanvas
@onready var jar_bodies: Node2D = $JarBodies
@onready var jar_walls: StaticBody2D = $JarWalls

@onready var score_lbl: Label = $HUD/TopBar/ScorePill/HBox/ScoreVal
@onready var high_lbl: Label = $HUD/TopBar/HighPill/HBox/HighVal
@onready var coins_lbl: Label = $HUD/TopBar/CoinsPill/HBox/CoinsVal
@onready var wave_lbl: Label = $HUD/TopBar/WavePill/HBox/WaveVal
@onready var timer_pill: PanelContainer = $HUD/TopBar/TimerPill
@onready var timer_lbl: Label = $HUD/TopBar/TimerPill/HBox/TimerVal
@onready var guide_btn: Button = $HUD/TopBar/GuideBtn
@onready var meta_btn: Button = $HUD/TopBar/MetaBtn
@onready var settings_btn: Button = $HUD/TopBar/SettingsBtn
@onready var battle_btn: Button = $HUD/TopBar/BattleBtn

@onready var bomb_banner: PanelContainer = $HUD/BombBanner
@onready var bomb_cancel_btn: Button = $HUD/BombBanner/HBox/CancelBtn
@onready var bottom_bar: HBoxContainer = $HUD/BottomBar
@onready var hold_btn: Button = $HUD/BottomBar/HoldBtn
@onready var shake_btn: Button = $HUD/BottomBar/ShakeBtn
@onready var bomb_btn: Button = $HUD/BottomBar/BombBtn
@onready var shop_btn: Button = $HUD/BottomBar/ShopBtn

@onready var guide_modal: Control = $HUD/GuideModal
@onready var guide_chains: VBoxContainer = $HUD/GuideModal/Center/Card/VBox/Chains
@onready var guide_close_btn: Button = $HUD/GuideModal/Center/Card/CloseBtn

@onready var shop_modal: Control = $HUD/ShopModal
@onready var shop_coins_lbl: Label = $HUD/ShopModal/Center/Card/VBox/CoinsInfo
@onready var shop_items_list: VBoxContainer = $HUD/ShopModal/Center/Card/VBox/ItemsList
@onready var shop_buffs_lbl: Label = $HUD/ShopModal/Center/Card/VBox/BuffsInfo
@onready var shop_close_btn: Button = $HUD/ShopModal/Center/Card/CloseBtn

@onready var meta_modal: Control = $HUD/MetaModal
@onready var meta_shards_lbl: Label = $HUD/MetaModal/Center/Card/VBox/ShardsInfo
@onready var meta_list: VBoxContainer = $HUD/MetaModal/Center/Card/VBox/UpgradesList
@onready var meta_close_btn: Button = $HUD/MetaModal/Center/Card/CloseBtn

@onready var settings_modal: Control = $HUD/SettingsModal
@onready var sfx_btn: Button = $HUD/SettingsModal/Center/Card/VBox/SfxBtn
@onready var shake_set_btn: Button = $HUD/SettingsModal/Center/Card/VBox/ShakeBtn
@onready var speed_btn: Button = $HUD/SettingsModal/Center/Card/VBox/SpeedBtn
@onready var stats_lbl: Label = $HUD/SettingsModal/Center/Card/VBox/StatsLbl
@onready var settings_close_btn: Button = $HUD/SettingsModal/Center/Card/CloseBtn

@onready var over_modal: Control = $HUD/OverModal
@onready var over_wave_lbl: Label = $HUD/OverModal/Center/Card/VBox/Stats/WaveStat/Val
@onready var over_high_lbl: Label = $HUD/OverModal/Center/Card/VBox/Stats/HighStat/Val
@onready var over_top_lbl: Label = $HUD/OverModal/Center/Card/VBox/Stats/TopStat/Val
@onready var over_shards_lbl: Label = $HUD/OverModal/Center/Card/VBox/ShardsLbl
@onready var over_upgrades_btn: Button = $HUD/OverModal/Center/Card/VBox/Btns/UpgradesBtn
@onready var play_again_btn: Button = $HUD/OverModal/Center/Card/VBox/Btns/PlayAgainBtn

func _ready() -> void:
	arena_canvas.main_ref = self
	_build_walls()
	_connect_ui()
	coins = GameData.get_starting_coins()
	time_left = GameData.get_phase_time()
	next_spawn = GameData.rand_spawn()
	preview_spawn = GameData.rand_spawn()
	_update_hud()
	_build_guide()

func _connect_ui() -> void:
	guide_btn.pressed.connect(func():
		_build_guide()
		guide_modal.visible = true
	)
	guide_close_btn.pressed.connect(func():
		guide_modal.visible = false
	)
	meta_btn.pressed.connect(func():
		_build_meta()
		meta_modal.visible = true
	)
	meta_close_btn.pressed.connect(func():
		meta_modal.visible = false
	)
	settings_btn.pressed.connect(func():
		_refresh_settings()
		settings_modal.visible = true
	)
	settings_close_btn.pressed.connect(func():
		settings_modal.visible = false
	)
	sfx_btn.pressed.connect(func():
		var m := not bool(GameData.settings.get("muted", false))
		GameData.settings["muted"] = m
		SfxPlayer.muted = m
		GameData.save_persist()
		_refresh_settings()
	)
	shake_set_btn.pressed.connect(func():
		GameData.settings["shake"] = not bool(GameData.settings.get("shake", true))
		GameData.save_persist()
		_refresh_settings()
	)
	speed_btn.pressed.connect(func():
		var spd := 2 if int(GameData.settings.get("battle_speed", 1)) == 1 else 1
		GameData.settings["battle_speed"] = spd
		GameData.save_persist()
		_refresh_settings()
	)
	shop_btn.pressed.connect(func():
		if phase != Phase.JAR:
			return
		_build_shop()
		shop_modal.visible = true
	)
	shop_close_btn.pressed.connect(func():
		shop_modal.visible = false
	)
	hold_btn.pressed.connect(_on_hold_pressed)
	shake_btn.pressed.connect(_on_shake_pressed)
	bomb_btn.pressed.connect(_on_bomb_pressed)
	bomb_cancel_btn.pressed.connect(func():
		_set_bomb_mode(false)
	)
	battle_btn.pressed.connect(func():
		if _count_creatures() >= 3:
			_set_bomb_mode(false)
			start_battle()
	)
	over_upgrades_btn.pressed.connect(func():
		_build_meta()
		meta_modal.visible = true
	)
	play_again_btn.pressed.connect(reset_game)

func _build_walls() -> void:
	for c in jar_walls.get_children():
		c.queue_free()

	var mat := PhysicsMaterial.new()
	mat.friction = 0.4
	mat.bounce = 0.1
	jar_walls.physics_material_override = mat

	var jar := GameData.JAR_RECT
	var wt := GameData.WALL_T
	var l := jar.position.x - wt
	var r := jar.position.x + jar.size.x + wt
	var b := jar.position.y + jar.size.y
	var t := jar.position.y

	_add_wall(Vector2(l - wt * 0.5, (t + b) * 0.5), Vector2(wt, b - t + wt * 2.0))
	_add_wall(Vector2(r + wt * 0.5, (t + b) * 0.5), Vector2(wt, b - t + wt * 2.0))
	_add_wall(Vector2((l + r) * 0.5, b + wt * 0.5), Vector2(r - l + wt * 2.0, wt))

func _add_wall(pos: Vector2, sz: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = sz
	cs.shape = rect
	cs.position = pos
	jar_walls.add_child(cs)

func _any_modal_open() -> bool:
	return guide_modal.visible or shop_modal.visible or meta_modal.visible or settings_modal.visible or over_modal.visible

func _unhandled_input(event: InputEvent) -> void:
	if phase != Phase.JAR:
		return
	if _any_modal_open():
		return

	if bomb_mode:
		if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
			_try_bomb_at(event.position)
		return

	if event is InputEventMouseMotion:
		_update_spawn_x(event.position.x)
	elif event is InputEventScreenDrag:
		_update_spawn_x(event.position.x)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_update_spawn_x(event.position.x)
			pointer_down = true
		elif pointer_down:
			pointer_down = false
			drop_creature()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_update_spawn_x(event.position.x)
			pointer_down = true
		elif pointer_down:
			pointer_down = false
			drop_creature()

func _update_spawn_x(px: float) -> void:
	var jar := GameData.JAR_RECT
	spawn_x = clampf(px, jar.position.x + 30.0, jar.position.x + jar.size.x - 30.0)

func drop_creature() -> void:
	if next_spawn.is_empty():
		return
	var el: String = next_spawn["el"]
	var tier: int = int(next_spawn["tier"])
	var stats := GameData.creature_stats(tier)
	var r: float = float(stats["r"])
	var jar := GameData.JAR_RECT
	var dx := clampf(spawn_x, jar.position.x + r + GameData.WALL_T, jar.position.x + jar.size.x - r - GameData.WALL_T)

	var body := _spawn_creature_body(el, tier, Vector2(dx, GameData.SPAWN_Y))
	next_spawn = preview_spawn
	preview_spawn = GameData.rand_spawn()
	hold_used_this_drop = false
	SfxPlayer.sfx_pop()
	_burst(dx, GameData.SPAWN_Y, GameData.ELEMENTS[body.el]["color"], 8)
	_update_hud()

func _spawn_creature_body(el: String, tier: int, pos: Vector2) -> CreatureBody:
	var body := CreatureBody.new()
	body.setup(el, tier, pos)
	body.merged_collision.connect(_on_creature_merged_collision)
	jar_bodies.add_child(body)
	return body

func _count_creatures() -> int:
	var cnt := 0
	for c in jar_bodies.get_children():
		if c is CreatureBody and not c.merging:
			cnt += 1
	return cnt

func _add_shake(amount: float) -> void:
	if bool(GameData.settings.get("shake", true)):
		shake = maxf(shake, amount)

func _set_bomb_mode(enabled: bool) -> void:
	bomb_mode = enabled
	bomb_banner.visible = enabled
	pointer_down = false

func _try_bomb_at(pos: Vector2) -> void:
	var best: CreatureBody = null
	var best_d := 1e9
	for c in jar_bodies.get_children():
		if c is CreatureBody and not c.merging:
			var d := c.position.distance_to(pos)
			if d <= c.radius + 16.0 and d < best_d:
				best_d = d
				best = c
	if best == null:
		return
	if coins < GameData.COST_BOMB:
		_set_bomb_mode(false)
		return
	coins -= GameData.COST_BOMB
	var bpos := best.position
	var bcol: Color = GameData.ELEMENTS[best.el]["glow"]
	best.merging = true
	best.queue_free()
	SfxPlayer.sfx_hit()
	_add_shake(8.0)
	_burst(bpos.x, bpos.y, bcol, 24)
	_floater(bpos.x, bpos.y - 20.0, "POPPED!", Color("#ffab91"), 20)
	_set_bomb_mode(false)
	_update_hud()

func _on_hold_pressed() -> void:
	if phase != Phase.JAR or hold_used_this_drop or next_spawn.is_empty():
		return
	if held_spawn.is_empty():
		held_spawn = next_spawn.duplicate()
		next_spawn = preview_spawn
		preview_spawn = GameData.rand_spawn()
	else:
		var tmp := next_spawn.duplicate()
		next_spawn = held_spawn.duplicate()
		held_spawn = tmp
	hold_used_this_drop = true
	SfxPlayer.sfx_pop()
	_update_hud()

func _on_shake_pressed() -> void:
	if phase != Phase.JAR or coins < GameData.COST_SHAKE or _count_creatures() == 0:
		return
	coins -= GameData.COST_SHAKE
	for c in jar_bodies.get_children():
		if c is CreatureBody and not c.merging:
			c.apply_central_impulse(Vector2((randf() - 0.5) * 260.0, -220.0 - randf() * 140.0))
	SfxPlayer.sfx_pop()
	_add_shake(10.0)
	_floater(GameData.WORLD_W * 0.5, 260.0, "SHAKE!", Color("#ffd54a"), 22)
	_update_hud()

func _on_bomb_pressed() -> void:
	if phase != Phase.JAR or coins < GameData.COST_BOMB or _count_creatures() == 0:
		return
	_set_bomb_mode(not bomb_mode)

func _on_creature_merged_collision(a: CreatureBody, b: CreatureBody) -> void:
	if phase != Phase.JAR:
		return
	if not is_instance_valid(a) or not is_instance_valid(b):
		return
	if a.merging or b.merging:
		return

	if a.el != b.el or a.tier != b.tier:
		# MYTHIC BURST: two tier-5 (index 4) creatures collide
		if a.tier == 4 and b.tier == 4:
			a.merging = true
			b.merging = true
			var mid := (a.position + b.position) * 0.5
			score += 2000
			coins += 100
			GameData.record_merge(true)
			SfxPlayer.sfx_mythic()
			_add_shake(14.0)
			flash = 0.6
			_floater(mid.x, mid.y - 40.0, "MYTHIC BURST! +2000", Color("#ffd54a"), 30)
			_burst(mid.x, mid.y, Color("#ffd54a"), 40)
			_update_hud()
			get_tree().create_timer(0.06).timeout.connect(func():
				if is_instance_valid(a):
					a.queue_free()
				if is_instance_valid(b):
					b.queue_free()
			)
		return

	if a.tier >= 4:
		return

	a.merging = true
	b.merging = true
	var now := Time.get_ticks_msec() / 1000.0
	combo = (combo + 1) if (now - last_merge_t < 1.2) else 1
	last_merge_t = now

	var mid := (a.position + b.position) * 0.5
	var nt := a.tier + 1
	var stats := GameData.creature_stats(nt)
	var pts := int(stats["score"]) * (1 + int(combo / 3))
	score += pts
	coins += nt
	GameData.mark_discovered(a.el, nt)
	GameData.record_merge(false)
	SfxPlayer.sfx_chime(mini(combo, 7))
	var combo_txt := ("  x%d" % combo) if combo > 2 else ""
	_floater(mid.x, mid.y - float(stats["r"]), "+%d%s" % [pts, combo_txt], GameData.ELEMENTS[a.el]["light"], 16 + nt * 2)
	_burst(mid.x, mid.y, GameData.ELEMENTS[a.el]["glow"], 10 + nt * 6)
	if nt == 4:
		_add_shake(8.0)
		_floater(mid.x, mid.y - float(stats["r"]) - 30.0, "MAX EVOLUTION!", Color("#ffd54a"), 22)

	var el := a.el
	a.queue_free()
	b.queue_free()

	var nb := _spawn_creature_body(el, nt, mid)
	nb.linear_velocity = Vector2((randf() - 0.5) * 180.0, -120.0)
	_update_hud()

# ---------- Phase B: Auto-Battle ----------
func start_battle() -> void:
	if phase != Phase.JAR:
		return
	_set_bomb_mode(false)
	shop_modal.visible = false
	phase = Phase.TRANSITION

	var bodies: Array[CreatureBody] = []
	for c in jar_bodies.get_children():
		if c is CreatureBody and not c.merging:
			bodies.append(c)

	if bodies.is_empty():
		phase = Phase.JAR
		return

	bodies.sort_custom(func(x: CreatureBody, y: CreatureBody) -> bool:
		if x.tier != y.tier:
			return x.tier > y.tier
		return x.born_time < y.born_time
	)

	var picked := bodies.slice(0, mini(8, bodies.size()))
	for b in picked:
		battle_units.append(_make_unit(b.el, b.tier, "player", 130.0 + randf() * 60.0, 290.0 + randf() * 310.0))
		b.queue_free()

	# Freeze & hide remaining stragglers in jar for next round
	for i in range(picked.size(), bodies.size()):
		bodies[i].freeze = true
		bodies[i].visible = false

	_build_enemies()
	player_synergies = GameData.compute_synergies(battle_units)
	enemy_synergies = GameData.compute_synergies(enemy_units)
	_apply_synergies_and_buffs(battle_units, player_synergies, true)
	_apply_synergies_and_buffs(enemy_units, enemy_synergies, false)

	wave_atk_buff = 0.0
	wave_hp_buff = 0.0
	phase = Phase.BATTLE
	battle_timer = 0.0
	_update_hud()
	if wave % 5 == 0:
		_floater(GameData.WORLD_W * 0.5, 200.0, "👑 BOSS WAVE! 👑", Color("#ff5252"), 32)
	else:
		_floater(GameData.WORLD_W * 0.5, 200.0, "⚔️ BATTLE! ⚔️", Color("#ffd54a"), 34)
	SfxPlayer.sfx_chime(5)

func _apply_synergies_and_buffs(units: Array[Dictionary], syn: Dictionary, is_player: bool) -> void:
	var tiers: Dictionary = syn.get("tiers", {})
	var fire_t := int(tiers.get("fire", 0))
	var water_t := int(tiers.get("water", 0))
	var leaf_t := int(tiers.get("leaf", 0))
	var spark_t := int(tiers.get("spark", 0))

	var atk_mul := 1.0 + (0.35 if fire_t == 2 else (0.15 if fire_t == 1 else 0.0))
	var hp_mul := 1.0 + (0.35 if water_t == 2 else (0.15 if water_t == 1 else 0.0))
	var shield_pct := 0.30 if water_t == 2 else (0.15 if water_t == 1 else 0.0)
	var regen_pct := 0.05 if leaf_t == 2 else (0.02 if leaf_t == 1 else 0.0)
	var spd_mul := 1.0 + (0.35 if spark_t == 2 else (0.15 if spark_t == 1 else 0.0))
	var chain_pct := 0.45 if spark_t == 2 else (0.25 if spark_t == 1 else 0.0)

	if is_player:
		atk_mul *= GameData.get_meta_atk_mul() + wave_atk_buff
		hp_mul *= GameData.get_meta_hp_mul() + wave_hp_buff

	for u in units:
		u["max_hp"] = float(u["max_hp"]) * hp_mul
		u["hp"] = float(u["max_hp"])
		u["atk"] = float(u["atk"]) * atk_mul
		u["shield"] = float(u["max_hp"]) * shield_pct
		u["regen_pct"] = regen_pct
		u["spd_mul"] = spd_mul
		u["chain_pct"] = chain_pct

func _make_unit(el: String, tier: int, side: String, x: float, y: float, is_boss: bool = false) -> Dictionary:
	var st := GameData.creature_stats(tier)
	var mul := (1.0 + float(wave - 1) * 0.15) if side == "enemy" else 1.0
	var hp_val := float(st["hp"]) * mul * (2.5 if is_boss else 1.0)
	var atk_val := float(st["atk"]) * mul * (1.4 if is_boss else 1.0)
	var r_val := 64.0 if is_boss else float(st["r"]) * 0.9
	return {
		"el": el,
		"tier": tier,
		"side": side,
		"is_boss": is_boss,
		"boss_name": str(GameData.BOSS_NAMES.get(el, "Boss")) if is_boss else "",
		"aoe_cool": 3.5 if is_boss else 0.0,
		"x": x,
		"y": y,
		"hx": x,
		"hy": y,
		"hp": hp_val,
		"max_hp": hp_val,
		"shield": 0.0,
		"atk": atk_val,
		"r": r_val,
		"cool": randf() * 0.8,
		"spd_mul": 1.0,
		"regen_pct": 0.0,
		"chain_pct": 0.0,
		"state": "idle",
		"t": 0.0,
		"lunge_x": 0.0,
		"lunge_y": 0.0,
		"target": {},
		"flash_t": 0.0,
		"dead": false,
		"hit_done": false,
		"bob": randf() * 7.0,
	}

func _build_enemies() -> void:
	enemy_units.clear()
	if wave % 5 == 0:
		var boss_el := GameData.ELEMENT_KEYS[randi() % GameData.ELEMENT_KEYS.size()]
		enemy_units.append(_make_unit(boss_el, 4, "enemy", 370.0, 430.0, true))
		var minions := mini(3, 1 + int(wave / 5))
		for _i in range(minions):
			var mt := mini(3, 1 + int(wave / 4))
			var mel := GameData.ELEMENT_KEYS[randi() % GameData.ELEMENT_KEYS.size()]
			enemy_units.append(_make_unit(mel, mt, "enemy", 330.0 + randf() * 70.0, 280.0 + randf() * 300.0))
	else:
		var count := mini(3 + wave, 8)
		for _i in range(count):
			var max_tier := mini(4, 1 + int(wave / 2) + (1 if randf() < 0.3 else 0))
			var tier := randi() % (max_tier + 1)
			var el := GameData.ELEMENT_KEYS[randi() % GameData.ELEMENT_KEYS.size()]
			enemy_units.append(_make_unit(el, tier, "enemy", 350.0 + randf() * 60.0, 280.0 + randf() * 300.0))

func _process(delta: float) -> void:
	var dt := minf(0.05, delta)
	if shake > 0.0:
		shake = maxf(0.0, shake - dt * 30.0)
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 2.0)

	# Particles
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["life"] -= dt
		p["x"] += p["vx"] * dt
		p["y"] += p["vy"] * dt
		p["vy"] += 500.0 * dt
		if p["life"] <= 0.0:
			particles.remove_at(i)

	for i in range(floaters.size() - 1, -1, -1):
		var f: Dictionary = floaters[i]
		f["life"] -= dt
		f["y"] += f["vy"] * dt
		if f["life"] <= 0.0:
			floaters.remove_at(i)

	for i in range(confetti.size() - 1, -1, -1):
		var c_item: Dictionary = confetti[i]
		c_item["x"] += c_item["vx"] * dt
		c_item["y"] += c_item["vy"] * dt
		c_item["rot"] += c_item["vr"] * dt
		c_item["vy"] += 40.0 * dt
		if c_item["y"] > GameData.WORLD_H + 20.0:
			confetti.remove_at(i)

	if phase == Phase.JAR:
		if not _any_modal_open():
			time_left -= dt
		timer_lbl.text = str(maxi(0, int(ceil(time_left))))
		var low := time_left < 10.0
		timer_lbl.add_theme_color_override("font_color", Color("#ff5252") if low else Color("#ffd54a"))
		if time_left <= 0.0:
			start_battle()
			return

		# Danger line check: settled creature above DANGER_Y for 3s
		var now := Time.get_ticks_msec() / 1000.0
		var danger := false
		for c in jar_bodies.get_children():
			if c is CreatureBody and not c.merging:
				if c.position.y < GameData.DANGER_Y and c.linear_velocity.length() < 36.0 and (now - c.born_time) > 0.8:
					danger = true
					break
		if danger:
			danger_timer += dt
			if danger_timer >= 3.0:
				start_battle()
				return
		else:
			danger_timer = 0.0

	elif phase == Phase.BATTLE:
		var spd := float(int(GameData.settings.get("battle_speed", 1)))
		_update_battle(dt * spd)

	elif phase == Phase.TRANSITION:
		post_battle_t += dt
		if post_battle_t > 2.4 and enemy_units.is_empty():
			wave += 1
			time_left = GameData.get_phase_time()
			for c in jar_bodies.get_children():
				if c is CreatureBody:
					if c.position.y < GameData.DANGER_Y:
						c.queue_free()
					else:
						c.freeze = false
						c.visible = true
			battle_units.clear()
			enemy_units.clear()
			player_synergies.clear()
			enemy_synergies.clear()
			projectiles.clear()
			phase = Phase.JAR
			_update_hud()

func _update_battle(dt: float) -> void:
	battle_timer += dt
	var all: Array[Dictionary] = []
	for u in battle_units:
		if not u["dead"]:
			all.append(u)
	for u in enemy_units:
		if not u["dead"]:
			all.append(u)

	for u in all:
		u["bob"] += dt * 3.0
		if u["flash_t"] > 0.0:
			u["flash_t"] -= dt
		if float(u.get("regen_pct", 0.0)) > 0.0 and float(u["hp"]) < float(u["max_hp"]):
			u["hp"] = minf(float(u["max_hp"]), float(u["hp"]) + float(u["max_hp"]) * float(u["regen_pct"]) * dt)

		var foes_src := enemy_units if u["side"] == "player" else battle_units
		var foes: Array[Dictionary] = []
		for f in foes_src:
			if not f["dead"]:
				foes.append(f)
		if foes.is_empty():
			continue

		# Boss AoE nova
		if bool(u.get("is_boss", false)):
			u["aoe_cool"] = float(u["aoe_cool"]) - dt
			if float(u["aoe_cool"]) <= 0.0:
				u["aoe_cool"] = 4.0
				_floater(float(u["x"]), float(u["y"]) - float(u["r"]) - 28.0, "💥 NOVA!", Color("#ff5252"), 24)
				_burst(float(u["x"]), float(u["y"]), GameData.ELEMENTS[u["el"]]["glow"], 24)
				_add_shake(7.0)
				for f in foes:
					_deal_damage_raw(float(u["atk"]) * 0.35, u["el"], f, false)

		var nearest: Dictionary = foes[0]
		var best_d2 := _dist2(u, nearest)
		for i in range(1, foes.size()):
			var d2 := _dist2(u, foes[i])
			if d2 < best_d2:
				best_d2 = d2
				nearest = foes[i]
		u["target"] = nearest
		u["cool"] -= dt * float(u.get("spd_mul", 1.0))

		if u["state"] == "idle":
			var d := maxf(1.0, sqrt(best_d2))
			var want := 190.0 if int(u["tier"]) >= 3 else 60.0
			var ux := (float(nearest["x"]) - float(u["x"])) / d
			var uy := (float(nearest["y"]) - float(u["y"])) / d
			var sp := 26.0 if int(u["tier"]) >= 3 else 40.0
			var dir_mul := 1.0 if d > want else -0.4
			u["hx"] = clampf(float(u["hx"]) + ux * sp * dt * dir_mul, 50.0, GameData.WORLD_W - 50.0)
			u["hy"] = clampf(float(u["hy"]) + uy * sp * dt * dir_mul, 220.0, GameData.JAR_RECT.position.y + GameData.JAR_RECT.size.y - 40.0)
			var lerp_t := minf(1.0, dt * 4.0)
			u["x"] = lerpf(float(u["x"]), float(u["hx"]), lerp_t)
			u["y"] = lerpf(float(u["y"]), float(u["hy"]), lerp_t)
			u["lunge_x"] = 0.0
			u["lunge_y"] = 0.0
			if u["cool"] <= 0.0:
				u["state"] = "windup"
				u["t"] = 0.0

		elif u["state"] == "windup":
			u["t"] += dt
			if u["t"] > 0.25:
				u["state"] = "strike"
				u["t"] = 0.0
				var d := maxf(1.0, sqrt(_dist2(u, nearest)))
				var ranged := int(u["tier"]) >= 3 and d > 110.0
				if ranged:
					var dmg_info := _calc_dmg(u, nearest)
					projectiles.append({
						"x": float(u["x"]),
						"y": float(u["y"]) - 10.0,
						"tx": float(nearest["x"]),
						"ty": float(nearest["y"]) - 10.0,
						"spd": 420.0 + float(u["tier"]) * 30.0,
						"dmg": dmg_info["dmg"],
						"sup": dmg_info["sup"],
						"chain_pct": float(u.get("chain_pct", 0.0)),
						"el": u["el"],
						"side": u["side"],
						"life": 3.0,
					})
					if u["el"] == "spark":
						SfxPlayer.sfx_zap()
				else:
					var l := minf(d - 10.0, 70.0 + float(u["tier"]) * 8.0)
					u["lunge_x"] = (float(nearest["x"]) - float(u["x"])) / d * l
					u["lunge_y"] = (float(nearest["y"]) - float(u["y"])) / d * l

		elif u["state"] == "strike":
			u["t"] += dt
			if not u["hit_done"] and u["t"] >= 0.12:
				u["hit_done"] = true
				var d := maxf(1.0, sqrt(_dist2(u, nearest)))
				var ranged := int(u["tier"]) >= 3 and d > 110.0
				if not ranged and not nearest["dead"]:
					_deal_damage(u, nearest)
			if u["t"] > 0.22:
				u["state"] = "recover"
				u["t"] = 0.0
				u["hit_done"] = false

		else: # recover
			u["t"] += dt
			u["lunge_x"] *= 0.85
			u["lunge_y"] *= 0.85
			if u["t"] > 0.5:
				u["state"] = "idle"
				u["cool"] = 0.9 + randf() * 0.6 - float(u["tier"]) * 0.05

	# Projectiles
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		p["life"] -= dt
		var dx := float(p["tx"]) - float(p["x"])
		var dy := float(p["ty"]) - float(p["y"])
		var d := maxf(1.0, sqrt(dx * dx + dy * dy))
		p["x"] += dx / d * float(p["spd"]) * dt
		p["y"] += dy / d * float(p["spd"]) * dt
		var hit := false
		var foes_src := enemy_units if p["side"] == "player" else battle_units
		for f in foes_src:
			if not f["dead"] and Vector2(float(f["x"]) - float(p["x"]), float(f["y"]) - float(p["y"])).length() < float(f["r"]) + 8.0:
				_deal_damage_raw(float(p["dmg"]), p["el"], f, bool(p["sup"]))
				if float(p.get("chain_pct", 0.0)) > 0.0:
					_trigger_chain_zap(p["side"], f, float(p["dmg"]) * float(p["chain_pct"]))
				hit = true
				break
		if hit or p["life"] <= 0.0:
			projectiles.remove_at(i)

	# Deaths
	for u in all:
		if not u["dead"] and float(u["hp"]) <= 0.0:
			u["dead"] = true
			_burst(float(u["x"]), float(u["y"]), GameData.ELEMENTS[u["el"]]["glow"], 20)
			_add_shake(6.0)

	battle_units = battle_units.filter(func(u): return not u["dead"])
	enemy_units = enemy_units.filter(func(u): return not u["dead"])

	if enemy_units.is_empty() and not battle_units.is_empty():
		_victory()
	elif battle_units.is_empty():
		_defeat()

func _dist2(a: Dictionary, b: Dictionary) -> float:
	var dx := float(a["x"]) - float(b["x"])
	var dy := float(a["y"]) - float(b["y"])
	return dx * dx + dy * dy

func _calc_dmg(u: Dictionary, t: Dictionary) -> Dictionary:
	var sup := GameData.is_super(u["el"], t["el"])
	var dmg := float(u["atk"]) * (0.9 + randf() * 0.2) * (1.5 if sup else 1.0)
	return {"dmg": dmg, "sup": sup}

func _deal_damage(u: Dictionary, t: Dictionary) -> void:
	var info := _calc_dmg(u, t)
	_deal_damage_raw(float(info["dmg"]), u["el"], t, bool(info["sup"]))
	if float(u.get("chain_pct", 0.0)) > 0.0:
		_trigger_chain_zap(u["side"], t, float(info["dmg"]) * float(u["chain_pct"]))

func _trigger_chain_zap(attacker_side: String, primary_target: Dictionary, splash_dmg: float) -> void:
	var foes_src := enemy_units if attacker_side == "player" else battle_units
	for f in foes_src:
		if not f["dead"] and f != primary_target:
			_deal_damage_raw(splash_dmg, "spark", f, false)
			_floater(float(f["x"]), float(f["y"]) - float(f["r"]) - 28.0, "⚡ ZAP!", Color("#ffe082"), 15)
			break

func _deal_damage_raw(dmg: float, el: String, t: Dictionary, sup: bool) -> void:
	var rem := dmg
	var sh := float(t.get("shield", 0.0))
	if sh > 0.0:
		var absorbed := minf(sh, rem)
		t["shield"] = sh - absorbed
		rem -= absorbed
	t["hp"] = float(t["hp"]) - rem
	t["flash_t"] = 0.15
	var txt := "%d%s" % [int(round(dmg)), " SUPER!" if sup else ""]
	_floater(float(t["x"]) + randf_range(-10.0, 10.0), float(t["y"]) - float(t["r"]) - 14.0, txt, Color("#ffd54a") if sup else Color.WHITE, 20 if sup else 15)
	if sup:
		_floater(float(t["x"]), float(t["y"]) - float(t["r"]) - 36.0, "SUPER!", Color("#ff5252"), 24)
	_burst(float(t["x"]), float(t["y"]), GameData.ELEMENTS[el]["glow"], 5)
	_add_shake(3.0)
	SfxPlayer.sfx_hit()
	if el == "spark":
		SfxPlayer.sfx_zap()

func _victory() -> void:
	phase = Phase.TRANSITION
	post_battle_t = 0.0
	var is_boss_wave := (wave % 5 == 0)
	var bonus := (200 + wave * 100) * (2 if is_boss_wave else 1)
	var coin_reward := (50 + wave * 10) * (2 if is_boss_wave else 1)
	score += bonus
	coins += coin_reward
	GameData.update_high_score(score)
	_update_hud()
	SfxPlayer.sfx_win()

	var cols := [Color("#ff5252"), Color("#ffd54a"), Color("#69f0ae"), Color("#40c4ff"), Color("#e040fb")]
	for i in range(80):
		confetti.append({
			"x": randf() * GameData.WORLD_W,
			"y": -20.0 - randf() * 100.0,
			"vx": (randf() - 0.5) * 60.0,
			"vy": 60.0 + randf() * 120.0,
			"rot": randf() * 7.0,
			"vr": (randf() - 0.5) * 8.0,
			"c": cols[i % 5],
			"s": 4.0 + randf() * 6.0,
		})
	var vtxt := "👑 BOSS CLEARED! +%d" % bonus if is_boss_wave else "VICTORY! +%d" % bonus
	_floater(GameData.WORLD_W * 0.5, 300.0, vtxt, Color("#ffd54a"), 30)

func _defeat() -> void:
	phase = Phase.OVER
	_set_bomb_mode(false)
	var earned := GameData.record_run_end(wave, score)
	SfxPlayer.sfx_lose()
	var top_tier := 0
	for u in battle_units + enemy_units:
		top_tier = maxi(top_tier, int(u["tier"]))
	over_wave_lbl.text = str(wave)
	over_high_lbl.text = str(GameData.high_score)
	over_top_lbl.text = "T%d" % (top_tier + 1)
	over_shards_lbl.text = "✨ Earned +%d Star Shards (Total: %d)" % [earned, GameData.star_shards]
	over_modal.visible = true
	_update_hud()

func reset_game() -> void:
	for c in jar_bodies.get_children():
		c.queue_free()
	score = 0
	coins = GameData.get_starting_coins()
	wave = 1
	time_left = GameData.get_phase_time()
	combo = 0
	danger_timer = 0.0
	held_spawn.clear()
	hold_used_this_drop = false
	wave_atk_buff = 0.0
	wave_hp_buff = 0.0
	_set_bomb_mode(false)
	battle_units.clear()
	enemy_units.clear()
	player_synergies.clear()
	enemy_synergies.clear()
	projectiles.clear()
	floaters.clear()
	particles.clear()
	confetti.clear()
	next_spawn = GameData.rand_spawn()
	preview_spawn = GameData.rand_spawn()
	over_modal.visible = false
	shop_modal.visible = false
	meta_modal.visible = false
	phase = Phase.JAR
	_update_hud()

func _burst(x: float, y: float, col: Color, n: int) -> void:
	for _i in range(n):
		particles.append({
			"x": x,
			"y": y,
			"vx": (randf() - 0.5) * 220.0,
			"vy": (randf() - 0.5) * 220.0 - 60.0,
			"life": 0.5 + randf() * 0.4,
			"c": col,
			"s": 2.0 + randf() * 4.0,
		})

func _floater(x: float, y: float, txt: String, col: Color, sz: int) -> void:
	floaters.append({
		"x": x,
		"y": y,
		"txt": txt,
		"color": col,
		"size": sz,
		"life": 1.4,
		"vy": -55.0,
	})

func _update_hud() -> void:
	score_lbl.text = str(score)
	high_lbl.text = str(GameData.high_score)
	coins_lbl.text = str(coins)
	wave_lbl.text = str(wave)

	var in_jar := (phase == Phase.JAR)
	var cnt := _count_creatures()
	battle_btn.disabled = not in_jar or cnt < 3
	bottom_bar.visible = in_jar

	if held_spawn.is_empty():
		hold_btn.text = "🔄 Hold"
	else:
		var hel: String = str(GameData.ELEMENTS[held_spawn["el"]]["emoji"])
		hold_btn.text = "🔄 %sT%d" % [hel, int(held_spawn["tier"]) + 1]
	hold_btn.disabled = not in_jar or hold_used_this_drop
	shake_btn.disabled = not in_jar or coins < GameData.COST_SHAKE or cnt == 0
	bomb_btn.disabled = not in_jar or coins < GameData.COST_BOMB or cnt == 0
	shop_btn.disabled = not in_jar

	if shop_modal.visible:
		_build_shop()

func _build_shop() -> void:
	shop_coins_lbl.text = "🪙 %d Coins" % coins
	for c in shop_items_list.get_children():
		c.queue_free()

	var items: Array[Dictionary] = [
		{"name": "🎲 Reroll Next", "desc": "Replace next drop with a random creature", "cost": GameData.COST_REROLL, "id": "reroll", "ok": true},
		{"name": "⬆ Upgrade Next", "desc": "Evolve next drop by +1 tier", "cost": GameData.COST_UPGRADE_NEXT, "id": "upgrade_next", "ok": not next_spawn.is_empty() and int(next_spawn["tier"]) < 4},
		{"name": "🌋 Shake Jar", "desc": "Jostle jar to trigger stuck merges", "cost": GameData.COST_SHAKE, "id": "shake", "ok": _count_creatures() > 0},
		{"name": "💣 Bomb Creature", "desc": "Tap any creature in the jar to pop it", "cost": GameData.COST_BOMB, "id": "bomb", "ok": _count_creatures() > 0},
		{"name": "⚔ +20% Squad ATK", "desc": "Buffs your team for the next battle", "cost": GameData.COST_BUFF_ATK, "id": "atk", "ok": true},
		{"name": "🛡 +25% Squad HP", "desc": "Buffs your team for the next battle", "cost": GameData.COST_BUFF_HP, "id": "hp", "ok": true},
		{"name": "⏱ +15s Jar Timer", "desc": "Add 15 seconds to current jar phase", "cost": GameData.COST_EXTRA_TIME, "id": "time", "ok": true},
	]

	for item in items:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var vbox := VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := Label.new()
		title.text = str(item["name"])
		title.add_theme_font_size_override("font_size", 13)
		vbox.add_child(title)
		var desc := Label.new()
		desc.text = str(item["desc"])
		desc.add_theme_font_size_override("font_size", 10)
		desc.add_theme_color_override("font_color", Color("#b9a8e0"))
		vbox.add_child(desc)
		row.add_child(vbox)

		var btn := Button.new()
		var cost := int(item["cost"])
		btn.text = "%d🪙" % cost
		btn.custom_minimum_size = Vector2(72, 34)
		btn.disabled = coins < cost or not bool(item["ok"])
		var item_id := str(item["id"])
		btn.pressed.connect(func(): _buy_shop_item(item_id))
		row.add_child(btn)
		shop_items_list.add_child(row)

	var buffs: Array[String] = []
	if wave_atk_buff > 0.0:
		buffs.append("+%d%% ATK" % int(round(wave_atk_buff * 100.0)))
	if wave_hp_buff > 0.0:
		buffs.append("+%d%% HP" % int(round(wave_hp_buff * 100.0)))
	shop_buffs_lbl.text = "Active Wave Buffs: " + (", ".join(buffs) if not buffs.is_empty() else "None")

func _buy_shop_item(item_id: String) -> void:
	match item_id:
		"reroll":
			if coins >= GameData.COST_REROLL:
				coins -= GameData.COST_REROLL
				next_spawn = GameData.rand_spawn()
				SfxPlayer.sfx_pop()
		"upgrade_next":
			if coins >= GameData.COST_UPGRADE_NEXT and not next_spawn.is_empty() and int(next_spawn["tier"]) < 4:
				coins -= GameData.COST_UPGRADE_NEXT
				next_spawn["tier"] = int(next_spawn["tier"]) + 1
				GameData.mark_discovered(next_spawn["el"], int(next_spawn["tier"]))
				SfxPlayer.sfx_chime(3)
		"shake":
			shop_modal.visible = false
			_on_shake_pressed()
			return
		"bomb":
			if coins >= GameData.COST_BOMB and _count_creatures() > 0:
				shop_modal.visible = false
				_set_bomb_mode(true)
				return
		"atk":
			if coins >= GameData.COST_BUFF_ATK:
				coins -= GameData.COST_BUFF_ATK
				wave_atk_buff += 0.20
				SfxPlayer.sfx_chime(2)
		"hp":
			if coins >= GameData.COST_BUFF_HP:
				coins -= GameData.COST_BUFF_HP
				wave_hp_buff += 0.25
				SfxPlayer.sfx_chime(2)
		"time":
			if coins >= GameData.COST_EXTRA_TIME:
				coins -= GameData.COST_EXTRA_TIME
				time_left += 15.0
				SfxPlayer.sfx_chime(1)
	_update_hud()

func _build_meta() -> void:
	meta_shards_lbl.text = "✨ %d Star Shards" % GameData.star_shards
	for c in meta_list.get_children():
		c.queue_free()

	for def in GameData.META_DEFS:
		var key := str(def["key"])
		var lvl := GameData.get_meta_level(key)
		var max_lvl := int(def["max"])
		var cost := GameData.get_meta_cost(def)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var vbox := VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := Label.new()
		title.text = "%s (Lv %d/%d)" % [str(def["name"]), lvl, max_lvl]
		title.add_theme_font_size_override("font_size", 13)
		vbox.add_child(title)
		var desc := Label.new()
		desc.text = str(def["desc"])
		desc.add_theme_font_size_override("font_size", 10)
		desc.add_theme_color_override("font_color", Color("#b9a8e0"))
		vbox.add_child(desc)
		row.add_child(vbox)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(78, 34)
		if lvl >= max_lvl:
			btn.text = "MAX"
			btn.disabled = true
		else:
			btn.text = "%d✨" % cost
			btn.disabled = GameData.star_shards < cost
			btn.pressed.connect(func():
				if GameData.buy_meta_upgrade(key):
					SfxPlayer.sfx_chime(4)
					_build_meta()
			)
		row.add_child(btn)
		meta_list.add_child(row)

func _refresh_settings() -> void:
	var muted := bool(GameData.settings.get("muted", false))
	var shk := bool(GameData.settings.get("shake", true))
	var spd := int(GameData.settings.get("battle_speed", 1))
	sfx_btn.text = "🔇 Sound Effects: OFF" if muted else "🔊 Sound Effects: ON"
	shake_set_btn.text = "📳 Screen Shake: ON" if shk else "📳 Screen Shake: OFF"
	speed_btn.text = "⏩ Battle Speed: %dx" % spd
	stats_lbl.text = "Runs: %d  |  Best Wave: %d\nTotal Merges: %d  |  Mythic Bursts: %d" % [
		int(GameData.stats.get("runs", 0)),
		int(GameData.stats.get("best_wave", 1)),
		int(GameData.stats.get("total_merges", 0)),
		int(GameData.stats.get("mythic_bursts", 0)),
	]

func _build_guide() -> void:
	for c in guide_chains.get_children():
		c.queue_free()

	for ch in GameData.CHAINS:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		var tiers: Array = ch["tiers"]
		var el: String = ch["el"]
		for tier in range(tiers.size()):
			var known := GameData.is_discovered(el, tier)
			var cell := VBoxContainer.new()
			cell.custom_minimum_size = Vector2(72, 92)
			cell.alignment = BoxContainer.ALIGNMENT_CENTER

			var preview := CreaturePreviewControl.new()
			preview.custom_minimum_size = Vector2(56, 56)
			preview.configure(el, tier, not known)
			cell.add_child(preview)

			var nm := Label.new()
			nm.text = str(tiers[tier]) if known else "?"
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nm.add_theme_font_size_override("font_size", 10)
			nm.add_theme_color_override("font_color", Color("#cccccc"))
			cell.add_child(nm)

			var tr := Label.new()
			tr.text = "T%d" % (tier + 1)
			tr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tr.add_theme_font_size_override("font_size", 10)
			tr.add_theme_color_override("font_color", Color("#ffd54a"))
			cell.add_child(tr)

			row.add_child(cell)
		guide_chains.add_child(row)
