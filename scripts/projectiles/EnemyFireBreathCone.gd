class_name EnemyFireBreathCone
extends Area2D

@export var damage: int = 1
@export var lifetime: float = 0.22
@export var knockback_force: float = 320.0

var _hit_targets: Array[Node] = []

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	await get_tree().create_timer(lifetime).timeout
	queue_free()

func _on_area_entered(area: Area2D) -> void:
	_hit_target(area)

func _on_body_entered(body: Node2D) -> void:
	_hit_target(body)

func _hit_target(target: Node) -> void:
	if _hit_targets.has(target):
		return

	_hit_targets.append(target)

	var damage_receiver := target
	if not damage_receiver.has_method("take_damage") and target.get_parent() != null:
		damage_receiver = target.get_parent()

	if damage_receiver.has_method("take_damage"):
		damage_receiver.take_damage(damage)
	else:
		var health := damage_receiver.get_node_or_null("HealthComponent")
		if health != null and health.has_method("take_damage"):
			health.take_damage(damage)

	var body := damage_receiver as CharacterBody2D
	if body != null:
		var knockback_dir: Vector2 = (body.global_position - global_position).normalized()
		body.velocity += knockback_dir * knockback_force
