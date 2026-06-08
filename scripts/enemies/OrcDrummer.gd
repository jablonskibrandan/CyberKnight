extends BaseEnemy
class_name OrcDrummer

@export var aggro_range: float = 320.0
@export var flee_distance: float = 100.0
@export var move_speed: float = 85.0
@export var buff_radius: float = 180.0

func _physics_process(delta: float) -> void:
	if player != null:
		var distance := get_distance_to_player()
		if distance < flee_distance:
			velocity.x = -get_horizontal_direction_to_player() * move_speed
		else:
			velocity.x = 0.0
		for node in get_tree().get_nodes_in_group("tether_enemies"):
			var enemy := node as Node2D
			if enemy != null and enemy != self and global_position.distance_to(enemy.global_position) <= buff_radius and enemy.has_method("set_external_speed_multiplier"):
				enemy.set_external_speed_multiplier(1.15, 0.2)
	apply_gravity(delta)
	apply_knockback_motion(delta)
	move_and_slide()
	face_player()
