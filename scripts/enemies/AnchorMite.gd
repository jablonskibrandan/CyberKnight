extends BaseEnemy
class_name AnchorMite

@export var aggro_range: float = 240.0
@export var move_speed: float = 70.0

func _physics_process(delta: float) -> void:
	if player != null and get_distance_to_player() <= aggro_range:
		velocity.x = get_horizontal_direction_to_player() * move_speed
	apply_gravity(delta)
	apply_knockback_motion(delta)
	move_and_slide()
	face_player()
