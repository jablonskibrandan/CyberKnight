extends BaseEnemy
class_name SkyMine

@export var aggro_range: float = 320.0
@export var move_speed: float = 55.0
@export var trigger_distance: float = 36.0

func _physics_process(delta: float) -> void:
	if player != null and get_distance_to_player() <= aggro_range:
		velocity = velocity.move_toward(get_direction_to_player() * move_speed, 300.0 * delta)
		if get_distance_to_player() <= trigger_distance:
			queue_free()
	apply_knockback_motion(delta)
	move_and_slide()
	face_player()
