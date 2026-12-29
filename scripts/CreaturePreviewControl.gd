class_name CreaturePreviewControl
extends Control

var el: String = "fire"
var tier: int = 0
var silhouette: bool = false

func configure(p_el: String, p_tier: int, p_silhouette: bool) -> void:
	el = p_el
	tier = p_tier
	silhouette = p_silhouette
	queue_redraw()

func _draw() -> void:
	var r := minf(20.0, GameData.RADII[clampi(tier, 0, 4)] * 0.75)
	var center := size * 0.5 + Vector2(0.0, 2.0)
	CreatureRenderer.draw_creature(self, el, tier, center, r, 1.3, silhouette)
