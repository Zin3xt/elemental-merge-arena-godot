class_name CreatureRenderer
extends RefCounted

static func draw_creature(
	ci: CanvasItem,
	el: String,
	tier: int,
	pos: Vector2,
	r: float,
	t: float,
	silhouette: bool = false,
	angle: float = 0.0,
	squash: float = 1.0,
	alpha: float = 1.0
) -> void:
	var elem: Dictionary = GameData.ELEMENTS.get(el, GameData.ELEMENTS["fire"])
	var col: Color = Color("#111111") if silhouette else elem["color"]
	var dark: Color = Color("#000000") if silhouette else elem["dark"]
	var light: Color = Color("#222222") if silhouette else elem["light"]
	var glow: Color = Color(0, 0, 0, 0) if silhouette else elem["glow"]

	col.a *= alpha
	dark.a *= alpha
	light.a *= alpha

	var sx := 2.0 - squash
	var sy := squash
	var xform := Transform2D(angle, pos).scaled_local(Vector2(sx, sy))
	ci.draw_set_transform_matrix(xform)

	# Aura glow for tier 3+ (tier >= 2)
	if not silhouette and tier >= 2:
		var steps := 6
		for i in range(steps, 0, -1):
			var frac := float(i) / float(steps)
			var c := glow
			c.a = (0.33 * (1.0 - frac) * (1.0 - frac)) * alpha
			ci.draw_circle(Vector2.ZERO, r * (0.5 + 1.7 * frac), c)

	# Base body
	ci.draw_circle(Vector2.ZERO, r, col)

	match el:
		"fire":
			# Flame tip
			var sway := sin(t * 6.0)
			var pts := _quad_poly([
				[Vector2(-r * 0.55, -r * 0.1), Vector2(-r * 0.75, -r * 1.15 - sway * r * 0.12), Vector2(0.0, -r * 1.35 - sway * r * 0.15)],
				[Vector2(0.0, -r * 1.35 - sway * r * 0.15), Vector2(r * 0.75, -r * 1.15), Vector2(r * 0.55, -r * 0.1)],
				[Vector2(r * 0.55, -r * 0.1), Vector2(0.0, -r * 0.45), Vector2(-r * 0.55, -r * 0.1)],
			])
			ci.draw_colored_polygon(pts, dark)
			_draw_belly(ci, r, silhouette, light, alpha)
			_draw_eyes(ci, r, t, silhouette, dark, alpha)
			if tier >= 1:
				_ears_fire(ci, r, dark)
			if tier >= 2:
				_tail_fire(ci, r, t, dark)
			if tier >= 3:
				_mane_fire(ci, r, t, dark)
			if tier >= 4:
				_wings_dragon(ci, r, t, dark, light, alpha)

		"water":
			# Droplet fin on top
			var pts := _quad_poly([
				[Vector2(0.0, -r * 0.9), Vector2(-r * 0.28, -r * 1.5), Vector2(-r * 0.05, -r * 1.05)],
				[Vector2(-r * 0.05, -r * 1.05), Vector2(r * 0.28, -r * 1.5), Vector2(0.0, -r * 0.9)],
			])
			ci.draw_colored_polygon(pts, dark)
			_draw_belly(ci, r, silhouette, light, alpha)
			_draw_eyes(ci, r, t, silhouette, dark, alpha)
			if not silhouette:
				var bc := Color(1, 1, 1, 0.35 * alpha)
				for i in range(tier + 2):
					var a := float(i) * 2.3 + t
					ci.draw_circle(Vector2(cos(a) * r * 0.45, sin(a) * r * 0.4 - r * 0.1), r * (0.07 + 0.02 * float(i)), bc)
			if tier >= 1:
				_fins_water(ci, r, dark)
			if tier >= 2:
				_shell_water(ci, r, dark, light)
			if tier >= 3:
				_whale_spout(ci, r, t, silhouette, alpha)
			if tier >= 4:
				_leviathan_crown(ci, r, dark, light)

		"leaf":
			# Leaf sprout on top
			_draw_ellipse(ci, Vector2(0.0, -r * 0.85), r * 0.22, r * 0.4, 0.0, dark)
			_draw_ellipse(ci, Vector2(r * 0.18, -r * 0.95), r * 0.14, r * 0.3, 0.5, light)
			_draw_belly(ci, r, silhouette, light, alpha)
			_draw_eyes(ci, r, t, silhouette, dark, alpha)
			if tier >= 1:
				_bunny_ears(ci, r, t, dark, light)
			if tier >= 2:
				_shell_leaf(ci, r, dark, light)
			if tier >= 3:
				_vines_leaf(ci, r, t, dark, light)
			if tier >= 4:
				_antlers_stag(ci, r, t, silhouette, dark, alpha)

		_: # spark
			var bolt_col := Color(0, 0, 0, alpha) if silhouette else Color(1, 1, 1, alpha)
			var bolt := PackedVector2Array([
				Vector2(r * 0.12, -r * 0.55),
				Vector2(-r * 0.22, r * 0.05),
				Vector2(r * 0.02, r * 0.05),
				Vector2(-r * 0.12, r * 0.6),
				Vector2(r * 0.25, -r * 0.08),
				Vector2(r * 0.04, -r * 0.08),
			])
			ci.draw_colored_polygon(bolt, bolt_col)
			_draw_belly(ci, r, silhouette, light, alpha)
			_draw_eyes(ci, r, t, silhouette, dark, alpha)
			if tier >= 1:
				_chick_comb(ci, r, t, dark)
			if tier >= 2:
				_cat_ears(ci, r, dark, light)
			if tier >= 3:
				_wolf_mane(ci, r, t, dark, light)
			if tier >= 4:
				_phoenix_wings(ci, r, t, dark, light, alpha)

	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _draw_belly(ci: CanvasItem, r: float, silhouette: bool, light: Color, alpha: float) -> void:
	var c := Color(0, 0, 0, 0.85 * alpha) if silhouette else Color(light.r, light.g, light.b, 0.85 * alpha)
	_draw_ellipse(ci, Vector2(0.0, r * 0.35), r * 0.62, r * 0.5, 0.0, c)

