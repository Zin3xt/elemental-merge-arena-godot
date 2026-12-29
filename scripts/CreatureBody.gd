class_name CreatureBody
extends RigidBody2D

signal merged_collision(a: CreatureBody, b: CreatureBody)

var el: String = "fire"
var tier: int = 0
var merging: bool = false
var born_time: float = 0.0
var radius: float = 17.0

var _col_shape: CollisionShape2D

func setup(p_el: String, p_tier: int, p_pos: Vector2) -> void:
	el = p_el
	tier = p_tier
	var stats := GameData.creature_stats(tier)
	radius = float(stats["r"])
	position = p_pos
	born_time = Time.get_ticks_msec() / 1000.0
	mass = 1.0 + float(tier) * 0.35
	linear_damp = 0.6
	angular_damp = 0.4
	contact_monitor = true
	max_contacts_reported = 6

	var mat := PhysicsMaterial.new()
	mat.friction = 0.5
	mat.bounce = 0.15
	physics_material_override = mat

	if _col_shape == null:
		_col_shape = CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = radius
		_col_shape.shape = circle
		add_child(_col_shape)
	else:
		(_col_shape.shape as CircleShape2D).radius = radius

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var age := t - born_time
	var pop := (0.6 + age / 0.18 * 0.4) if age < 0.18 else 1.0
	CreatureRenderer.draw_creature(self, el, tier, Vector2.ZERO, radius * pop, t + born_time)

func _on_body_entered(body: Node) -> void:
	if merging or freeze:
		return
	if body is CreatureBody:
		var other := body as CreatureBody
		if not other.merging and not other.freeze:
			# Emit only from lower instance_id to avoid duplicate pairs
			if get_instance_id() < other.get_instance_id():
				merged_collision.emit(self, other)
