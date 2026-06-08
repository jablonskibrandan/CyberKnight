extends BaseEnemy
class_name TimeScarab

@export var aggro_range: float = 300.0
@export var move_speed: float = 150.0

func _physics_process(delta: float) -> void:
	if player != null and get_distance_to_player() <= aggro_range:
		velocity = velocity.move_toward(get_direction_to_player() * move_speed, 1200.0 * delta)
	apply_knockback_motion(delta)
	move_and_slide()
	face_player()