static func _draw_eyes(ci: CanvasItem, r: float, t: float, silhouette: bool, dark: Color, alpha: float) -> void:
	var blink := 0.15 if sin(t * 1.7 + r) > 0.97 else 1.0
	var white := Color(0, 0, 0, alpha) if silhouette else Color(1, 1, 1, alpha)
	_draw_ellipse(ci, Vector2(-r * 0.32, -r * 0.15), r * 0.16, r * 0.16 * blink, 0.0, white)
	_draw_ellipse(ci, Vector2(r * 0.32, -r * 0.15), r * 0.16, r * 0.16 * blink, 0.0, white)
	var pupil := Color(0, 0, 0, alpha) if silhouette else dark
	ci.draw_circle(Vector2(-r * 0.32, -r * 0.15), r * 0.08 * blink, pupil)
	ci.draw_circle(Vector2(r * 0.32, -r * 0.15), r * 0.08 * blink, pupil)

static func _ears_fire(ci: CanvasItem, r: float, dark: Color) -> void:
	for s in [-1.0, 1.0]:
		var pts := _quad_poly([
			[Vector2(s * r * 0.4, -r * 0.55), Vector2(s * r * 0.85, -r * 1.3), Vector2(s * r * 0.55, -r * 1.05)],
			[Vector2(s * r * 0.55, -r * 1.05), Vector2(s * r * 0.35, -r * 0.95), Vector2(s * r * 0.15, -r * 0.7)],
		])
		ci.draw_colored_polygon(pts, dark)

