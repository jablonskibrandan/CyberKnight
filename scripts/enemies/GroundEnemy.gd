# Probably change later
class_name GroundEnemy
extends BaseEnemy

@export_group("Movement")
@export var move_speed: float = 80.0

@export_group("Aggro")
@export var aggro_range: float = 240.0
@export var stop_distance: float = 56.0

@export_group("Patrol")
@export var patrol_distance: float = 96.0

@export_group("Attack")
@export var attack_range: float = 62.0
@export var attack_damage: int = 1
@export var attack_cooldown: float = 1.0
@export var attack_windup: float = 0.18
@export var attack_knockback: float = 260.0

var start_x: float
var patrol_dir: float = 1.0
var attack_cooldown_left: float = 0.0
var attacking: bool = false

func _ready() -> void:
	super._ready()
	start_x = global_position.x

func _physics_process(delta: float) -> void:
	attack_cooldown_left = maxf(attack_cooldown_left - delta, 0.0)

	if attacking:
		velocity.x = 0.0
	elif player != null and get_distance_to_player() < aggro_range:
		_handle_chase_or_attack()
	else:
		_handle_patrol()

	apply_gravity(delta)
	move_and_slide()
	update_sprite_facing()

func _handle_chase_or_attack() -> void:
	var distance := get_distance_to_player()

	if distance <= attack_range:
		velocity.x = 0.0

		if attack_cooldown_left <= 0.0:
			_start_attack()
		return

	if distance > stop_distance:
		velocity.x = get_horizontal_direction_to_player() * move_speed
	else:
		velocity.x = 0.0

func _handle_patrol() -> void:
	if absf(global_position.x - start_x) > patrol_distance:
		patrol_dir *= -1.0

	velocity.x = patrol_dir * move_speed * 0.5

func _start_attack() -> void:
	if attacking:
		return

	attacking = true
	attack_cooldown_left = attack_cooldown
	_attack_sequence()

func _attack_sequence() -> void:
	await get_tree().create_timer(attack_windup).timeout

	if player != null and is_instance_valid(player):
		var distance := get_distance_to_player()

		if distance <= attack_range:
			if player.has_method("take_damage"):
				player.take_damage(attack_damage)
			else:
				var health := player.get_node_or_null("HealthComponent") as HealthComponent
				if health != null:
					health.take_damage(attack_damage)

			if player.has_method("apply_knockback"):
				var knockback_dir := (player.global_position - global_position).normalized()
				player.apply_knockback(knockback_dir * attack_knockback)

	attacking = false
