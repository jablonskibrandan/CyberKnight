extends BaseEnemy
class_name RiftPriest

@export var aggro_range: float = 420.0
@export var teleport_distance: float = 120.0
@export var attack_cooldown: float = 2.2
var cooldown_left: float = 0.0

func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	velocity = Vector2.ZERO
	if player != null and get_distance_to_player() <= aggro_range and cooldown_left <= 0.0:
		global_position += Vector2(randf_range(-teleport_distance, teleport_distance), randf_range(-40.0, 40.0))
		cooldown_left = attack_cooldown
	apply_knockback_motion(delta)
	move_and_slide()
	face_player()
