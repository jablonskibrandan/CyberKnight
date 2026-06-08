extends Area2D
class_name FireBlastCone

@export var damage: int = 1
@export var lifetime: float = 0.10
@export var burn_ticks: int = 3

var _hit: Array[Node] = []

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
	if _hit.has(target):
		return
	_hit.append(target)
	if target.has_method("take_damage"):
		target.take_damage(damage)
	elif target.get_parent() != null and target.get_parent().has_method("take_damage"):
		target.get_parent().take_damage(damage)
	var entity := target if target is BaseEnemy else target.get_parent()
	if entity != null and entity.has_method("apply_burn"):
		entity.apply_burn(burn_ticks, 1, 0.45)
