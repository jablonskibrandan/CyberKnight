extends BaseEnemy
class_name ArcaneBulwark

@export var move_speed: float = 55.0
@export var shielded: bool = true

func _physics_process(delta: float) -> void:
	if player != null:
		velocity.x = get_horizontal_direction_to_player() * move_speed * 0.4
	apply_gravity(delta)
	apply_knockback_motion(delta)
	move_and_slide()
	face_player()

func can_take_hit_from(attacker_position: Vector2) -> bool:
	if not shielded:
		return true
	return attacker_position.y < global_position.y - 8.0