static func _tail_fire(ci: CanvasItem, r: float, t: float, dark: Color) -> void:
	var s8 := sin(t * 8.0)
	var pts := _quad_poly([
		[Vector2(r * 0.8, r * 0.3), Vector2(r * 1.5, r * 0.2 + s8 * r * 0.15), Vector2(r * 1.3, -r * 0.3 + s8 * r * 0.2)],
		[Vector2(r * 1.3, -r * 0.3 + s8 * r * 0.2), Vector2(r * 1.1, r * 0.2), Vector2(r * 0.85, r * 0.05)],
	])
	ci.draw_colored_polygon(pts, dark)

static func _mane_fire(ci: CanvasItem, r: float, t: float, dark: Color) -> void:
	for i in range(7):
		var a := PI * (0.15 + 0.7 * float(i) / 6.0)
		var p := Vector2(cos(a), sin(a)) * r * 1.05
		ci.draw_circle(p, r * 0.28 * (1.0 + 0.1 * sin(t * 6.0 + float(i))), dark)

static func _wings_dragon(ci: CanvasItem, r: float, t: float, dark: Color, light: Color, alpha: float) -> void:
	var wdark := Color(dark.r, dark.g, dark.b, dark.a * 0.9)
	for s in [-1.0, 1.0]:
		var origin := Vector2(s * r * 0.6, -r * 0.2)
		var rot := s * (0.5 + sin(t * 4.0) * 0.15)
		var pts := _quad_poly([
			[Vector2.ZERO, Vector2(s * r * 1.4, -r * 0.9), Vector2(s * r * 1.8, -r * 0.2)],
			[Vector2(s * r * 1.8, -r * 0.2), Vector2(s * r * 1.3, r * 0.3), Vector2(s * r * 0.6, r * 0.3)],
		])
		for i in range(pts.size()):
			pts[i] = origin + pts[i].rotated(rot)
		ci.draw_colored_polygon(pts, wdark)
	for s in [-1.0, 1.0]:
		var horn := PackedVector2Array([
			Vector2(s * r * 0.3, -r * 0.7),
			Vector2(s * r * 0.45, -r * 1.35),
			Vector2(s * r * 0.15, -r * 0.85),
		])
		ci.draw_colored_polygon(horn, light)

static func _fins_water(ci: CanvasItem, r: float, dark: Color) -> void:
	for s in [-1.0, 1.0]:
		_draw_ellipse(ci, Vector2(s * r * 0.95, r * 0.2), r * 0.3, r * 0.5, s * 0.6, dark)

static func _shell_water(ci: CanvasItem, r: float, dark: Color, light: Color) -> void:
	var pts := PackedVector2Array()
	var center := Vector2(0.0, -r * 0.15)
	for i in range(17):
		var a := PI + PI * float(i) / 16.0
		pts.append(center + Vector2(cos(a), sin(a)) * r * 0.72)
	ci.draw_colored_polygon(pts, dark)
	for i in range(-2, 3):
		ci.draw_line(Vector2(float(i) * r * 0.25, -r * 0.8), Vector2(float(i) * r * 0.18, -r * 0.1), light, maxf(1.0, r * 0.06))
	for s in [-1.0, 1.0]:
		ci.draw_circle(Vector2(s * r * 0.85, r * 0.5), r * 0.2, dark)

static func _whale_spout(ci: CanvasItem, r: float, t: float, silhouette: bool, alpha: float) -> void:
	var sc := Color(0, 0, 0, alpha) if silhouette else Color(1, 1, 1, 0.8 * alpha)
	var lw := maxf(1.0, r * 0.07)
	for i in range(-1, 2):
		var fi := float(i)
		var h := r * (0.5 + 0.2 * sin(t * 7.0 + fi * 2.0))
		var p0 := Vector2(fi * r * 0.15, -r * 0.9)
		var p1 := Vector2(fi * r * 0.15 + sin(t * 9.0 + fi) * r * 0.2, -r * 0.9 - h)
		var p2 := Vector2(-r * 0.1 + fi * r * 0.2, -r * 0.9 - h * 1.4)
		var segs := _quad_pts(p0, p1, p2, 6)
		ci.draw_polyline(segs, sc, lw, true)

