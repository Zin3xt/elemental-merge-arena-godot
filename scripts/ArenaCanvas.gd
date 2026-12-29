class_name ArenaCanvas
extends Node2D

var main_ref: Node = null

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if main_ref == null:
		return
	var t := Time.get_ticks_msec() / 1000.0

	# Shake offset
	var shake_offset := Vector2.ZERO
	if main_ref.shake > 0.0:
		shake_offset = Vector2((randf() - 0.5) * main_ref.shake, (randf() - 0.5) * main_ref.shake)
	draw_set_transform(shake_offset, 0.0, Vector2.ONE)

	# Arena vertical gradient background
	var bg_pts := PackedVector2Array([
		Vector2(0, 0),
		Vector2(GameData.WORLD_W, 0),
		Vector2(GameData.WORLD_W, GameData.WORLD_H),
		Vector2(0, GameData.WORLD_H),
	])
	var bg_cols := PackedColorArray([
		Color("#241543"),
		Color("#241543"),
		Color("#120a26"),
		Color("#120a26"),
	])
	draw_polygon(bg_pts, bg_cols)

	# Twinkling background stars
	var star_col := Color(1, 1, 1, 0.06)
	for i in range(40):
		var sx := fmod(float(i * 97), GameData.WORLD_W)
		var sy := fmod(float(i * 57) + sin(t + float(i)) * 8.0, GameData.WORLD_H * 0.9)
		draw_rect(Rect2(sx, sy, 2.0, 2.0), star_col)

	if main_ref.phase == main_ref.Phase.BATTLE or main_ref.phase == main_ref.Phase.TRANSITION:
		_draw_battle_field(t)
	else:
		_draw_jar(t)

	_draw_particles_and_floaters()

	if main_ref.flash > 0.0:
		draw_rect(Rect2(0, 0, GameData.WORLD_W, GameData.WORLD_H), Color(1, 1, 1, main_ref.flash * 0.5))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_jar(t: float) -> void:
	var jar := GameData.JAR_RECT
	_draw_rounded_rect(jar, 18.0, Color(0.47, 0.78, 1.0, 0.08), true)
	_draw_rounded_rect(jar, 18.0, Color(0.7, 0.9, 1.0, 0.5), false, 4.0)

	# Glass shine curve on left
	var p0 := Vector2(jar.position.x + 18.0, jar.position.y + 30.0)
	var p1 := Vector2(jar.position.x + 8.0, jar.position.y + jar.size.y * 0.5)
	var p2 := Vector2(jar.position.x + 18.0, jar.position.y + jar.size.y - 30.0)
	var shine_pts := PackedVector2Array()
	for i in range(13):
		var u := float(i) / 12.0
		var inv := 1.0 - u
		shine_pts.append(inv * inv * p0 + 2.0 * inv * u * p1 + u * u * p2)
	draw_polyline(shine_pts, Color(1, 1, 1, 0.25), 6.0, true)

	# Dashed danger line
	var dy := GameData.DANGER_Y
	var x := jar.position.x + 6.0
	var end_x := jar.position.x + jar.size.x - 6.0
	var danger_col := Color(1.0, 0.32, 0.32, 0.8)
	while x < end_x:
		var seg_end := minf(x + 10.0, end_x)
		draw_line(Vector2(x, dy), Vector2(seg_end, dy), danger_col, 3.0)
		x += 18.0

	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(jar.position.x + 10.0, dy - 6.0), "⚠ DANGER", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.32, 0.32, 0.9))

	# Spawn guide + Next + Held creature
	var next_spawn: Dictionary = main_ref.next_spawn
	var preview_spawn: Dictionary = main_ref.preview_spawn
	if next_spawn.is_empty():
		return
	var r_next: float = GameData.RADII[int(next_spawn["tier"])]
	var gx := clampf(main_ref.spawn_x, jar.position.x + r_next + 4.0, jar.position.x + jar.size.x - r_next - 4.0)

	var dot_y := GameData.SPAWN_Y + 30.0
	while dot_y < jar.position.y + jar.size.y - 10.0:
		draw_circle(Vector2(gx, dot_y), 3.0, Color(1, 1, 1, 0.35))
		dot_y += 26.0

	if not preview_spawn.is_empty():
		var r_prev: float = GameData.RADII[int(preview_spawn["tier"])] * 0.55
		CreatureRenderer.draw_creature(self, preview_spawn["el"], int(preview_spawn["tier"]), Vector2(gx, GameData.SPAWN_Y - 46.0), r_prev, t, false, 0.0, 1.0, 0.55)
		draw_string(font, Vector2(gx - 20.0, GameData.SPAWN_Y - 66.0), "NEXT", HORIZONTAL_ALIGNMENT_CENTER, 40.0, 10, Color(1, 1, 1, 0.6))

	var held_spawn: Dictionary = main_ref.held_spawn
	if not held_spawn.is_empty():
		var r_held: float = GameData.RADII[int(held_spawn["tier"])] * 0.6
		var hpos := Vector2(36.0, 150.0)
		draw_circle(hpos, 24.0, Color(0.08, 0.05, 0.18, 0.75))
		draw_arc(hpos, 24.0, 0.0, TAU, 24, Color(1, 1, 1, 0.25), 1.5, true)
		CreatureRenderer.draw_creature(self, held_spawn["el"], int(held_spawn["tier"]), hpos, r_held, t, false, 0.0, 1.0, 0.95)
		draw_string(font, Vector2(12.0, 122.0), "HOLD", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 10, Color(1, 1, 1, 0.65))

	var bob_y := GameData.SPAWN_Y + sin(t * 3.0) * 4.0
	CreatureRenderer.draw_creature(self, next_spawn["el"], int(next_spawn["tier"]), Vector2(gx, bob_y), r_next, t, false, 0.0, 1.0 + sin(t * 4.0) * 0.03, 1.0)

