extends BaseEnemy
class_name ManaLeechBat

@export var aggro_range: float = 280.0
@export var move_speed: float = 115.0
@export var drain_radius: float = 70.0
@export var mana_drain_per_second: float = 8.0

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var distance := get_distance_to_player()
	if distance <= aggro_range:
		velocity = velocity.move_toward(get_direction_to_player() * move_speed, 900.0 * delta)
		if distance <= drain_radius and player.has_method("drain_force_field_mana"):
			player.drain_force_field_mana(delta)
	apply_knockback_motion(delta)
	move_and_slide()
	face_player()
