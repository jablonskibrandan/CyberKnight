extends BaseEnemy
class_name FallenOrcRider

@export var move_speed: float = 45.0
@export var stop_distance: float = 140.0
@export var projectile_scene: PackedScene = preload("res://scenes/projectiles/EnemySpear.tscn")
@export var projectile_speed: float = 340.0
@export var shoot_cooldown: float = 0.42
@export var burst_size: int = 6
@export var burst_rest: float = 1.5

var cooldown_left: float = 0.3
var burst_left: int = 0
var rest_left: float = 0.0

func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	rest_left = maxf(rest_left - delta, 0.0)
	if player != null:
		var distance: float = get_distance_to_player()
		if distance > stop_distance:
			velocity.x = get_horizontal_direction_to_player() * move_speed
		else:
			velocity.x = 0.0
		_try_fire()

	apply_gravity(delta)
	apply_knockback_motion(delta)
	move_and_slide()
	update_sprite_facing()

func _try_fire() -> void:
	if projectile_scene == null or cooldown_left > 0.0 or rest_left > 0.0:
		return
	if burst_left <= 0:
		burst_left = burst_size
	var shot: Node = projectile_scene.instantiate()
	shot.global_position = global_position + Vector2(0, -16)
	get_tree().current_scene.add_child(shot)
	var dir: Vector2 = Vector2(get_horizontal_direction_to_player(), -0.95).normalized()
	if randf() < 0.5:
		dir = (player.global_position - shot.global_position).normalized()
		dir.y -= 0.3
	if shot.has_method("launch"):
		shot.launch(dir, projectile_speed)
	burst_left -= 1
	cooldown_left = shoot_cooldown
	if burst_left <= 0:
		rest_left = burst_rest

func can_take_hit_from(attacker_position: Vector2) -> bool:
	var to_attacker: Vector2 = (attacker_position - global_position).normalized()
	# Shield blocks front. Above/behind works.
	var front_sign: float = get_horizontal_direction_to_player()
	return not (signf(to_attacker.x) == front_sign and absf(to_attacker.x) > 0.45)