func _draw_battle_field(t: float) -> void:
	var floor_y := GameData.JAR_RECT.position.y + GameData.JAR_RECT.size.y
	draw_line(Vector2(30.0, floor_y), Vector2(GameData.WORLD_W - 30.0, floor_y), Color(1, 1, 1, 0.15), 3.0)

	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(40.0, floor_y + 24.0), "◀ YOUR TEAM", HORIZONTAL_ALIGNMENT_CENTER, 200.0, 14, Color(1, 1, 1, 0.4))
	draw_string(font, Vector2(GameData.WORLD_W - 240.0, floor_y + 24.0), "ENEMY WAVE ▶", HORIZONTAL_ALIGNMENT_CENTER, 200.0, 14, Color(1, 1, 1, 0.4))

	# Dashed center divider
	var div_y := 180.0
	while div_y < floor_y:
		var seg_end := minf(div_y + 6.0, floor_y)
		draw_line(Vector2(GameData.WORLD_W * 0.5, div_y), Vector2(GameData.WORLD_W * 0.5, seg_end), Color(1, 1, 1, 0.08), 2.0)
		div_y += 16.0

	# Draw units
	var boss_unit: Dictionary = {}
	var units: Array = main_ref.battle_units + main_ref.enemy_units
	for u in units:
		if u["dead"]:
			continue
		if bool(u.get("is_boss", false)):
			boss_unit = u
		var r: float = u["r"]
		var dx: float = u["x"] + u["lunge_x"]
		var dy: float = u["y"] + u["lunge_y"] + sin(u["bob"]) * 3.0
		var pos := Vector2(dx, dy)

		# Shadow
		CreatureRenderer._draw_ellipse(self, Vector2(dx, dy + r * 0.9), r * 0.8, r * 0.3, 0.0, Color(0, 0, 0, 0.3))

		# HP & Shield bar
		var bw := r * 2.0
		var bx := dx - bw * 0.5
		var by := dy - r - 16.0
		_draw_rounded_rect(Rect2(bx - 1.0, by - 1.0, bw + 2.0, 8.0), 4.0, Color(0, 0, 0, 0.5), true)
		var pct := clampf(u["hp"] / u["max_hp"], 0.0, 1.0)
		if pct > 0.0:
			var hp_col := Color("#69f0ae") if pct > 0.5 else (Color("#ffd54a") if pct > 0.25 else Color("#ff5252"))
			_draw_rounded_rect(Rect2(bx, by, bw * pct, 6.0), 3.0, hp_col, true)
		var sh := float(u.get("shield", 0.0))
		if sh > 0.0:
			var sh_pct := clampf(sh / u["max_hp"], 0.0, 1.0)
			_draw_rounded_rect(Rect2(bx, by - 4.0, bw * sh_pct, 3.0), 2.0, Color("#40c4ff"), true)

		# Element tint ring
		var elem: Dictionary = GameData.ELEMENTS[u["el"]]
		var ring_col: Color = Color.WHITE if u["flash_t"] > 0.0 else elem["glow"]
		ring_col.a = 0.6
		var ring_w := 3.0 if u["flash_t"] > 0.0 else 1.5
		draw_arc(pos, r + 4.0, 0.0, TAU, 32, ring_col, ring_w, true)

		var squash := 1.15 if u["state"] == "strike" else 1.0
		var angle := PI * 0.06 if u["side"] == "enemy" else 0.0
		CreatureRenderer.draw_creature(self, u["el"], int(u["tier"]), pos, r, t, false, angle, squash, 1.0)

		# Tier / Boss badge
		var badge_pos := Vector2(dx + r * 0.7, dy - r * 0.7)
		draw_circle(badge_pos, 10.0, Color(0, 0, 0, 0.6))
		var b_txt := "👑" if bool(u.get("is_boss", false)) else ("T%d" % (int(u["tier"]) + 1))
		draw_string(font, badge_pos + Vector2(-12.0, 4.0), b_txt, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 11, Color("#ffd54a"))

	# Projectiles
	for p in main_ref.projectiles:
		var ang := atan2(p["ty"] - p["y"], p["tx"] - p["x"])
		var p_col: Color = GameData.ELEMENTS[p["el"]]["glow"]
		CreatureRenderer._draw_ellipse(self, Vector2(p["x"], p["y"]), 14.0, 8.0, ang, Color(p_col.r, p_col.g, p_col.b, 0.35))
		CreatureRenderer._draw_ellipse(self, Vector2(p["x"], p["y"]), 10.0, 5.0, ang, p_col)

	# Wave banner & Synergy badges
	var spd := int(GameData.settings.get("battle_speed", 1))
	var w_txt := "WAVE %d%s" % [main_ref.wave, "  (2x)" if spd == 2 else ""]
	draw_string(font, Vector2(0.0, 134.0), w_txt, HORIZONTAL_ALIGNMENT_CENTER, GameData.WORLD_W, 16, Color(1, 1, 1, 0.85))

	var syn_tiers: Dictionary = main_ref.player_synergies.get("tiers", {})
	var syn_counts: Dictionary = main_ref.player_synergies.get("counts", {})
	var sx := 24.0
	for el in GameData.ELEMENT_KEYS:
		var stier := int(syn_tiers.get(el, 0))
		if stier > 0:
			var scnt := int(syn_counts.get(el, 0))
			var ecol: Color = GameData.ELEMENTS[el]["glow"]
			_draw_rounded_rect(Rect2(sx, 144.0, 52.0, 22.0), 10.0, Color(0.08, 0.05, 0.18, 0.8), true)
			_draw_rounded_rect(Rect2(sx, 144.0, 52.0, 22.0), 10.0, ecol, false, 1.5)
			draw_string(font, Vector2(sx, 159.0), "%s%d" % [GameData.ELEMENTS[el]["emoji"], scnt], HORIZONTAL_ALIGNMENT_CENTER, 52.0, 12, Color.WHITE)
			sx += 58.0

	# Boss HP bar
	if not boss_unit.is_empty():
		var bx := 60.0
		var by := 176.0
		var bw := GameData.WORLD_W - 120.0
		var bpct := clampf(float(boss_unit["hp"]) / float(boss_unit["max_hp"]), 0.0, 1.0)
		draw_string(font, Vector2(bx, by - 4.0), "👑 " + str(boss_unit.get("boss_name", "BOSS")), HORIZONTAL_ALIGNMENT_CENTER, bw, 13, Color("#ffd54a"))
		_draw_rounded_rect(Rect2(bx - 2.0, by, bw + 4.0, 14.0), 7.0, Color(0, 0, 0, 0.65), true)
		if bpct > 0.0:
			_draw_rounded_rect(Rect2(bx, by + 2.0, bw * bpct, 10.0), 5.0, Color("#ff5252"), true)

