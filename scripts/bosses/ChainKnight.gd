class_name ChainKnight
extends GroundEnemy

@export var phase_two_health_ratio: float = 0.5
var phase_two := false

func _ready() -> void:
	super._ready()
	add_to_group("bosses")
	move_speed = 70.0
	attack_range = 90.0
	attack_damage = 2
	attack_cooldown = 1.0
	attack_knockback = 520.0
	var health := get_node_or_null("HealthComponent") as HealthComponent
	if health != null:
		health.max_health = 24
		health.current_health = 24

func _physics_process(delta: float) -> void:
	var health := get_node_or_null("HealthComponent") as HealthComponent
	if health != null and not phase_two and health.current_health <= int(health.max_health * phase_two_health_ratio):
		phase_two = true
		move_speed *= 1.35
		attack_cooldown *= 0.75
	super._physics_process(delta)