static func _leviathan_crown(ci: CanvasItem, r: float, dark: Color, light: Color) -> void:
	var crown := PackedVector2Array([
		Vector2(-r * 0.4, -r * 0.75),
		Vector2(-r * 0.3, -r * 1.25),
		Vector2(-r * 0.1, -r * 0.95),
		Vector2(0.0, -r * 1.4),
		Vector2(r * 0.1, -r * 0.95),
		Vector2(r * 0.3, -r * 1.25),
		Vector2(r * 0.4, -r * 0.75),
	])
	ci.draw_colored_polygon(crown, light)
	var lw := maxf(1.0, r * 0.05)
	for s in [-1.0, 1.0]:
		var segs := _quad_pts(Vector2(s * r * 0.7, r * 0.4), Vector2(s * r * 1.3, r * 0.9), Vector2(s * r * 1.1, r * 1.4), 6)
		ci.draw_polyline(segs, dark, lw, true)

static func _bunny_ears(ci: CanvasItem, r: float, t: float, dark: Color, light: Color) -> void:
	for s in [-1.0, 1.0]:
		var wig := sin(t * 3.0 + s) * 0.12
		var pos := Vector2(s * r * 0.35, -r * 0.75)
		var rot := s * (0.25 + wig)
		var offset := Vector2(0.0, -r * 0.4).rotated(rot)
		var offset_in := Vector2(0.0, -r * 0.38).rotated(rot)
		_draw_ellipse(ci, pos + offset, r * 0.16, r * 0.42, rot, dark)
		_draw_ellipse(ci, pos + offset_in, r * 0.08, r * 0.28, rot, light)

static func _shell_leaf(ci: CanvasItem, r: float, dark: Color, light: Color) -> void:
	var pts := PackedVector2Array()
	var center := Vector2(0.0, -r * 0.1)
	for i in range(17):
		var a := PI * 1.05 + PI * 0.9 * float(i) / 16.0
		pts.append(center + Vector2(cos(a), sin(a)) * r * 0.78)
	ci.draw_colored_polygon(pts, dark)
	ci.draw_arc(center, r * 0.78, PI * 1.1, PI * 1.9, 16, light, maxf(1.0, r * 0.05), true)

static func _vines_leaf(ci: CanvasItem, r: float, t: float, dark: Color, light: Color) -> void:
	var lw := maxf(1.0, r * 0.08)
	for i in range(5):
		var fi := float(i)
		var a := -PI * 0.5 + (fi - 2.0) * 0.5 + sin(t * 2.0 + fi) * 0.08
		var p1 := Vector2(cos(a), sin(a)) * r * 0.9
		var ctrl := Vector2(p1.x * 0.6, p1.y * 0.6 - sin(t * 3.0 + fi) * r * 0.15)
		ci.draw_polyline(_quad_pts(Vector2.ZERO, ctrl, p1, 6), dark, lw, true)
		_draw_ellipse(ci, p1, r * 0.16, r * 0.09, a, light)

static func _antlers_stag(ci: CanvasItem, r: float, t: float, silhouette: bool, dark: Color, alpha: float) -> void:
	var lw := maxf(1.0, r * 0.07)
	for s in [-1.0, 1.0]:
		ci.draw_line(Vector2(s * r * 0.3, -r * 0.7), Vector2(s * r * 0.55, -r * 1.35), dark, lw)
		ci.draw_line(Vector2(s * r * 0.48, -r * 1.15), Vector2(s * r * 0.8, -r * 1.3), dark, lw)
		ci.draw_line(Vector2(s * r * 0.52, -r * 0.95), Vector2(s * r * 0.85, -r * 0.85), dark, lw)
	if not silhouette:
		var gc := Color(1, 1, 1, 0.5 * alpha)
		for i in range(6):
			var a := float(i) * 1.1 + t * 0.5
			ci.draw_circle(Vector2(cos(a) * r * 0.5, sin(a) * r * 0.45), r * 0.05, gc)