func _draw_particles_and_floaters() -> void:
	for p in main_ref.particles:
		var c: Color = p["c"]
		c.a = clampf(p["life"] * 2.0, 0.0, 1.0)
		var s: float = p["s"]
		draw_rect(Rect2(p["x"] - s * 0.5, p["y"] - s * 0.5, s, s), c)

	for c_item in main_ref.confetti:
		var s: float = c_item["s"]
		var xform := Transform2D(float(c_item["rot"]), Vector2(c_item["x"], c_item["y"]))
		draw_set_transform_matrix(xform)
		draw_rect(Rect2(-s * 0.5, -s * 0.33, s, s * 0.66), c_item["c"])
	draw_set_transform_matrix(Transform2D.IDENTITY)

	var font := ThemeDB.fallback_font
	for f in main_ref.floaters:
		var alpha := clampf(f["life"], 0.0, 1.0)
		var col: Color = f["color"]
		col.a = alpha
		var outline := Color(0, 0, 0, 0.6 * alpha)
		var sz := int(f["size"])
		var pos := Vector2(f["x"] - 180.0, f["y"])
		draw_string_outline(font, pos, f["txt"], HORIZONTAL_ALIGNMENT_CENTER, 360.0, sz, 3, outline)
		draw_string(font, pos, f["txt"], HORIZONTAL_ALIGNMENT_CENTER, 360.0, sz, col)

func _draw_rounded_rect(rect: Rect2, radius: float, color: Color, filled: bool, width: float = 1.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color if filled else Color(0, 0, 0, 0)
	sb.border_color = color if not filled else Color(0, 0, 0, 0)
	if not filled:
		sb.set_border_width_all(int(width))
	sb.set_corner_radius_all(int(radius))
	draw_style_box(sb, rect)
