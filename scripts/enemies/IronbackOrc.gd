extends BaseEnemy
class_name IronbackOrc

@export var move_speed: float = 80.0

func _physics_process(delta: float) -> void:
	if player != null:
		velocity.x = get_horizontal_direction_to_player() * move_speed
	apply_gravity(delta)
	apply_knockback_motion(delta)
	move_and_slide()
	face_player()

func can_take_hit_from(attacker_position: Vector2) -> bool:
	return attacker_position.y < global_position.y - 12.0