static func _chick_comb(ci: CanvasItem, r: float, t: float, dark: Color) -> void:
	for i in range(-1, 2):
		var fi := float(i)
		var h := r * (0.28 - 0.08 * absf(fi) + 0.05 * sin(t * 8.0 + fi * 2.0))
		_draw_ellipse(ci, Vector2(fi * r * 0.12, -r * 0.85 - h * 0.4), r * 0.09, h, 0.0, dark)

static func _cat_ears(ci: CanvasItem, r: float, dark: Color, light: Color) -> void:
	for s in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(s * r * 0.15, -r * 0.6),
			Vector2(s * r * 0.45, -r * 1.3),
			Vector2(s * r * 0.6, -r * 0.55),
		]), dark)
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(s * r * 0.28, -r * 0.72),
			Vector2(s * r * 0.45, -r * 1.1),
			Vector2(s * r * 0.5, -r * 0.7),
		]), light)
	var lw := maxf(1.0, r * 0.03)
	for s in [-1.0, 1.0]:
		for i in range(2):
			var fi := float(i)
			ci.draw_line(Vector2(s * r * 0.7, r * (0.1 + fi * 0.15)), Vector2(s * r * 1.15, r * (0.05 + fi * 0.18)), dark, lw)

static func _wolf_mane(ci: CanvasItem, r: float, t: float, dark: Color, light: Color) -> void:
	for i in range(9):
		var a := PI * (0.1 + 0.8 * float(i) / 8.0)
		var p := Vector2(cos(a), sin(a)) * r * 1.02
		ci.draw_circle(p, r * 0.24 * (1.0 + 0.15 * sin(t * 7.0 + float(i) * 1.3)), dark)
	for s in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(s * r * 0.25, -r * 0.6),
			Vector2(s * r * 0.4, -r * 1.35),
			Vector2(s * r * 0.55, -r * 0.6),
		]), light)

static func _phoenix_wings(ci: CanvasItem, r: float, t: float, dark: Color, light: Color, alpha: float) -> void:
	var wdark := Color(dark.r, dark.g, dark.b, dark.a * 0.85)
	for s in [-1.0, 1.0]:
		var origin := Vector2(s * r * 0.5, -r * 0.1)
		var rot := s * (0.4 + sin(t * 5.0) * 0.2)
		var pts := _quad_poly([
			[Vector2.ZERO, Vector2(s * r * 1.5, -r * 1.1), Vector2(s * r * 2.0, -r * 0.3)],
			[Vector2(s * r * 2.0, -r * 0.3), Vector2(s * r * 1.4, r * 0.4), Vector2(s * r * 0.5, r * 0.5)],
		])
		for i in range(pts.size()):
			pts[i] = origin + pts[i].rotated(rot)
		ci.draw_colored_polygon(pts, wdark)
		var tip := PackedVector2Array([
			origin + Vector2(s * r * 1.5, -r * 0.5).rotated(rot),
			origin + Vector2(s * r * 1.9, -r * 0.35).rotated(rot),
			origin + Vector2(s * r * 1.5, -r * 0.1).rotated(rot),
		])
		ci.draw_colored_polygon(tip, light)
	var tail := _quad_poly([
		[Vector2(-r * 0.3, r * 0.8), Vector2(0.0, r * 1.6 + sin(t * 8.0) * r * 0.15), Vector2(r * 0.3, r * 0.8)],
	])
	ci.draw_colored_polygon(tail, light)

static func _draw_ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, rot: float, col: Color, segments: int = 20) -> void:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	ci.draw_colored_polygon(pts, col)

static func _quad_pts(p0: Vector2, p1: Vector2, p2: Vector2, steps: int = 6) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		var u := float(i) / float(steps)
		var inv := 1.0 - u
		pts.append(inv * inv * p0 + 2.0 * inv * u * p1 + u * u * p2)
	return pts

static func _quad_poly(curves: Array, steps: int = 6) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for c in curves:
		var seg := _quad_pts(c[0], c[1], c[2], steps)
		for p in seg:
			pts.append(p)
	return pts
