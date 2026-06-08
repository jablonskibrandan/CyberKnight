extends Area2D
class_name Hurtbox

@export var health_component: HealthComponent

func _ready() -> void:
	if health_component == null:
		health_component = owner.get_node_or_null("HealthComponent") as HealthComponent

func take_damage(amount: int) -> void:
	if health_component != null:
		health_component.take_damage(amount)
		
	var entity := get_parent()
	if entity.has_method("on_hurt"):
		entity.on_hurt()
